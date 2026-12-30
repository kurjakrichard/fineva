import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../data/data_export.dart';
import '../l10n/l10n.dart';
import '../providers/providers.dart';
import '../utils/utils.dart';
import '../widgets/widgets.dart';

/// A new outgoing invoice paid the whole on [date] (recorded from the
/// revenue record): `extra` of the invoice page. In its form the payment of
/// the whole amount, whatever that becomes; [id] and [note] of a saved one.
class PaidInvoice {
  const PaidInvoice(
    this.date, {
    this.method = PaymentMethod.transfer,
    this.id,
    this.note = '',
  });

  final DateTime date;
  final PaymentMethod method;
  final String? id;
  final String note;
}

/// A sole proprietor's invoice: edit / delete the [Invoice] passed as
/// `extra`, or a new one of the [InvoiceDirection] passed (outgoing without
/// `extra`), or a new outgoing one already paid ([PaidInvoice]), or one for
/// a revenue recorded without it (the [Entry], which becomes its payment).
///
/// Of a flat-rate or KATA user it is the form of a row of the revenue record:
/// an outgoing one has the day it was received among its dates (empty: still
/// open), which pays the whole of it.
///
/// The VAT codes offered depend on the direction and where the partner is;
/// the VAT is calculated from the net amount and can be corrected. Another
/// currency's rate is of [Invoice.rateDate]: typed in (the own bank's), or
/// the MNB's / ECB's if the user reported that choice to NAV (downloaded if
/// missing). Its payments (any number, see [InvoicePayment]) are recorded
/// below; it is paid when they add up to its gross amount.
class InvoicePage extends ConsumerStatefulWidget {
  static InvoicePage builder(BuildContext context, GoRouterState state) =>
      switch (state.extra) {
        final Invoice invoice => InvoicePage(invoice: invoice),
        final InvoiceDirection direction => InvoicePage(direction: direction),
        final PaidInvoice paid => InvoicePage(paid: paid),
        final Entry entry => InvoicePage(entry: entry),
        _ => const InvoicePage(),
      };

  const InvoicePage({
    super.key,
    this.invoice,
    this.direction = InvoiceDirection.outgoing,
    this.paid,
    this.entry,
  });

  final Invoice? invoice;

  /// Of a new invoice.
  final InvoiceDirection direction;

  /// A new outgoing invoice paid the whole on recording it.
  final PaidInvoice? paid;

  /// A new outgoing invoice of this revenue.
  final Entry? entry;

  @override
  ConsumerState<InvoicePage> createState() => _InvoicePageState();
}

