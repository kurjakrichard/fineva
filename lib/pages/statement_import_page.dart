import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../data/data_export.dart';
import '../l10n/l10n.dart';
import '../providers/providers.dart';
import '../utils/utils.dart';
import '../widgets/widgets.dart';

/// Chooses the PDF of a bank's statement, reads it, and opens it for
/// [account] in the [StatementImportPage]; says why if it can't be.
class StatementImportButton extends ConsumerStatefulWidget {
  const StatementImportButton({super.key, required this.account});

  final Account account;

  @override
  ConsumerState<StatementImportButton> createState() =>
      _StatementImportButtonState();
}

class _StatementImportButtonState extends ConsumerState<StatementImportButton> {
  bool _reading = false;

  Future<void> _import() async {
    final l10n = context.l10n;
    setState(() => _reading = true);
    try {
      final file = await FilePicker.pickFile(
        dialogTitle: l10n.importStatement,
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      if (file == null) return;
      final pages = await readPdf(
        await file.readAsBytes(),
        cacheDir: (await getTemporaryDirectory()).path,
      );
      final statement = parseOtpStatement(pages);
      if (mounted) await openStatement(context, ref, widget.account, statement);
    } on StatementException catch (e) {
      debugPrint('$e');
      if (mounted) {
        _say(switch (e.error) {
          StatementError.engine => l10n.importEngine,
          StatementError.unreadable => l10n.importUnreadable,
          StatementError.noText => l10n.importNoText,
          StatementError.unknown => l10n.importUnknown,
          StatementError.sums => l10n.importSums,
        });
      }
    } catch (e) {
      debugPrint('Reading the statement failed: $e');
      if (mounted) _say(l10n.importUnreadable);
    } finally {
      if (mounted) setState(() => _reading = false);
    }
  }

  void _say(String text) => _showNote(context, text);

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: _reading
        ? context.l10n.importReading
        : context.l10n.importStatement,
    onPressed: _reading ? null : _import,
    icon: _reading
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.upload_file),
  );
}

/// [text] until it is closed: too long for a message at the bottom.
Future<void> _showNote(BuildContext context, String text) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    content: Text(text),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.l10n.close),
      ),
    ],
  ),
);

/// Opens the [StatementImportPage] with [statement] for [account], if it is
/// that account's; asks if the account has no number to tell.
Future<void> openStatement(
  BuildContext context,
  WidgetRef ref,
  Account account,
  BankStatement statement,
) async {
  final l10n = context.l10n;
  final owner = StatementImport.accountOf(ref.read(financeProvider), statement);
  switch (StatementImport.mismatch(account, statement)) {
    case StatementMismatch.currency:
      return _showNote(
        context,
        l10n.importOtherCurrency(
          statement.currency.code,
          account.currency.code,
        ),
      );
    case StatementMismatch.account:
    case StatementMismatch.unknownNumber when owner != null:
      return _showNote(
        context,
        owner == null
            ? l10n.importOtherAccount(statement.accountNumber)
            : l10n.importOtherAccountNamed(owner.name),
      );
    case StatementMismatch.unknownNumber:
      final yes = await showConfirmDialog(
        context,
        l10n.importNoNumber(statement.accountNumber, account.name),
        confirmText: l10n.importYes,
      );
      if (!yes || !context.mounted) return;
    case null:
      break;
  }
  if (statement.lines.isEmpty) return _showNote(context, l10n.importNothing);
  await context.pushNamed<void>(
    Routes.statementImport.name,
    pathParameters: {'id': account.id!},
    extra: statement,
  );
}

/// The items of a bank's statement before they are imported: each can be
/// left out, or given another note, category, or made a transfer. The ones
/// that seem recorded already are left out at first. Nothing is saved until
/// the button below.
class StatementImportPage extends ConsumerStatefulWidget {
  static StatementImportPage builder(
    BuildContext context,
    GoRouterState state,
  ) => StatementImportPage(
    accountId: state.pathParameters['id']!,
    statement: state.extra as BankStatement?,
  );

