import 'package:fineva/config/config.dart';
import 'package:fineva/data/data_export.dart';
import 'package:fineva/l10n/l10n.dart';
import 'package:fineva/pages/business_tabs.dart';
import 'package:fineva/pages/pages.dart';
import 'package:fineva/providers/providers.dart';
import 'package:fineva/utils/utils.dart';
import 'package:fineva/widgets/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// No database: the given state; remembers the saved invoice.
class _FakeFinance extends FinanceNotifier {
  _FakeFinance(this.initial);

  final FinanceState initial;
  Invoice? saved;
  Map<String, String>? links;
  (Invoice, Entry)? linked;

  @override
  Future<bool> saveLinked(Invoice invoice, Map<String, String> entries) {
    links = entries;
    return saveInvoice(invoice);
  }

  @override
  Future<bool> linkEntry(Invoice opened, Entry entry) async {
    linked = (opened, entry);
    return true;
  }

  @override
  FinanceState build() => initial;

  @override
  Future<bool> saveInvoice(Invoice invoice) async {
    saved = invoice;
    state = FinanceState(
      loaded: true,
      profiles: initial.profiles,
      profile: initial.profile,
      accounts: initial.accounts,
      invoices: [invoice, ...initial.invoices],
    );
    return true;
  }
}

const _ev = Profile(
  id: '1',
  name: 'Kiss Anna',
  taxNumber: '10773381-2-44',
  userType: UserType.soleProprietor,
  taxRegime: TaxRegime.flatRate,
  vatStatus: VatStatus.registered,
);

/// With both kinds of invoices on the business page.
final _itemized = _ev.copyWith(taxRegime: TaxRegime.itemized);