class _InvoicePageState extends ConsumerState<InvoicePage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _number;
  late final TextEditingController _description;
  late final TextEditingController _partnerName;
  late final TextEditingController _partnerTaxNumber;
  late final TextEditingController _exchangeRate;
  late final TextEditingController _net;
  late final TextEditingController _vat;

  /// The deductible percent of the VAT, if [_ownDeductible].
  late final TextEditingController _deductible;
  late final TextEditingController _paidRate;

  late InvoiceDirection _direction;
  late PartnerLocation _location;
  late PaymentMethod _paymentMethod;
  late DateTime _issueDate;
  late DateTime _fulfillmentDate;
  DateTime? _dueDate;
  late Currency _currency;
  late VatCode _vatCode;

  /// One of [_deductibleChoices], unless [_ownDeductible] is typed in.
  late int _vatDeductible;
  late bool _ownDeductible;
  static const _deductibleChoices = [100, 70, 50, 0];

  /// The payments, saved with the invoice.
  late List<InvoicePayment> _payments;

  /// The entries recorded before that became [_payments] here: the entry's
  /// id by the payment's, until the invoice is saved.
  final _linked = <String, String>{};

  /// Paid the whole when recorded (from the revenue record): a payment of
  /// whatever the gross amount becomes, until edited.
  PaidInvoice? _paidWhole;

  /// The downloads of the rates of a source, currency and year tried, not
  /// to try them again by themselves.
  final _downloadsTried = <(RateSource, Currency, int)>{};
  bool _downloading = false;
  bool _downloadFailed = false;

  /// Where the payment is booked; null: not booked.
  String? _paidAccountId;
  String? _categoryId;
  bool _saving = false;

  bool get _isNew => widget.invoice == null;

  /// A row of the revenue record (a flat-rate or KATA user's).
  bool get _isRevenue =>
      _direction == InvoiceDirection.outgoing &&
      (ref.read(financeProvider).profile?.recordsRevenueOnly ?? false);

  /// A single payment of the whole amount is just the day it was received:
  /// it follows the amount ([_paidWhole]).
  void _checkWhole(int? gross) {
    if (!_isRevenue || _payments.length != 1 || gross == null) return;
    final payment = _payments.single;
    if (payment.amount != gross || _linked.containsKey(payment.id)) return;
    _paidWhole = PaidInvoice(
      payment.date,
      method: payment.method,
      id: payment.id,
      note: payment.note,
    );
    _payments.clear();
  }

  void _setReceived(DateTime? date) => setState(() {
    final whole = _paidWhole;
    _paidWhole = date == null
        ? null
        : PaidInvoice(
            date,
            method: whole?.method ?? _paymentMethod,
            id: whole?.id,
            note: whole?.note ?? '',
          );
  });

  /// The net and the VAT of [gross] at the code's rate.
  void _split(int gross) {
    final net = (gross * 100 / (100 + (_vatCode.rate ?? 0))).round();
    _net.text = _currency.toInput(net);
    _vat.text = _vatCode.rate == null ? '' : _currency.toInput(gross - net);
  }

  /// Another VAT code: the VAT of the net, or the parts of what came in.
  void _codeChanged() {
    final entry = widget.entry;
    if (entry != null && _linked.containsValue(entry.id)) {
      _split(entry.amount);
    } else {
      _updateVat();
    }
  }

  /// The form filled from the revenue recorded, as its payment.
  void _loadEntry(FinanceState state, Entry entry) {
    final account = state.account(entry.accountId);
    if (account == null) return;
    _issueDate = _fulfillmentDate = entry.date;
    _currency = account.currency;
    _split(entry.amount);
    final linked = withEntry(
      _draft().copyWith(categoryId: () => _categoryId),
      entry,
      account,
    );
    if (linked == null) return;
    final payment = linked.payments.single;
    _payments = [payment];
    _linked[payment.id!] = entry.id!;
    _paymentMethod = payment.method;
    _paidAccountId = linked.paidAccountId;
    _categoryId = linked.categoryId;
  }

  @override
  void initState() {
    super.initState();
    final invoice = widget.invoice;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _direction = invoice?.direction ?? widget.direction;
    _location = invoice?.partnerLocation ?? PartnerLocation.domestic;
    _paymentMethod = invoice?.paymentMethod ?? PaymentMethod.transfer;
    _issueDate = invoice?.issueDate ?? today;
    _fulfillmentDate = invoice?.fulfillmentDate ?? today;
    _dueDate = invoice?.dueDate;
    _currency = invoice?.currency ?? Currency.huf;
    _vatCode = invoice?.vatCode ?? _defaultCode();
    _payments = [...?invoice?.payments];
    _paidWhole = widget.paid;
    if (widget.paid case final paid?) _paymentMethod = paid.method;
    _number = TextEditingController(text: invoice?.number ?? '');
    _description = TextEditingController(text: invoice?.description ?? '');
    _partnerName = TextEditingController(text: invoice?.partnerName ?? '');
    _partnerTaxNumber = TextEditingController(
      text: invoice?.partnerTaxNumber ?? '',
    );
    _exchangeRate = TextEditingController(
      text: invoice == null || invoice.currency == Currency.huf
          ? ''
          : _rateText(invoice.exchangeRate),
    );
    String amount(int? value) => value == null ? '' : _currency.toInput(value);
    _net = TextEditingController(text: amount(invoice?.netAmount));
    _vat = TextEditingController(text: amount(invoice?.vatAmount));
    _vatDeductible = invoice?.vatDeductible ?? 100;
    _ownDeductible = !_deductibleChoices.contains(_vatDeductible);
    _deductible = TextEditingController(
      text: _ownDeductible ? '$_vatDeductible' : '',
    );
    final paidRate = invoice?.paidExchangeRate;
    _paidRate = TextEditingController(
      text: paidRate == null ? '' : _rateText(paidRate),
    );
    final state = ref.read(financeProvider);
    // An open one has no account yet: the usual one once it is paid.
    _paidAccountId = invoice == null || invoice.payments.isEmpty
        ? _defaultAccount(state)?.id
        : invoice.paidAccountId;
    _categoryId = invoice == null
        ? _defaultCategory(state)?.id
        : invoice.categoryId;
    if (invoice != null) _checkWhole(invoice.gross);
    if (widget.entry case final entry?) _loadEntry(state, entry);
  }

  // The accounts a payment of the currency can be booked on: of the same
  // currency, or forint.
  List<Account> _accounts(FinanceState state) => [
    for (final account in state.openAccounts(keep: _paidAccountId))
      if (account.currency == _currency || account.currency == Currency.huf)
        account,
  ];

  Account? _defaultAccount(FinanceState state) {
    final accounts = _accounts(state);
    return accounts.where((a) => a.currency == _currency).firstOrNull ??
        accounts.firstOrNull;
  }

  // The categories of the direction: income for a sale, expense for a cost.
  List<EntryCategory> _categories(FinanceState state) {
    final type = _direction == InvoiceDirection.outgoing
        ? EntryType.income
        : EntryType.expense;
    return [
      for (final category in state.visibleCategories)
        if (category.type == type) category,
    ];
  }

  // Itemized taxation: the revenue / other cost; otherwise the business
  // income / expense.
  EntryCategory? _defaultCategory(FinanceState state) {
    final outgoing = _direction == InvoiceDirection.outgoing;
    final categories = _categories(state);
    return categories
            .where(
              (c) =>
                  c.taxTreatment ==
                  (outgoing ? TaxTreatment.revenue : TaxTreatment.otherCost),
            )
            .firstOrNull ??
        categories
            .where(
              (c) =>
                  c.systemKey ==
                  (outgoing ? 'businessIncome' : 'businessExpense'),
            )
            .firstOrNull ??
        categories.firstOrNull;
  }

  // After the direction or the currency changed.
  void _checkBooking() {
    final state = ref.read(financeProvider);
    if (!_categories(state).any((c) => c.id == _categoryId)) {
      _categoryId = _defaultCategory(state)?.id;
    }
    if (_paidAccountId != null &&
        !_accounts(state).any((a) => a.id == _paidAccountId)) {
      _paidAccountId = _defaultAccount(state)?.id;
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _number,
      _description,
      _partnerName,
      _partnerTaxNumber,
      _exchangeRate,
      _net,
      _vat,
      _deductible,
      _paidRate,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  static String _rateText(int rate) => exchangeRateText(rate);

  static int? _parseRate(String text) => parseExchangeRate(text);

  /// The deductible percent; null if what is typed in isn't one.
  int? get _deductiblePercent {
    if (!_ownDeductible) return _vatDeductible;
    final value = int.tryParse(_deductible.text.trim());
    return value == null || value < 0 || value > 100 ? null : value;
  }

  /// Whether there is VAT to deduct: a purchase of a VAT registered one.
  bool get _deducts =>
      _direction == InvoiceDirection.incoming &&
      (ref.read(financeProvider).profile?.deductsVat ?? false) &&
      ((_vatCode.rate ?? 0) != 0 || _vatCode.reverseCharge);

  /// The deductible part of the VAT in the form, as an amount.
  String? _deductibleAmount(int? net) {
    final percent = _deductiblePercent;
    final vat = _vatCode.reverseCharge
        ? net == null
              ? null
              : (net * VatCode.reverseChargeRate / 100).round()
        : _currency.parse(_vat.text);
    return percent == null || vat == null
        ? null
        : _currency.format((vat * percent / 100).round(), context.localeName);
  }

  // The usual code of the direction and the partner's location; a VAT
  // exempt sole proprietor's domestic sales are AAM.
  VatCode _defaultCode() {
    final registered =
        ref.read(financeProvider).profile?.vatStatus == VatStatus.registered;
    final outgoing = _direction == InvoiceDirection.outgoing;
    return switch (_location) {
      PartnerLocation.domestic =>
        outgoing && !registered ? VatCode.aam : VatCode.vat27,
      PartnerLocation.eu => outgoing ? VatCode.eufad37 : VatCode.euServices,
      PartnerLocation.thirdCountry =>
        outgoing ? VatCode.ho : VatCode.importServices,
    };
  }

  // After the direction or the location changed.
  void _checkCode() {
    if (!VatCode.available(_direction, _location).contains(_vatCode)) {
      _vatCode = _defaultCode();
      _codeChanged();
    }
  }

  // The VAT of the net amount at the code's rate.
  void _updateVat() {
    final net = _currency.parse(_net.text);
    _vat.text = net == null || _vatCode.rate == null
        ? ''
        : _currency.toInput(Invoice.vatOf(net, _vatCode));
  }

  int? get _gross {
    final net = _currency.parse(_net.text);
    if (net == null) return null;
    return net + (_vatCode.rate == null ? 0 : _currency.parse(_vat.text) ?? 0);
  }

  int get _paid => _payments.fold(0, (sum, p) => sum + p.amount);

  /// The day of the rate: the fulfillment, or the issue if earlier.
  DateTime get _rateDate =>
      _issueDate.isBefore(_fulfillmentDate) ? _issueDate : _fulfillmentDate;

  /// The MNB's / ECB's rate is used (reported to NAV), not the own bank's.
  bool _official(FinanceState state) =>
      _currency != Currency.huf && state.rateSource != RateSource.manual;

  /// The MNB's / ECB's rate of [_rateDate]; null if not downloaded yet.
  RateQuote? _officialRate(FinanceState state) => state.rates.official(
    _currency,
    Currency.huf,
    _rateDate,
    state.rateSource,
  );

  /// The rate of the invoice (scaled), null if there is none (yet).
  int? _rate(FinanceState state) {
    if (_currency == Currency.huf) return Invoice.rateScale;
    if (!_official(state)) return _parseRate(_exchangeRate.text);
    final quote = _officialRate(state);
    return quote == null ? null : (quote.rate * Invoice.rateScale).round();
  }

  /// Downloads the year's rates of the currency if the rate of the day is
  /// missing; once by itself, again with the button.
  Future<void> _downloadRates(FinanceState state, {bool again = false}) async {
    if (!_official(state) || _officialRate(state) != null || _downloading) {
      return;
    }
    final key = (state.rateSource, _currency, _rateDate.year);
    if (!_downloadsTried.add(key) && !again) return;
    setState(() {
      _downloading = true;
      _downloadFailed = false;
    });
    final ok = await ref
        .read(ratesProvider.notifier)
        .downloadYear(key.$1, key.$2, key.$3);
    if (!mounted) return;
    setState(() {
      _downloading = false;
      _downloadFailed = !ok;
    });
  }

  /// The invoice as it is in the form (for the payment dialog).
  Invoice _draft() => Invoice(
    id: widget.invoice?.id,
    direction: _direction,
    number: _number.text.trim(),
    partnerName: _partnerName.text.trim(),
    paymentMethod: _paymentMethod,
    issueDate: _issueDate,
    fulfillmentDate: _fulfillmentDate,
    currency: _currency,
    netAmount: _gross ?? 0,
    vatCode: _vatCode,
  );

  /// A new payment ([index] null) or the one at [index]; the one paid the
  /// whole ([whole]) becomes an ordinary one once edited.
  Future<void> _editPayment({int? index, bool whole = false}) async {
    final gross = _gross;
    final payment = index == null ? null : _payments[index];
    final paidWhole = _paidWhole;
    final result = await showPaymentDialog(
      context,
      invoice: _draft(),
      payment: whole && paidWhole != null
          ? InvoicePayment(
              id: paidWhole.id,
              date: paidWhole.date,
              amount: (gross ?? 0) - _paid,
              method: paidWhole.method,
              note: paidWhole.note,
            )
          : payment,
      // What is open with it.
      max: gross == null ? null : gross - _paid + (payment?.amount ?? 0),
    );
    if (result == null || !mounted) return;
    setState(() {
      if (whole) _paidWhole = null;
      if (index != null) _payments.removeAt(index);
      if (result case PaymentSaved(:final payment)) {
        _payments
          ..add(payment)
          ..sort((a, b) => a.date.compareTo(b.date));
      }
      _checkWhole(gross);
    });
  }

  /// Chooses an entry recorded before the invoice as its payment.
  Future<void> _linkEntry() async {
    final gross = _gross;
    if (gross == null || gross == 0) {
      showMessage(context, context.l10n.linkNeedsAmount);
      return;
    }
    final state = ref.read(financeProvider);
    final draft = _draft().copyWith(
      payments: _payments,
      paidAccountId: () => _paidAccountId,
      categoryId: () => _categoryId,
    );
    Invoice? linked(Entry entry) {
      final account = state.account(entry.accountId);
      return account == null || _linked.containsValue(entry.id)
          ? null
          : withEntry(draft, entry, account);
    }

    final fitting = state.entries.where((e) => linked(e) != null).toList();
    final open = draft.openAmount.abs();
    final entry = await showEntryChoice(
      context,
      state: state,
      // The ones of just the open amount first.
      entries: [
        ...fitting.where((e) => e.amount == open),
        ...fitting.where((e) => e.amount != open),
      ],
    );
    if (entry == null || !mounted) return;
    final invoice = linked(entry)!;
    final before = {for (final p in _payments) p.id};
    setState(() {
      // A payment not saved yet has no id: the linked one is by its own.
      final payment = invoice.payments.firstWhere(
        (p) => p.id != null && !before.contains(p.id),
      );
      _linked[payment.id!] = entry.id!;
      // Received with it, not on the day given before.
      _paidWhole = null;
      _payments = [...invoice.payments];
      _paidAccountId = invoice.paidAccountId;
      _categoryId = invoice.categoryId;
    });
  }

  Future<void> _unlink(InvoicePayment payment) async {
    if (!await showConfirmDialog(
          context,
          context.l10n.unlinkEntryConfirm,
          confirmText: context.l10n.unlinkEntry,
        ) ||
        !mounted) {
      return;
    }
    setState(() {
      _payments.remove(payment);
      _linked.remove(payment.id);
    });
  }

  /// Another currency or direction: the entries chosen don't fit any more.
  void _dropLinked() {
    _payments.removeWhere((p) => _linked.containsKey(p.id));
    _linked.clear();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = context.l10n;
    final nav = Navigator.of(context);
    final net = _currency.parse(_net.text)!;
    final vat = _vatCode.rate == null ? 0 : _currency.parse(_vat.text) ?? 0;
    final state = ref.read(financeProvider);
    final rate = _rate(state);
    if (rate == null) {
      showMessage(context, l10n.exchangeRateInvalid);
      return;
    }
    final rest = net + vat - _paid;
    final payments = [
      ..._payments,
      if (_paidWhole case final whole? when rest != 0)
        InvoicePayment(
          id: whole.id,
          date: whole.date,
          amount: rest,
          method: whole.method,
          note: whole.note,
        ),
    ]..sort((a, b) => a.date.compareTo(b.date));
    final invoice = Invoice(
      id: widget.invoice?.id,
      direction: _direction,
      number: _number.text.trim(),
      description: _description.text.trim(),
      partnerName: _partnerName.text.trim(),
      partnerTaxNumber: _location == PartnerLocation.domestic
          ? parseTaxNumber(_partnerTaxNumber.text) ??
                _partnerTaxNumber.text.trim()
          : _partnerTaxNumber.text.trim().toUpperCase(),
      partnerLocation: _location,
      paymentMethod: _paymentMethod,
      issueDate: _issueDate,
      fulfillmentDate: _fulfillmentDate,
      dueDate: _dueDate,
      currency: _currency,
      exchangeRate: rate,
      netAmount: net,
      vatCode: _vatCode,
      vatAmount: vat,
      vatDeductible: _deducts
          ? _deductiblePercent!
          // Kept for one who isn't registered now.
          : _direction == InvoiceDirection.incoming && vat != 0
          ? widget.invoice?.vatDeductible ?? 100
          : 100,
      payments: payments,
      paidAccountId: payments.isEmpty ? null : _paidAccountId,
      paidExchangeRate: payments.isEmpty || _currency == Currency.huf
          ? null
          : _parseRate(_paidRate.text),
      categoryId: _categoryId,
    );
    try {
      checkPayments(invoice);
    } on StateError {
      showMessage(context, l10n.paymentsTooMuch);
      return;
    }
    if (!await _stillSame() || !mounted) return;
    setState(() => _saving = true);
    final notifier = ref.read(financeProvider.notifier);
    final ok = _linked.isEmpty
        ? await notifier.saveInvoice(invoice)
        : await notifier.saveLinked(invoice, _linked);
    if (!mounted) return;
    if (ok) {
      nav.pop();
    } else {
      setState(() => _saving = false);
      showMessage(context, l10n.saveError);
    }
  }

  /// False if another device changed or deleted the invoice since it was
  /// opened, and the user doesn't save over that (over a payment recorded
  /// there, too).
  Future<bool> _stillSame() async {
    final opened = widget.invoice;
    if (opened == null) return true;
    // The sorszám changes with other invoices too.
    Invoice plain(Invoice invoice) => invoice.copyWith(
      payments: [
        for (final p in invoice.payments)
          InvoicePayment.fromMap({'id': p.id, ...p.toMap()}),
      ],
    );
    final now = ref
        .read(financeProvider)
        .invoices
        .where((i) => i.id == opened.id)
        .firstOrNull;
    return confirmChangedMeanwhile(
      context,
      opened: plain(opened),
      now: now == null ? null : plain(now),
    );
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final nav = Navigator.of(context);
    if (!await showConfirmDialog(context, l10n.deleteInvoiceConfirm)) return;
    final ok = await ref
        .read(financeProvider.notifier)
        .deleteInvoice(widget.invoice!);
    if (!mounted) return;
    if (ok) {
      nav.pop();
    } else {
      showMessage(context, l10n.deleteError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    final gross = _gross;
    final hasRate = _vatCode.rate != null;
    final state = ref.watch(financeProvider);
    final profile = state.profile;
    // The VAT date matters for the VAT return.
    final vatRelevant =
        profile != null &&
        (profile.vatStatus == VatStatus.registered || profile.euReporting);
    final foreign = _currency != Currency.huf;
    // An invoices only user's invoice isn't booked.
    final invoicesOnly = profile?.invoicesOnly ?? false;
    // With a revenue record the two are recorded on their own pages.
    final bothDirections = !(profile?.recordsRevenueOnly ?? false);
    final revenue = _isRevenue;
    // The MNB's / ECB's rate of the day, downloaded if missing.
    final official = _official(state);
    if (official && _officialRate(state) == null && !_downloading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _downloadRates(ref.read(financeProvider));
      });
    }
    final paidDates = [for (final p in _payments) p.date, ?_paidWhole?.date]
      ..sort();

    String? amountValidator(String? text, {bool required = true}) {
      final value = text?.trim() ?? '';
      if (value.isEmpty) return required ? l10n.amountRequired : null;
      return _currency.parse(value) == null ? l10n.initialBalanceInvalid : null;
    }

    return Scaffold(
      drawer: mainDrawer(
        context,
        revenue ? MainDestination.revenueRecord : MainDestination.business,
      ),
      appBar: AppBar(
        leading: backButton(context),
        title: Text(
          revenue
              ? (_isNew ? l10n.addRevenue : l10n.editRevenue)
              : _isNew
              ? l10n.addInvoice
              : l10n.editInvoice,
        ),
        actions: [
          if (!_isNew)
            IconButton(
              tooltip: l10n.delete,
              onPressed: _saving ? null : _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: MaxWidth(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (bothDirections) ...[
                SegmentedButton<InvoiceDirection>(
                  segments: [
                    for (final direction in InvoiceDirection.values)
                      ButtonSegment(
                        value: direction,
                        label: Text(l10n.invoiceDirectionName(direction)),
                      ),
                  ],
                  selected: {_direction},
                  onSelectionChanged: (value) => setState(() {
                    _direction = value.first;
                    _dropLinked();
                    _checkCode();
                    _checkBooking();
                  }),
                ),
                const SizedBox(height: 16),
              ],
              ResponsiveRow(
                children: [
                  TextFormField(
                    controller: _number,
                    decoration: InputDecoration(labelText: l10n.invoiceNumber),
                    textInputAction: TextInputAction.next,
                    validator: (text) => (text ?? '').trim().isEmpty
                        ? l10n.invoiceNumberRequired
                        : null,
                  ),
                  DropdownButtonFormField<PaymentMethod>(
                    initialValue: _paymentMethod,
                    decoration: InputDecoration(labelText: l10n.paymentMethod),
                    items: [
                      for (final method in PaymentMethod.values)
                        DropdownMenuItem(
                          value: method,
                          child: Text(l10n.paymentMethodName(method)),
                        ),
                    ],
                    onChanged: (value) => setState(() {
                      _paymentMethod = value!;
                      if (_paidWhole case final whole?) {
                        _paidWhole = PaidInvoice(
                          whole.date,
                          method: value,
                          id: whole.id,
                          note: whole.note,
                        );
                      }
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _description,
                decoration: InputDecoration(labelText: l10n.invoiceDescription),
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 24),
              Text(l10n.partner, style: titleStyle),
              const SizedBox(height: 8),
              SegmentedButton<PartnerLocation>(
                segments: [
                  for (final location in PartnerLocation.values)
                    ButtonSegment(
                      value: location,
                      label: Text(l10n.partnerLocationName(location)),
                    ),
                ],
                selected: {_location},
                onSelectionChanged: (value) => setState(() {
                  _location = value.first;
                  _checkCode();
                }),
              ),
              const SizedBox(height: 16),
              ResponsiveRow(
                children: [
                  TextFormField(
                    controller: _partnerName,
                    decoration: InputDecoration(labelText: l10n.partnerName),
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                  ),
                  TextFormField(
                    // Another field for another location: other format.
                    key: ValueKey(_location),
                    controller: _partnerTaxNumber,
                    decoration: InputDecoration(
                      labelText: _location == PartnerLocation.domestic
                          ? l10n.taxNumber
                          : _location == PartnerLocation.eu
                          ? l10n.euVatNumber
                          : l10n.foreignTaxNumber,
                      hintText: switch (_location) {
                        PartnerLocation.domestic => '12345678-1-12',
                        PartnerLocation.eu => 'DE123456789',
                        PartnerLocation.thirdCountry => null,
                      },
                    ),
                    keyboardType: _location == PartnerLocation.domestic
                        ? TextInputType.number
                        : TextInputType.text,
                    inputFormatters: _location == PartnerLocation.domestic
                        ? const [TaxNumberInputFormatter()]
                        : null,
                    textCapitalization: TextCapitalization.characters,
                    autovalidateMode: AutovalidateMode.onUserInteractionIfError,
                    validator: (text) {
                      final value = text?.trim() ?? '';
                      if (value.isEmpty) return null;
                      return switch (_location) {
                        PartnerLocation.domestic =>
                          parseTaxNumber(value) == null
                              ? l10n.taxNumberInvalid
                              : null,
                        PartnerLocation.eu =>
                          RegExp(r'^[A-Z]{2}[0-9A-Z]{2,13}$').hasMatch(
                                value.toUpperCase().replaceAll(' ', ''),
                              )
                              ? null
                              : l10n.partnerEuVatNumberInvalid,
                        PartnerLocation.thirdCountry => null,
                      };
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(l10n.dates, style: titleStyle),
              const SizedBox(height: 8),
              ResponsiveRow(
                children: [
                  DateField(
                    label: l10n.issueDate,
                    value: _issueDate,
                    onChanged: (date) => setState(() => _issueDate = date!),
                  ),
                  DateField(
                    label: l10n.fulfillmentDate,
                    value: _fulfillmentDate,
                    onChanged: (date) =>
                        setState(() => _fulfillmentDate = date!),
                  ),
                  // Paid in parts: the days are at the payments.
                  if (revenue && _payments.isEmpty)
                    DateField(
                      label: l10n.receivedDate,
                      value: _paidWhole?.date,
                      optional: true,
                      onChanged: _setReceived,
                    ),
                  DateField(
                    label: l10n.dueDate,
                    value: _dueDate,
                    optional: true,
                    onChanged: (date) => setState(() => _dueDate = date),
                  ),
                ],
              ),
              if (revenue && _payments.isEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.receivedDateText,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 24),
              Text(l10n.amount, style: titleStyle),
              const SizedBox(height: 8),
              ResponsiveRow(
                children: [
                  DropdownButtonFormField<Currency>(
                    isExpanded: true,
                    initialValue: _currency,
                    decoration: InputDecoration(labelText: l10n.currency),
                    items: [
                      for (final currency in Currency.values)
                        DropdownMenuItem(
                          value: currency,
                          child: Text(
                            l10n.currencyLabel(currency),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) => setState(() {
                      _currency = value!;
                      _dropLinked();
                      _updateVat();
                      _checkBooking();
                    }),
                  ),
                  if (foreign && official)
                    _OfficialRate(
                      currency: _currency,
                      quote: _officialRate(state),
                      source: state.rateSource,
                      rateDate: _rateDate,
                      ofIssue: _issueDate.isBefore(_fulfillmentDate),
                      downloading: _downloading,
                      failed: _downloadFailed,
                      onDownload: () => _downloadRates(state, again: true),
                    )
                  else if (foreign)
                    TextFormField(
                      controller: _exchangeRate,
                      decoration: InputDecoration(
                        labelText: l10n.exchangeRate,
                        // The own bank's rate of the day.
                        helperText: l10n.invoiceRateHelper(
                          _currency.code,
                          profile?.isSoleProprietor ?? false
                              ? l10n.rateSourceOwnBank
                              : l10n.rateManual,
                          DateFormat.yMMMd(context.localeName)
                              .format(_rateDate),
                          _issueDate.isBefore(_fulfillmentDate)
                              ? l10n.rateDayIssue
                              : l10n.rateDayFulfillment,
                        ),
                        helperMaxLines: 2,
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (text) => _parseRate(text ?? '') == null
                          ? l10n.exchangeRateInvalid
                          : null,
                      onChanged: (_) => setState(() {}),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<VatCode>(
                // New choices for another direction or location.
                key: ValueKey((_direction, _location)),
                initialValue: _vatCode,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.vatCode),
                items: [
                  for (final code in VatCode.available(_direction, _location))
                    DropdownMenuItem(
                      value: code,
                      child: Text(
                        l10n.vatCodeName(code),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) => setState(() {
                  _vatCode = value!;
                  _codeChanged();
                }),
              ),
              const SizedBox(height: 16),
              ResponsiveRow(
                children: [
                  TextFormField(
                    controller: _net,
                    decoration: InputDecoration(
                      labelText: l10n.netAmount,
                      suffixText: _currency.symbol,
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    validator: amountValidator,
                    onChanged: (_) => setState(_updateVat),
                  ),
                  if (hasRate)
                    TextFormField(
                      controller: _vat,
                      decoration: InputDecoration(
                        labelText: l10n.vatAmount,
                        suffixText: _currency.symbol,
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      validator: (text) =>
                          amountValidator(text, required: false),
                      onChanged: (_) => setState(() {}),
                    ),
                ],
              ),
              if (_vatCode.reverseCharge &&
                  _direction == InvoiceDirection.incoming) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.reverseChargeText(VatCode.reverseChargeRate),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (_deducts) ...[
                const SizedBox(height: 16),
                ResponsiveRow(
                  children: [
                    DropdownButtonFormField<int?>(
                      initialValue: _ownDeductible ? null : _vatDeductible,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: l10n.vatDeductible,
                        helperText: switch (_deductibleAmount(
                          _currency.parse(_net.text),
                        )) {
                          final amount? => l10n.vatDeductibleAmount(amount),
                          null => null,
                        },
                      ),
                      items: [
                        for (final percent in _deductibleChoices)
                          DropdownMenuItem(
                            value: percent,
                            child: Text('$percent%'),
                          ),
                        DropdownMenuItem(child: Text(l10n.vatDeductibleOwn)),
                      ],
                      onChanged: (value) => setState(() {
                        _ownDeductible = value == null;
                        _vatDeductible = value ?? _vatDeductible;
                      }),
                    ),
                    if (_ownDeductible)
                      TextFormField(
                        controller: _deductible,
                        decoration: InputDecoration(
                          labelText: l10n.vatDeductiblePercent,
                          suffixText: '%',
                        ),
                        keyboardType: TextInputType.number,
                        validator: (_) => _deductiblePercent == null
                            ? l10n.vatDeductibleInvalid
                            : null,
                        onChanged: (_) => setState(() {}),
                      ),
                  ],
                ),
              ],
              if (gross != null) ...[
                const SizedBox(height: 12),
                _GrossLine(
                  gross: gross,
                  currency: _currency,
                  rate: foreign ? _rate(state) : null,
                ),
              ],
              const SizedBox(height: 16),
              _Payments(
                payments: _payments,
                paidWhole: _paidWhole,
                gross: gross,
                currency: _currency,
                outgoing: _direction == InvoiceDirection.outgoing,
                onAdd: () => _editPayment(),
                onEdit: (index) => _linked.containsKey(_payments[index].id)
                    ? _unlink(_payments[index])
                    : _editPayment(index: index),
                linked: _linked.keys.toSet(),
                onLink: invoicesOnly ? null : _linkEntry,
                onEditWhole: () => _editPayment(whole: true),
                booking: invoicesOnly || paidDates.isEmpty
                    ? null
                    : _Booking(
                        accounts: _accounts(state),
                        categories: l10n.sortedCategories(_categories(state)),
                        accountId: _paidAccountId,
                        categoryId: _categoryId,
                        currency: _currency,
                        rate: _paidRate,
                        rateHint: _exchangeRate.text,
                        // The entries chosen are on it.
                        onAccountChanged: _linked.isNotEmpty
                            ? null
                            : (id) => setState(() => _paidAccountId = id),
                        onCategoryChanged: (id) =>
                            setState(() => _categoryId = id),
                      ),
              ),
              if (vatRelevant && _direction == InvoiceDirection.outgoing) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.vatDateLine(
                    DateFormat.yMMMd(context.localeName).format(
                      Invoice.vatDateOf(
                        _direction,
                        _fulfillmentDate,
                        paidDates.lastOrNull,
                      ),
                    ),
                    Invoice.vatDateDays,
                  ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(l10n.save),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The gross amount, and in forints for another currency.
class _GrossLine extends StatelessWidget {
  const _GrossLine({required this.gross, required this.currency, this.rate});

  final int gross;
  final Currency currency;

  /// The exchange rate of another currency, if it is valid.
  final int? rate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.localeName;
    final textTheme = Theme.of(context).textTheme;
    final rate = this.rate;
    final huf = rate == null ? null : Invoice.convert(gross, currency, rate);
    // Wraps on a narrow phone with a big amount.
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('${l10n.grossAmount}: ', style: textTheme.bodyLarge),
        Text(
          currency.format(gross, locale),
          style: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        if (huf != null) ...[
          const SizedBox(width: 8),
          Text(
            '(${Currency.huf.format(huf, locale)})',
            style: textTheme.bodyMedium,
          ),
        ],
      ],
    );
  }
}

/// Where a payment is booked: the account and category of the entry, and
/// for another currency the payment's exchange rate.
class _Booking extends StatelessWidget {
  const _Booking({
    required this.accounts,
    required this.categories,
    required this.accountId,
    required this.categoryId,
    required this.currency,
    required this.rate,
    required this.rateHint,
    required this.onAccountChanged,
    required this.onCategoryChanged,
  });

  final List<Account> accounts;
  final List<EntryCategory> categories;
  final String? accountId;
  final String? categoryId;
  final Currency currency;
  final TextEditingController rate;

  /// The invoice's own rate, used if [rate] is empty.
  final String rateHint;

  /// Null: it can't be changed.
  final ValueChanged<String?>? onAccountChanged;
  final ValueChanged<String?> onCategoryChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(l10n.bookingText, style: Theme.of(context).textTheme.bodySmall),
        ResponsiveRow(
          children: [
            DropdownButtonFormField<String?>(
              key: ValueKey(('account', currency, accountId)),
              initialValue: accounts.any((a) => a.id == accountId)
                  ? accountId
                  : null,
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.bookedOn),
              items: [
                DropdownMenuItem(value: null, child: Text(l10n.notBooked)),
                for (final account in accounts)
                  DropdownMenuItem(
                    value: account.id,
                    child: Text(
                      '${account.name} (${account.currency.code})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: onAccountChanged,
            ),
            DropdownButtonFormField<String?>(
              key: ValueKey(('category', categoryId, categories.length)),
              initialValue: categories.any((c) => c.id == categoryId)
                  ? categoryId
                  : null,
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
              onChanged: onCategoryChanged,
            ),
          ],
        ),
        if (currency != Currency.huf)
          TextFormField(
            controller: rate,
            decoration: InputDecoration(
              labelText: l10n.paidExchangeRate,
              hintText: rateHint,
              helperText: l10n.paidExchangeRateHelper,
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (text) {
              final value = text?.trim() ?? '';
              if (value.isEmpty) return null;
              return parseExchangeRate(value) == null
                  ? l10n.exchangeRateInvalid
                  : null;
            },
          ),
      ],
    );
  }
}

/// The MNB's / ECB's rate of the rate date, shown (not typed in): where it
/// came from and its day; without it, downloading it or a button to.
class _OfficialRate extends StatelessWidget {
  const _OfficialRate({
    required this.currency,
    required this.quote,
    required this.source,
    required this.rateDate,
    required this.ofIssue,
    required this.downloading,
    required this.failed,
    required this.onDownload,
  });

  final Currency currency;
  final RateQuote? quote;
  final RateSource source;
  final DateTime rateDate;

  /// The rate date is the issue's (before the fulfillment).
  final bool ofIssue;
  final bool downloading;
  final bool failed;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.localeName;
    final quote = this.quote;
    final date = DateFormat.yMMMd(locale);
    final sourceName = l10n.rateSourceName(source);
    return InputDecorator(
      decoration: InputDecoration(
        labelText: l10n.exchangeRate,
        helperText: quote != null
            ? l10n.invoiceRateHelper(
                currency.code,
                sourceName,
                date.format(quote.date),
                ofIssue ? l10n.rateDayIssue : l10n.rateDayFulfillment,
              )
            : downloading
            ? l10n.downloadingRates
            : null,
        helperMaxLines: 2,
        errorText: quote != null || downloading
            ? null
            : failed
            ? l10n.rateDownloadFailed
            : l10n.noOfficialRate(sourceName, date.format(rateDate)),
        errorMaxLines: 2,
        suffixIcon: downloading
            ? const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : quote == null
            ? IconButton(
                tooltip: l10n.updateRates,
                onPressed: onDownload,
                icon: const Icon(Icons.download),
              )
            : null,
      ),
      child: Text(
        quote == null
            ? '–'
            : exchangeRateText((quote.rate * Invoice.rateScale).round()),
      ),
    );
  }
}

/// The payments of the invoice, each opens its dialog; [paidWhole] is one
/// of the whole amount (recorded with the invoice); what is paid of the
/// gross and what is open; the booking (account, category) below.
class _Payments extends StatelessWidget {
  const _Payments({
    required this.payments,
    required this.paidWhole,
    required this.gross,
    required this.currency,
    required this.outgoing,
    required this.onAdd,
    required this.onEdit,
    required this.onEditWhole,
    required this.linked,
    required this.onLink,
    required this.booking,
  });

  final List<InvoicePayment> payments;
  final PaidInvoice? paidWhole;
  final int? gross;
  final Currency currency;
  final bool outgoing;
  final VoidCallback onAdd;
  final ValueChanged<int> onEdit;
  final VoidCallback onEditWhole;

  /// The ids of the payments that are entries chosen, not saved yet.
  final Set<String> linked;

  /// Chooses an entry recorded before; null if there are none (an invoices
  /// only user).
  final VoidCallback? onLink;
  final Widget? booking;

  static IconData _icon(PaymentMethod method) => switch (method) {
    PaymentMethod.transfer => Icons.account_balance_outlined,
    PaymentMethod.cash => Icons.payments_outlined,
    PaymentMethod.card => Icons.credit_card,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.localeName;
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final date = DateFormat.yMMMd(locale);
    final gross = this.gross;
    final whole = paidWhole;
    final parts = payments.fold<int>(0, (sum, p) => sum + p.amount);
    // The one of the whole amount pays the rest.
    final paid = whole != null && gross != null ? gross : parts;
    final open = gross == null ? null : gross - paid;
    String line(PaymentMethod method, DateTime day, String note) => [
      date.format(day),
      l10n.paymentMethodName(method),
      if (note.isNotEmpty) note,
    ].join(' · ');
    final booking = this.booking;
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            title: Text(l10n.payments, style: textTheme.titleMedium),
            trailing: TextButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: Text(l10n.addPayment),
            ),
          ),
          // Across the whole width: not squeezed beside the button.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              outgoing ? l10n.paidRevenueText : l10n.paidCostText,
              style: textTheme.bodySmall,
            ),
          ),
          if (payments.isEmpty && whole == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(l10n.noPayments, style: textTheme.bodySmall),
            ),
          if (onLink != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: onLink,
                  icon: const Icon(Icons.link),
                  label: Text(l10n.linkEntry),
                ),
              ),
            ),
          for (final (i, payment) in payments.indexed)
            ListTile(
              dense: true,
              leading: Icon(
                linked.contains(payment.id)
                    ? Icons.link
                    : _icon(payment.method),
              ),
              title: Text(line(payment.method, payment.date, payment.note)),
              trailing: Text(
                currency.format(payment.amount, locale),
                style: textTheme.bodyLarge,
              ),
              onTap: () => onEdit(i),
            ),
          if (whole != null)
            ListTile(
              dense: true,
              leading: Icon(_icon(whole.method)),
              title: Text(line(whole.method, whole.date, whole.note)),
              subtitle: Text(l10n.wholeAmount),
              trailing: Text(
                gross == null ? '' : currency.format(gross - parts, locale),
                style: textTheme.bodyLarge,
              ),
              onTap: onEditWhole,
            ),
          if (gross != null && (payments.isNotEmpty || whole != null))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(
                children: [
                  Icon(
                    open == 0 ? Icons.check_circle : Icons.schedule,
                    size: 16,
                    color: open == 0 ? incomeColor : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      open == 0
                          ? l10n.paid
                          : '${l10n.paidOfGross(currency.format(paid, locale), currency.format(gross, locale))} · ${l10n.openAmount(currency.format(open!, locale))}',
                      style: textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          if (booking != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: booking,
            ),
        ],
      ),
    );
  }
}