  const StatementImportPage({
    super.key,
    required this.accountId,
    required this.statement,
  });

  final String accountId;

  /// Null if the page was opened without reading one.
  final BankStatement? statement;

  @override
  ConsumerState<StatementImportPage> createState() =>
      _StatementImportPageState();
}

class _StatementImportPageState extends ConsumerState<StatementImportPage> {
  late final Map<String, StatementChoice> _remembered;
  List<StatementItem> _items = const [];

  /// The ids of the items to be imported.
  final _chosen = <String>{};

  /// The ids of the items the user changed.
  final _edited = <String>{};
  bool _touched = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final state = ref.read(financeProvider);
    final statement = widget.statement;
    final account = state.account(widget.accountId);
    final userId = state.profile?.id;
    _remembered = userId == null
        ? {}
        : StatementChoice.decode(
            ref.read(sharedUtilityProvider).getStatementChoices(userId),
          );
    if (statement == null || account == null) return;
    _items = StatementImport.plan(
      state,
      account,
      statement,
      remembered: _remembered,
    );
    _chosen.addAll([
      for (final item in _items)
        if (item.isNew) item.id,
    ]);
  }

  Iterable<StatementItem> get _toImport =>
      _items.where((item) => _chosen.contains(item.id));

  void _choose(StatementItem item, bool chosen) => setState(() {
    _touched = true;
    chosen ? _chosen.add(item.id) : _chosen.remove(item.id);
  });

  Future<void> _edit(
    FinanceState state,
    Account account,
    StatementItem item,
  ) async {
    final choice = await showDialog<StatementChoice>(
      context: context,
      builder: (context) => _ItemDialog(
        state: state,
        account: account,
        item: item,
        similar: _items.any(
          (other) =>
              other.id != item.id &&
              other.kind == item.kind &&
              !_edited.contains(other.id),
        ),
      ),
    );
    if (choice == null || !mounted) return;
    setState(() {
      _touched = true;
      _edited.add(item.id);
      _items = [
        for (final other in _items)
          other.id == item.id ||
                  // A transfer is only the one it was asked for.
                  choice.transferAccountId == null &&
                      other.kind == item.kind &&
                      !_edited.contains(other.id)
              ? other.withChoice(
                  // Their own text, unless another note was given.
                  other.id != item.id && choice.note == item.text
                      ? choice.withNote(other.text)
                      : choice,
                )
              : other,
      ];
    });
  }

  Future<void> _save(FinanceState state, Account account) async {
    final l10n = context.l10n;
    final items = _toImport.toList();
    setState(() => _saving = true);
    var ok = false;
    try {
      final made = StatementImport.toSave(state, account, items);
      ok = await ref
          .read(financeProvider.notifier)
          .saveStatement(made.entries, made.transfers);
    } catch (e) {
      debugPrint('Importing failed: $e');
    }
    if (!mounted) return;
    if (!ok) {
      setState(() => _saving = false);
      showMessage(context, l10n.saveError);
      return;
    }
    for (final item in items) {
      if (item.choice.transferAccountId != null) continue;
      // The latest last.
      _remembered
        ..remove(item.kind)
        ..[item.kind] = item.choice.note == item.text
            ? item.choice.withNote('')
            : item.choice;
    }
    ref
        .read(sharedUtilityProvider)
        .setStatementChoices(
          state.profile!.id!,
          StatementChoice.encode(_remembered),
        );
    showMessage(context, l10n.importDone(items.length));
    Navigator.of(context).pop();
  }

  Future<void> _leave() async {
    final l10n = context.l10n;
    final nav = Navigator.of(context);
    final leave = await showConfirmDialog(
      context,
      l10n.importLeave,
      confirmText: l10n.importLeaveYes,
    );
    if (leave && mounted) nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(financeProvider);
    final account = state.account(widget.accountId);
    final statement = widget.statement;
    if (account == null || statement == null) {
      return Scaffold(
        drawer: mainDrawer(context, MainDestination.accounts),
        appBar: AppBar(
          leading: backButton(context),
          title: Text(l10n.importStatement),
        ),
        body: Center(
          child: Text(
            account == null ? l10n.accountNotFound : l10n.importNothing,
          ),
        ),
      );
    }
    final fresh = [
      for (final item in _items)
        if (item.isNew) item.id,
    ];
    final allFresh = fresh.isNotEmpty && fresh.every(_chosen.contains);
    return PopScope(
      canPop: !_touched || _saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        drawer: mainDrawer(context, MainDestination.accounts),
        appBar: AppBar(
          leading: backButton(context),
          title: Text(l10n.importStatement),
          actions: [
            if (fresh.isNotEmpty)
              IconButton(
                tooltip: l10n.exportAllOrNone,
                onPressed: _saving
                    ? null
                    : () => setState(() {
                        _touched = true;
                        allFresh
                            ? _chosen.removeAll(fresh)
                            : _chosen.addAll(fresh);
                      }),
                icon: Icon(allFresh ? Icons.deselect : Icons.select_all),
              ),
          ],
        ),
        body: MaxWidth(
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 16),
            itemCount: _items.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return _Summary(
                  state: state,
                  account: account,
                  statement: statement,
                  chosen: _toImport.toList(),
                );
              }
              final item = _items[index - 1];
              return _ItemTile(
                key: ValueKey(item.id),
                state: state,
                account: account,
                item: item,
                chosen: _chosen.contains(item.id),
                onChosen: _saving ? null : (chosen) => _choose(item, chosen),
                onTap: _saving ? null : () => _edit(state, account, item),
              );
            },
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            // Only as high as the button (MaxWidth would take it all).
            child: Align(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: maxWidth),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _saving || _chosen.isEmpty
                        ? null
                        : () => _save(state, account),
                    child: Text(l10n.importItems(_chosen.length)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Which statement, and whether its closing balance is what the account
/// would have with the [chosen] items.
class _Summary extends StatelessWidget {
  const _Summary({
    required this.state,
    required this.account,
    required this.statement,
    required this.chosen,
  });

  final FinanceState state;
  final Account account;
  final BankStatement statement;
  final List<StatementItem> chosen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final format = DateFormat.yMMMd(context.localeName);
    final here = chosen.fold(
      state.balancesAt(statement.to)[account.id] ?? 0,
      (sum, item) => sum + item.line.amount,
    );
    final difference = statement.closing - here;
    final noCategory = chosen
        .where(
          (item) =>
              item.choice.categoryId == null &&
              item.choice.transferAccountId == null,
        )
        .length;
    Widget balance(String label, int amount) => Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 12),
          AmountText(amount, account.currency),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(account.name, style: theme.textTheme.titleMedium),
              Text(
                l10n.importStatementOf(
                  statement.number.isEmpty
                      ? statement.accountNumber
                      : statement.number,
                  format.format(statement.from),
                  format.format(statement.to),
                ),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              balance(l10n.importClosing, statement.closing),
              balance(l10n.importClosingHere, here),
              const SizedBox(height: 8),
              Text(
                difference == 0
                    ? l10n.importMatches
                    : l10n.importDiffers(
                        account.currency.format(difference, context.localeName),
                      ),
                style: TextStyle(
                  color: difference == 0
                      ? incomeColor
                      : theme.colorScheme.error,
                ),
              ),
              if (noCategory > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(l10n.importNoCategory(noCategory)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({
    super.key,
    required this.state,
    required this.account,
    required this.item,
    required this.chosen,
    required this.onChosen,
    required this.onTap,
  });

  final FinanceState state;
  final Account account;
  final StatementItem item;
  final bool chosen;
  final ValueChanged<bool>? onChosen;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final format = DateFormat.yMMMd(context.localeName);
    final line = item.line;
    final choice = item.choice;
    final category = state.category(choice.categoryId);
    final other = switch (choice.transferAccountId) {
      final id? => state.account(id),
      null => null,
    };
    final recorded = item.recorded;
    final what = other != null
        ? '${l10n.transfer} · ${line.type == EntryType.expense ? l10n.transferToAccount(other.name) : l10n.transferFromAccount(other.name)}'
        : category == null
        ? l10n.noCategory
        : l10n.categoryName(category);
    final note = choice.note.isEmpty ? item.text : choice.note;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsetsDirectional.only(start: 4, end: 16),
      leading: Checkbox(
        value: chosen,
        onChanged: onChosen == null ? null : (value) => onChosen!(value!),
      ),
      title: Text(note, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${format.format(line.booked)} · $what'),
          if (recorded != null)
            Text(
              l10n.importRecorded(
                [
                  format.format(recorded.date),
                  if (recorded.isTransfer)
                    l10n.transfer
                  else if (state.category(recorded.categoryId)
                      case final category?)
                    l10n.categoryName(category),
                  if (recorded.note.isNotEmpty) recorded.note,
                ].join(' · '),
              ),
              style: TextStyle(color: theme.colorScheme.primary),
            )
          else if (item.beforeOpening)
            Text(
              l10n.importBeforeOpening,
              style: TextStyle(color: theme.colorScheme.primary),
            ),
        ],
      ),
      trailing: AmountText(
        line.amount,
        account.currency,
        signed: true,
        style: theme.textTheme.bodyLarge,
      ),
    );
  }
}