void main() {
  late _FakeFinance finance;

  Future<void> pumpApp(
    WidgetTester tester, {
    Profile profile = _ev,
    String? location,
    List<Entry> entries = const [],
    bool paid = true,
    Size size = const Size(360, 800),
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({shareLocaleKey: 'en'});
    final prefs = await SharedPreferences.getInstance();
    finance = _FakeFinance(
      FinanceState(
        loaded: true,
        profiles: [profile],
        profile: profile,
        accounts: const [Account(id: '1', userId: '1', name: 'Bank')],
        entries: entries,
        invoices: [
          Invoice(
            id: '1',
            userId: '1',
            direction: InvoiceDirection.outgoing,
            number: '2026/001',
            partnerName: 'Ügyfél Kft.',
            issueDate: DateTime(DateTime.now().year, 1, 5),
            fulfillmentDate: DateTime(DateTime.now().year, 1, 5),
            netAmount: 1000000,
            vatCode: VatCode.vat27,
            vatAmount: 270000,
            payments: [
              if (paid)
                InvoicePayment(
                  id: 'p1',
                  invoiceId: '1',
                  date: DateTime(DateTime.now().year, 1, 20),
                  amount: 1270000,
                ),
            ],
          ),
        ],
      ),
    );
    final router = GoRouter(
      navigatorKey: navigationKey,
      initialLocation: location ?? Routes.business.path,
      routes: appRoutes,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          financeProvider.overrideWith(() => finance),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  // Scrolls the page's list (built lazily) until [finder] is there.
  Future<void> show(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await show(tester, finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, String label, String text) async {
    final finder = find.widgetWithText(TextFormField, label);
    await show(tester, finder);
    await tester.enterText(finder, text);
    await tester.pumpAndSettle();
  }

  testWidgets('only the incoming invoices; the taxes and the VAT on their own '
      'page', (tester) async {
    await pumpApp(tester);
    expect(find.widgetWithText(AppBar, 'Incoming invoices'), findsOneWidget);
    expect(find.byType(SegmentedButton<InvoiceDirection>), findsNothing);
    expect(find.byType(TabBar), findsNothing);
    // The outgoing one is in the revenue record.
    expect(find.text('Ügyfél Kft.'), findsNothing);
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationDrawer),
        matching: find.text('Taxation'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Taxation'), findsOneWidget);
    expect(find.widgetWithText(Tab, 'Flat-rate tax'), findsOneWidget);
    expect(find.widgetWithText(Tab, 'VAT'), findsOneWidget);
    expect(find.text('New invoice'), findsNothing);
    // The flat-rate tax view: a quarter or the summary chosen, sent from
    // beside it.
    expect(find.byType(DropdownButtonFormField<int>), findsOneWidget);
    expect(find.byTooltip('Send or save'), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Q1').last);
    await tester.pumpAndSettle();
    // Revenue of Q1: the paid net.
    expect(find.text(Currency.huf.format(1000000, 'en')), findsWidgets);

    await tester.tap(find.widgetWithText(Tab, 'VAT'));
    await tester.pumpAndSettle();
    expect(find.byType(VatTab), findsOneWidget);
  });

  testWidgets('KATA with VAT: the taxation has only the VAT', (tester) async {
    await pumpApp(
      tester,
      profile: _ev.copyWith(taxRegime: TaxRegime.kata),
      location: Routes.taxation.path,
    );
    expect(find.byType(VatTab), findsOneWidget);
    expect(find.byType(TabBar), findsNothing);
  });

  test('the taxation is in the menu of who has taxes counted', () {
    bool shown(Profile? profile) =>
        MainDestination.visible(profile).contains(MainDestination.taxation);
    expect(shown(_ev), isTrue);
    expect(shown(_ev.copyWith(taxRegime: TaxRegime.itemized)), isTrue);
    // KATA: only for the VAT.
    final kata = _ev.copyWith(taxRegime: TaxRegime.kata);
    expect(shown(kata), isTrue);
    final exemptKata = kata.copyWith(vatStatus: VatStatus.exempt);
    expect(shown(exemptKata), isFalse);
    expect(shown(exemptKata.copyWith(euReporting: true)), isTrue);
    // An invoices only user has the flat-rate tax page.
    final invoicesOnly = _ev.copyWith(vatStatus: VatStatus.exempt);
    expect(shown(invoicesOnly), isFalse);
    expect(
      MainDestination.visible(invoicesOnly),
      contains(MainDestination.flatRate),
    );
    expect(shown(_ev.copyWith(userType: UserType.personal)), isFalse);
    expect(shown(null), isFalse);
  });

  testWidgets('itemized: the income and cost record has the revenue and the '
      "costs in total, of the business page's year", (tester) async {
    await pumpApp(
      tester,
      profile: _ev.copyWith(taxRegime: TaxRegime.itemized),
      location: Routes.entries.path,
    );
    expect(find.text('Revenue'), findsOneWidget);
    expect(find.text('Costs'), findsOneWidget);
    expect(find.text('Gross total'), findsNWidgets(2));
    final gross = Currency.huf.format(1270000, 'en');
    expect(find.text(gross), findsOneWidget);
    expect(find.text('${DateTime.now().year}'), findsOneWidget);

    // The year before: shared with the business page.
    await tester.tap(find.byTooltip('Previous year'));
    await tester.pumpAndSettle();
    expect(find.text('${DateTime.now().year - 1}'), findsOneWidget);
    expect(find.text(gross), findsNothing);
    GoRouter.of(tester.element(find.byType(Scaffold).last))
        .go(Routes.business.path);
    await tester.pumpAndSettle();
    expect(find.text('${DateTime.now().year - 1}'), findsOneWidget);
    expect(find.text('Gross total'), findsNothing);
  });

  testWidgets('a new EU invoice offers the EU VAT codes and is saved', (
    tester,
  ) async {
    await pumpApp(tester, profile: _itemized);
    await tap(tester, find.text('New invoice'));
    expect(find.text('Outgoing (revenue)'), findsOneWidget);

    await enter(tester, 'Invoice number', '2026/002');
    await tap(tester, find.text('EU'));
    // The service to an EU business is the default there.
    expect(
      find.text('EUFAD37 – service to an EU business (reverse charge)'),
      findsOneWidget,
    );
    await tester.enterText(find.widgetWithText(TextFormField, 'Net'), '500000');
    await tester.pumpAndSettle();
    // No VAT field for a code without a rate.
    expect(find.widgetWithText(TextFormField, 'VAT'), findsNothing);
    await tap(tester, find.text('Save'));

    final saved = finance.saved!;
    expect(saved.number, '2026/002');
    expect(saved.partnerLocation, PartnerLocation.eu);
    expect(saved.vatCode, VatCode.eufad37);
    expect(saved.netAmount, 500000);
    expect(saved.vatAmount, 0);
  });

  testWidgets('a domestic invoice gets 27% VAT from the net', (tester) async {
    await pumpApp(tester, profile: _itemized);
    await tap(tester, find.text('New invoice'));
    await enter(tester, 'Invoice number', 'A-1');
    await enter(tester, 'Net', '1000');
    expect(find.text('270'), findsOneWidget);
    await tap(tester, find.text('Save'));
    expect(finance.saved?.vatCode, VatCode.vat27);
    expect(finance.saved?.gross, 1270);
  });

  testWidgets('the deductible VAT of an incoming invoice: 100%, a usual '
      'part or an own one', (tester) async {
    await pumpApp(
      tester,
      profile: _itemized.copyWith(vatStatus: VatStatus.registered),
    );
    await tap(tester, find.text('New invoice'));
    // Nothing to deduct of a sale.
    expect(find.text('Deductible VAT'), findsNothing);
    await tap(tester, find.text('Incoming (cost)'));
    await enter(tester, 'Invoice number', 'B-1');
    await enter(tester, 'Net', '10000');
    final deducted = find.textContaining('Deducted: ');
    expect(tester.widget<Text>(deducted).data, contains('2,700'));

    await tap(tester, find.text('100%'));
    await tap(tester, find.text('50%').last);
    expect(tester.widget<Text>(deducted).data, contains('1,350'));

    await tap(tester, find.text('50%'));
    await tap(tester, find.text('Other').last);
    await enter(tester, 'Deductible part', '120');
    await tap(tester, find.text('Save'));
    expect(find.text('A whole number from 0 to 100'), findsOneWidget);
    expect(finance.saved, isNull);
    await enter(tester, 'Deductible part', '30');
    await tap(tester, find.text('Save'));
    expect(finance.saved?.vatDeductible, 30);
    expect(finance.saved?.gross, 12700);
  });

  testWidgets('a VAT exempt one has no deductible VAT to give', (tester) async {
    await pumpApp(
      tester,
      profile: _itemized.copyWith(vatStatus: VatStatus.exempt),
    );
    await tap(tester, find.text('New invoice'));
    await tap(tester, find.text('Incoming (cost)'));
    await enter(tester, 'Net', '10000');
    expect(find.text('Deductible VAT'), findsNothing);
  });

  testWidgets('itemized taxation: setup, the year and the assets', (
    tester,
  ) async {
    await pumpApp(
      tester,
      profile: _ev.copyWith(
        taxRegime: TaxRegime.itemized,
        vatStatus: VatStatus.exempt,
      ),
      location: Routes.taxation.path,
    );
    expect(find.widgetWithText(Tab, 'Itemized tax'), findsOneWidget);
    // No category has a treatment yet.
    expect(find.text('Add the business categories'), findsOneWidget);
    expect(find.text('Entrepreneurial income tax (9%)'), findsWidgets);

    await tap(tester, find.text('Assets'));
    expect(find.text('No assets yet.'), findsOneWidget);
    await tap(tester, find.text('New asset'));
    expect(find.text('Yearly depreciation rate'), findsOneWidget);
  });

  Entry entry(String id, int amount) => Entry(
    id: id,
    accountId: '1',
    type: EntryType.income,
    amount: amount,
    date: DateTime(DateTime.now().year, 1, 10),
    note: 'transfer $id',
  );

  testWidgets('a new invoice paid by an entry recorded before', (tester) async {
    await pumpApp(
      tester,
      location: Routes.revenueRecord.path,
      entries: [entry('e1', 5000), entry('e2', 1270), entry('e3', 900)],
    );
    await tester.tap(find.text('New revenue'));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Choose a recorded entry'));
    expect(find.text('Enter the amount of the invoice first.'), findsOneWidget);
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first)
        .clearSnackBars();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.widgetWithText(TextFormField, 'Invoice number'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await enter(tester, 'Invoice number', '2026/002');
    await enter(tester, 'Net', '1000');
    await tap(tester, find.text('Choose a recorded entry'));
    // More than the invoice: not offered; the whole amount first.
    expect(find.text('transfer e1'), findsNothing);
    expect(
      tester.getTopLeft(find.text('transfer e2')).dy,
      lessThan(tester.getTopLeft(find.text('transfer e3')).dy),
    );
    await tester.tap(find.text('transfer e2'));
    await tester.pumpAndSettle();
    expect(find.text('Paid'), findsOneWidget);

    // Disconnected, then chosen again.
    await tester.tap(find.textContaining('transfer e2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Disconnect'));
    await tester.pumpAndSettle();
    expect(find.textContaining('transfer e2'), findsNothing);
    await tap(tester, find.text('Choose a recorded entry'));
    await tester.tap(find.text('transfer e2'));
    await tester.pumpAndSettle();

    await tap(tester, find.text('Save'));
    final payment = finance.saved!.payments.single;
    expect(payment.amount, 1270);
    expect(finance.saved!.paidAccountId, '1');
    expect(finance.links, {payment.id: 'e2'});
  });

  Entry booked() => Entry(
    id: 'p',
    accountId: '1',
    type: EntryType.income,
    amount: 1270000,
    date: DateTime(DateTime.now().year, 1, 20),
    invoiceId: '1',
    paymentId: 'p1',
  );
  String huf(int amount) => Currency.huf.format(amount, 'en');

  testWidgets('the record: the net, the VAT and the gross of a revenue, the '
      'total; one without an invoice in red, in the taxes too', (tester) async {
    await pumpApp(
      tester,
      location: Routes.revenueRecord.path,
      entries: [entry('e1', 5000), booked()],
    );
    expect(find.text('Ügyfél Kft.'), findsOneWidget);
    expect(find.textContaining('VAT (27%): ${huf(270000)}'), findsOneWidget);
    expect(find.text('Gross: ${huf(1270000)}'), findsOneWidget);
    await show(tester, find.text('Invoice data missing'));
    final red = tester.widget<Text>(find.text('Invoice data missing'));
    final context = tester.element(find.byType(RevenueRecordPage));
    expect(red.style!.color, Theme.of(context).colorScheme.error);
    await show(tester, find.text('Summary'));
    final note =
        '1 revenue entry (${huf(5000)}) not connected to an invoice: '
        'not in the calculation.';
    await show(tester, find.text(note));
    for (final amount in [1270000, -270000, 1000000]) {
      expect(find.widgetWithText(AmountRow, huf(amount)), findsOneWidget);
    }

    GoRouter.of(context).go(Routes.taxation.path);
    await tester.pumpAndSettle();
    expect(find.text(note), findsOneWidget);
    await tester.tap(find.widgetWithText(Tab, 'VAT'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Q2'));
    await tester.pumpAndSettle();
    expect(find.text(note), findsNothing);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Q1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(note));
    await tester.pumpAndSettle();
    expect(find.byType(RevenueRecordPage), findsOneWidget);
  });

  testWidgets('a revenue without an invoice gets it on the form filled from '
      'it', (tester) async {
    await pumpApp(
      tester,
      location: Routes.revenueRecord.path,
      entries: [entry('e1', 12700)],
    );
    await tap(tester, find.text('transfer e1'));
    expect(find.widgetWithText(AppBar, 'New revenue'), findsOneWidget);
    await enter(tester, 'Invoice number', '2026/009');
    // 27% in what came in; another code: its parts, not more.
    await show(tester, find.widgetWithText(TextFormField, 'Net'));
    expect(find.widgetWithText(TextFormField, '10000'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '2700'), findsOneWidget);
    final code = find.byType(DropdownButtonFormField<VatCode>);
    await tester.scrollUntilVisible(
      code,
      -100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(code);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('AAM').last);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, '12700'), findsOneWidget);
    await tap(tester, find.text('Save'));
    final saved = finance.saved!;
    expect(saved.isPaid, isTrue);
    expect(saved.gross, 12700);
    expect(saved.fulfillmentDate, entry('e1', 1).date);
    expect(finance.links, {saved.payments.single.id: 'e1'});
  });

  testWidgets('a revenue without an invoice: an open one it fits offered', (
    tester,
  ) async {
    await pumpApp(
      tester,
      location: Routes.revenueRecord.path,
      entries: [entry('e1', 70000)],
      paid: false,
    );
    await tap(tester, find.text('transfer e1'));
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Ügyfél Kft.'),
      ),
    );
    await tester.pumpAndSettle();
    expect(finance.linked?.$1.id, '1');
    expect(finance.linked?.$2.id, 'e1');
  });

  testWidgets('an open one: received once its day is given; without the day '
      'it is open again', (tester) async {
    await pumpApp(tester, location: Routes.revenueRecord.path, paid: false);
    expect(find.text('Open, not received yet (1)'), findsOneWidget);
    expect(find.text('No revenue received in this year.'), findsWidgets);
    await tester.tap(find.text('Ügyfél Kft.'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Edit revenue'), findsOneWidget);
    final received = find.widgetWithText(DateField, 'Received on');
    await show(tester, received);
    await tester.ensureVisible(received);
    await tester.pumpAndSettle();
    await tester.tap(received);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Save'));
    final saved = finance.saved!;
    expect(saved.isPaid, isTrue);
    expect(saved.payments.single.date, currentDay());
    // Booked on the account by itself.
    expect(saved.paidAccountId, '1');
  });

  testWidgets('a received one keeps its payment, which follows the amount; '
      'the day cleared: open', (tester) async {
    await pumpApp(tester, location: Routes.revenueRecord.path);
    await tester.tap(find.text('Ügyfél Kft.'));
    await tester.pumpAndSettle();
    await enter(tester, 'Net', '2000');
    await tap(tester, find.text('Save'));
    expect(finance.saved!.payments.single.id, 'p1');
    expect(finance.saved!.payments.single.amount, 2540);
    expect(
      finance.saved!.payments.single.date,
      DateTime(DateTime.now().year, 1, 20),
    );
  });

  for (final (name, profile) in [
    ('VAT registered', _ev),
    ('exempt', _ev.copyWith(vatStatus: VatStatus.exempt)),
    ('KATA', _ev.copyWith(taxRegime: TaxRegime.kata)),
  ]) {
    testWidgets('on a wide screen every record is the same table: $name', (
      tester,
    ) async {
      await pumpApp(
        tester,
        profile: profile,
        location: Routes.revenueRecord.path,
        entries: [booked()],
        size: const Size(1600, 1000),
      );
      final table = tester.widget<DataTable>(find.byType(DataTable));
      expect(
        [
          for (final column in table.columns)
            ((column.label as ConstrainedBox).child! as Text).data,
        ],
        [
          'No.',
          'Document no.',
          'Customer / tax number',
          'Issued on',
          'Fulfilled on (VAT)',
          'Received on',
          'Payment',
          'Net revenue (HUF)',
          'VAT rate',
          'VAT (HUF)',
          'Gross revenue (HUF)',
          'Note',
        ],
      );
      // The revenue and the total.
      expect(table.rows, hasLength(2));
      expect(find.text('27%'), findsOneWidget);
      expect(find.text('270,000'), findsNWidgets(2));
      await tester.tap(find.text('Ügyfél Kft.'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Edit revenue'), findsOneWidget);
    });
  }

  testWidgets('the search', (tester) async {
    await pumpApp(
      tester,
      location: Routes.revenueRecord.path,
      entries: [entry('e1', 5000), booked()],
    );
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ugyfel');
    await tester.pumpAndSettle();
    expect(find.text('Ügyfél Kft.'), findsOneWidget);
    expect(find.text('transfer e1'), findsNothing);
  });

  test('what came in without an invoice: not an invoices only user\'s', () {
    FinanceState state(Profile profile) => FinanceState(
      loaded: true,
      profile: profile,
      entries: [entry('e1', 5000), booked()],
    );
    final year = DateTime.now().year;
    List<Entry> unlinked(Profile profile) =>
        state(profile).unlinkedIn(DateTime(year), DateTime(year + 1));
    expect(unlinked(_ev).map((e) => e.id), ['e1']);
    expect(unlinked(_ev.copyWith(vatStatus: VatStatus.exempt)), isEmpty);
    // An itemized user's: only in a revenue category.
    expect(unlinked(_itemized), isEmpty);
  });

  testWidgets('an entry connected to an invoice recorded after it', (
    tester,
  ) async {
    await pumpApp(
      tester,
      location: Routes.dashboard.path,
      entries: [entry('e1', 70000)],
      paid: false,
    );
    navigationKey.currentContext!.push(
      Routes.entry.path,
      extra: finance.initial.entries.single,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Connect to an invoice'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Connect to an invoice'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ügyfél Kft.'));
    await tester.pumpAndSettle();
    expect(finance.linked?.$1.id, '1');
    expect(finance.linked?.$2.id, 'e1');
    expect(find.text('Connected to the invoice.'), findsOneWidget);
    expect(find.text('Connect to an invoice'), findsNothing);
  });
}
