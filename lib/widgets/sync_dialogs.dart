import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../data/data_export.dart';
import '../l10n/l10n.dart';
import '../providers/providers.dart';
import 'confirm_dialog.dart';

/// Switches the online sync on for the first time: sign in, look at the
/// two sides, the user's choice if both have data, then the first sync.
/// True if it is on.
Future<bool> switchSyncOn(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  final sync = ref.read(syncProvider.notifier);
  SyncStart? found;
  final signedIn = await _showSignIn(
    context,
    text: l10n.syncSignInText,
    signIn: (email, password) async =>
        found = await sync.prepare(email, password),
    working: l10n.syncPreparing,
  );
  final start = found;
  if (!signedIn || start == null) return false;
  if (!context.mounted) {
    await sync.cancelStart();
    return false;
  }
  var useServer = start.device.isEmpty && start.server.isNotEmpty;
  if (start.needsChoice) {
    final choice = await showDialog<bool>(
      context: context,
      builder: (context) => _ChoiceDialog(start: start),
    );
    if (choice == null || !context.mounted) {
      await sync.cancelStart();
      return false;
    }
    useServer = choice;
  }
  final navigator = Navigator.of(context, rootNavigator: true);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: AlertDialog(content: _Working(l10n.syncStarting)),
    ),
  );
  Object? error;
  try {
    await sync.start(useServer: useServer);
  } catch (e) {
    debugPrint('Switching the sync on failed: $e');
    error = e;
  }
  navigator.pop();
  if (error != null && context.mounted) {
    showMessage(context, l10n.syncStartError);
  }
  return error == null;
}

/// Asks for the password again after the session ended.
Future<void> signInToSyncAgain(BuildContext context, WidgetRef ref) =>
    _showSignIn(
      context,
      email: ref.read(syncProvider).email,
      signIn: ref.read(syncProvider.notifier).signInAgain,
      working: context.l10n.syncWorking,
    );

/// Leaves the server for good, after a question.
Future<void> leaveSync(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  final pending = ref.read(syncProvider).pending;
  final confirmed = await showConfirmDialog(
    context,
    [
      l10n.syncLeaveConfirm,
      if (pending > 0) l10n.syncLeavePending(pending),
    ].join('\n\n'),
    confirmText: l10n.syncLeave,
  );
  if (!confirmed) return;
  try {
    await ref.read(syncProvider.notifier).leave();
  } catch (e) {
    debugPrint('Leaving the server failed: $e');
    if (context.mounted) showMessage(context, l10n.syncLeaveError);
  }
}

/// The automatic backups; the one picked, null if none.
Future<AutoBackup?> pickAutoBackup(
  BuildContext context,
  List<AutoBackup> backups,
) {
  final l10n = context.l10n;
  final time = DateFormat.yMMMd(l10n.localeName).add_Hm();
  return showDialog<AutoBackup>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(l10n.autoBackups),
      children: [
        for (final backup in backups)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, backup),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(time.format(backup.made)),
              subtitle: Text(switch (backup.kind) {
                AutoBackupKind.start => l10n.autoBackupStart,
                AutoBackupKind.daily => l10n.autoBackupDaily,
              }),
            ),
          ),
      ],
    ),
  );
}

class _Working extends StatelessWidget {
  const _Working(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const SizedBox.square(
        dimension: 24,
        child: CircularProgressIndicator(strokeWidth: 3),
      ),
      const SizedBox(width: 16),
      Expanded(child: Text(text)),
    ],
  );
}

/// The server's data or both; false: both. Without a separate user on the
/// two sides only the server's.
class _ChoiceDialog extends StatelessWidget {
  const _ChoiceDialog({required this.start});

  final SyncStart start;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    String names(Map<String, String> users) => users.values.join(', ');
    return AlertDialog(
      title: Text(l10n.syncChoiceTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.syncChoiceText(names(start.server), names(start.device))),
            const SizedBox(height: 16),
            if (!start.canKeepBoth) ...[
              Text(l10n.syncSameUsers),
              const SizedBox(height: 8),
            ],
            ListTile(
              leading: const Icon(Icons.cloud_download_outlined),
              title: Text(l10n.syncUseServer),
              subtitle: Text(l10n.syncUseServerText),
              onTap: () => Navigator.pop(context, true),
            ),
            if (start.canKeepBoth)
              ListTile(
                leading: const Icon(Icons.group_outlined),
                title: Text(l10n.syncKeepBoth),
                subtitle: Text(l10n.syncKeepBothText),
                onTap: () => Navigator.pop(context, false),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
      ],
    );
  }
}

Future<bool> _showSignIn(
  BuildContext context, {
  String? text,
  String email = '',
  required Future<void> Function(String email, String password) signIn,
  required String working,
}) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _SignInDialog(
        text: text,
        email: email,
        signIn: signIn,
        working: working,
      ),
    ) ??
    false;

/// E-mail and password; closes with true when [signIn] succeeded. The
/// accounts are made on the server, there is no registration here.
class _SignInDialog extends StatefulWidget {
  const _SignInDialog({
    required this.text,
    required this.email,
    required this.signIn,
    required this.working,
  });

  final String? text;
  final String email;
  final Future<void> Function(String email, String password) signIn;
  final String working;

  @override
  State<_SignInDialog> createState() => _SignInDialogState();
}

class _SignInDialogState extends State<_SignInDialog> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email);
  final _password = TextEditingController();
  bool _showPassword = false;
  bool _working = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_working || !_form.currentState!.validate()) return;
    final l10n = context.l10n;
    setState(() {
      _working = true;
      _error = null;
    });
    String? error;
    try {
      await widget.signIn(_email.text.trim(), _password.text);
    } on SignInException catch (e) {
      error = switch (e.error) {
        SignInError.refused => l10n.signInRefused,
        SignInError.offline => l10n.signInOffline,
        SignInError.otherAccount => l10n.signInOtherAccount,
      };
    } catch (e) {
      debugPrint('Signing in to the sync failed: $e');
      error = '${l10n.syncStartError}: $e';
    }
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _working = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = widget.text;
    final error = _error;
    String? required(String? value) =>
        value == null || value.trim().isEmpty ? l10n.signInRequired : null;
    return PopScope(
      canPop: !_working,
      child: AlertDialog(
        title: Text(l10n.signIn),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Form(
              key: _form,
              child: AutofillGroup(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (text != null) ...[
                      Text(text),
                      const SizedBox(height: 16),
                    ],
                    TextFormField(
                      controller: _email,
                      enabled: !_working,
                      autofocus: widget.email.isEmpty,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(labelText: l10n.syncEmail),
                      validator: required,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _password,
                      enabled: !_working,
                      autofocus: widget.email.isNotEmpty,
                      obscureText: !_showPassword,
                      // The keyboard must not learn it while it is shown.
                      keyboardType: TextInputType.visiblePassword,
                      autocorrect: false,
                      enableSuggestions: false,
                      autofillHints: const [AutofillHints.password],
                      onFieldSubmitted: (_) => _signIn(),
                      decoration: InputDecoration(
                        labelText: l10n.syncPassword,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _showPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                          tooltip: _showPassword
                              ? l10n.hidePassword
                              : l10n.showPassword,
                          onPressed: () =>
                              setState(() => _showPassword = !_showPassword),
                        ),
                      ),
                      validator: required,
                    ),
                    if (_working) ...[
                      const SizedBox(height: 16),
                      _Working(widget.working),
                    ],
                    if (error != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        error,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _working ? null : () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: _working ? null : _signIn,
            child: Text(l10n.signIn),
          ),
        ],
      ),
    );
  }
}