/// The note and the category of an item, or the account it is a transfer
/// with; the bank's own text above.
class _ItemDialog extends StatefulWidget {
  const _ItemDialog({
    required this.state,
    required this.account,
    required this.item,
    required this.similar,
  });

  final FinanceState state;
  final Account account;
  final StatementItem item;

  /// There are others like it that get the same.
  final bool similar;

  @override
  State<_ItemDialog> createState() => _ItemDialogState();
}

class _ItemDialogState extends State<_ItemDialog> {
  late final _note = TextEditingController(text: widget.item.choice.note);
  late String? _categoryId = widget.item.choice.categoryId;
  late String? _otherId = widget.item.choice.transferAccountId;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final line = widget.item.line;
    final categories = l10n.sortedCategories(
      StatementImport.categories(widget.state, line.type),
    );
    final others = StatementImport.transferAccounts(
      widget.state,
      widget.account,
      line.booked,
    );
    return AlertDialog(
      title: AmountText(line.amount, widget.account.currency, signed: true),
      scrollable: true,
      content: SizedBox(
        width: 400,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.importBankText, style: theme.textTheme.labelMedium),
            SelectableText(line.description, style: theme.textTheme.bodySmall),
            const SizedBox(height: 16),
            if (_otherId == null) ...[
              DropdownButtonFormField<String?>(
                initialValue: _categoryId,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.category),
                items: [
                  DropdownMenuItem(value: null, child: Text(l10n.noCategory)),
                  for (final category in categories)
                    DropdownMenuItem(
                      value: category.id,
                      child: Row(
                        children: [
                          CategoryAvatar(category: category, radius: 12),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              l10n.categoryName(category),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                onChanged: (value) => setState(() => _categoryId = value),
              ),
              const SizedBox(height: 16),
            ],
            if (others.isNotEmpty) ...[
              DropdownButtonFormField<String?>(
                initialValue: _otherId,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.importTransfer),
                items: [
                  DropdownMenuItem(
                    value: null,
                    child: Text(l10n.importNoTransfer),
                  ),
                  for (final other in others)
                    DropdownMenuItem(
                      value: other.id,
                      child: Text(other.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (value) => setState(() => _otherId = value),
              ),
              const SizedBox(height: 16),
            ],
            TextField(
              controller: _note,
              maxLines: null,
              decoration: InputDecoration(labelText: l10n.note),
            ),
            if (widget.similar && _otherId == null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(l10n.importSame, style: theme.textTheme.bodySmall),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(
            context,
            StatementChoice(
              note: _note.text.trim(),
              categoryId: _otherId == null ? _categoryId : null,
              transferAccountId: _otherId,
            ),
          ),
          child: Text(l10n.done),
        ),
      ],
    );
  }
}
