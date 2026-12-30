import 'package:fineva/data/data_export.dart';
import 'package:fineva/l10n/l10n.dart';
import 'package:fineva/pages/pages.dart';
import 'package:fineva/providers/providers.dart';
import 'package:fineva/utils/utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'calculator.dart';

/// No database: the given state; remembers what was saved.
class _FakeFinance extends FinanceNotifier {
  _FakeFinance(this.initial);

  final FinanceState initial;
  final entries = <Entry>[];
  final rates = <ExchangeRate>[];

  @override
  FinanceState build() => initial;

  @override
  Future<bool> saveEntry(Entry entry) async {
    entries.add(entry);
    return true;
  }

  @override
  Future<bool> saveManualRate(ExchangeRate rate) async {
    rates.add(rate);
    return true;
  }
}

/// No network: counts the downloads asked for.
class _FakeRates extends RatesNotifier {
  int updates = 0;

  @override
  Future<void> update({bool atStart = false}) async => updates++;
}

const _anna = Profile(id: '1', name: 'Anna');
const _euro = Account(
  id: '2',
  userId: '1',
  name: 'Euro',
  currency: Currency.eur,
);

void main() {
  late _FakeFinance finance;
  late _FakeRates rates;

  /// A new entry on the euro account, opened from a button.
  Future<void> pumpEntry(
    WidgetTester tester, {
    bool withRates = true,
    bool calculator = true,
    List<EntryCategory> categories = const [],
    List<Entry> entries = const [],
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({shareLocaleKey: 'en'});
    final prefs = await SharedPreferences.getInstance();
    finance = _FakeFinance(
      FinanceState(
        loaded: true,
        profiles: const [_anna],
        profile: _anna,
        accounts: const [
          Account(id: '1', userId: '1', name: 'Bank'),
          _euro,
        ],
        categories: categories,
        entries: entries,
        rates: RateBook([
          if (withRates)
            ExchangeRate(
              source: RateSource.mnb,
              date: DateTime(2026, 11, 20),
              currency: Currency.eur,
              base: Currency.huf,
              rate: 380.1234,
            ),
        ]),
      ),
    );
    rates = _FakeRates();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          financeProvider.overrideWith(() => finance),
          ratesProvider.overrideWith(() => rates),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => const EntryPage(account: _euro),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    if (calculator) await closeCalculator(tester);
  }

  Finder rateField() => find.widgetWithText(TextFormField, 'Exchange rate');

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(TextFormField, 'Amount'));
    await tester.pumpAndSettle();
    await calculate(tester, '10');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
  }

  testWidgets('a new entry starts with the calculator, then back to the form', (
    tester,
  ) async {
    await pumpEntry(tester, calculator: false);
    // Not without an amount.
    Finder key(String text) => find.widgetWithText(FilledButton, text);
    await tester.tap(find.byTooltip('Done'));
    await tester.pumpAndSettle();
    expect(key('7'), findsOneWidget);
    for (final text in ['1', '2', '.', '5', '×', '3']) {
      await tester.tap(key(text));
      await tester.pump();
    }
    expect(find.text('12.5 × 3'), findsOneWidget);
    expect(find.text('= €37.50'), findsOneWidget);
    await tester.tap(find.byTooltip('Done'));
    await tester.pumpAndSettle();
    expect(key('7'), findsNothing);
    expect(find.text('37.50'), findsOneWidget);

    // Tapped again it goes on from there; closed, the amount stays.
    await tester.tap(find.widgetWithText(TextFormField, 'Amount'));
    await tester.pumpAndSettle();
    await tester.tap(key('+'));
    await tester.tap(key('1'));
    await tester.pump();
    expect(find.text('= €38.50'), findsOneWidget);
    await closeCalculator(tester);
    expect(find.text('37.50'), findsOneWidget);
  });

  testWidgets('on a computer the amount is typed, in a narrow window too', (
    tester,
  ) async {
    await pumpEntry(tester, calculator: false);
    expect(find.byTooltip('Done'), findsNothing);
    final amount = find.widgetWithText(TextFormField, 'Amount');
    await tester.enterText(amount, '12,5');
    expect(find.text('12,5'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets("the category's earlier notes are offered, fitting what is "
      'typed', (tester) async {
    const food = EntryCategory(
      id: 'f',
      userId: '1',
      name: 'Groceries',
      type: EntryType.expense,
      color: 0xFF000000,
    );
    Entry entry(String note, {String? category = 'f', String? invoice}) =>
        Entry(
          accountId: '2',
          categoryId: category,
          type: EntryType.expense,
          amount: 100,
          date: DateTime(2026, 11, 20),
          note: note,
          invoiceId: invoice,
        );
    await pumpEntry(
      tester,
      categories: const [food],
      entries: [
        entry('Lidl'),
        entry('Márket'),
        entry('lidl'),
        entry(''),
        entry('Fuel', category: null),
        entry('A-1 · Partner', invoice: '7'),
      ],
    );
    List<String?> offered() => [
      for (final chip in tester.widgetList<ActionChip>(find.byType(ActionChip)))
        (chip.label as Text).data,
    ];
    // Of no category yet.
    expect(offered(), isEmpty);
    await tester.tap(find.byType(DropdownButtonFormField<String?>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Groceries').last);
    await tester.pumpAndSettle();
    expect(offered(), ['Lidl', 'Márket']);

    final note = find.widgetWithText(TextFormField, 'Note');
    await tester.enterText(note, 'mar');
    await tester.pumpAndSettle();
    expect(offered(), ['Márket']);
    await tester.tap(find.byType(ActionChip));
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(note).controller!.text, 'Márket');
    expect(offered(), isEmpty);
  });

  testWidgets('more notes than fit are scrolled under the note, also above '
      'the keyboard', (tester) async {
    await pumpEntry(
      tester,
      categories: const [
        EntryCategory(
          id: 'f',
          userId: '1',
          name: 'Groceries',
          type: EntryType.expense,
        ),
      ],
      entries: [
        for (var i = 1; i <= 30; i++)
          Entry(
            accountId: '2',
            categoryId: 'f',
            type: EntryType.expense,
            amount: 100,
            date: DateTime(2026, 11, 20),
            note: 'Earlier note number $i',
          ),
      ],
    );
    await tester.tap(find.byType(DropdownButtonFormField<String?>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Groceries').last);
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    final note = find.widgetWithText(TextFormField, 'Note');
    await tester.enterText(note, 'number');
    await tester.pumpAndSettle();

    final box = find.ancestor(
      of: find.byType(Wrap).last,
      matching: find.byType(SingleChildScrollView),
    );
    // 800 high, 300 of it the keyboard.
    expect(tester.getRect(box).bottom, lessThanOrEqualTo(500));
    final last = find.widgetWithText(ActionChip, 'Earlier note number 30');
    expect(last.hitTestable(), findsNothing);
    await tester.drag(box, const Offset(0, -2000));
    await tester.pumpAndSettle();
    await tester.tap(last.hitTestable());
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextFormField>(note).controller!.text,
      'Earlier note number 30',
    );
  });

  testWidgets("the day's downloaded rate is offered and saved exactly", (
    tester,
  ) async {
    await pumpEntry(tester);
    expect(
      find.descendant(of: rateField(), matching: find.text('380.12')),
      findsOneWidget,
    );
    expect(find.textContaining('Ft / 1 EUR on the day · MNB'), findsOneWidget);
    await save(tester);
    final entry = finance.entries.single;
    expect(entry.rate, 380.1234);
    expect(entry.rateSource, RateSource.mnb);
    expect(finance.rates, isEmpty);
  });

  testWidgets('a rate typed in is marked, can go back to the downloaded one, '
      "and is the day's rate when saved", (tester) async {
    await pumpEntry(tester);
    await tester.enterText(rateField(), '385,5');
    await tester.pumpAndSettle();
    expect(find.textContaining('· typed in'), findsOneWidget);

    await tester.tap(find.byTooltip('Back to the downloaded rate'));
    await tester.pumpAndSettle();
    expect(find.textContaining('· MNB'), findsOneWidget);
    expect(find.byTooltip('Back to the downloaded rate'), findsNothing);

    await tester.enterText(rateField(), '385,5');
    await tester.pumpAndSettle();
    await save(tester);
    final entry = finance.entries.single;
    expect(entry.rate, 385.5);
    expect(entry.rateSource, RateSource.manual);
    final rate = finance.rates.single;
    expect(rate.source, RateSource.manual);
    expect(rate.currency, Currency.eur);
    expect(rate.base, Currency.huf);
    expect(rate.rate, 385.5);
    expect(rate.date, entry.date);
  });

  testWidgets('without rates the field offers to download them', (
    tester,
  ) async {
    await pumpEntry(tester, withRates: false);
    expect(find.textContaining('no downloaded rate'), findsOneWidget);
    await tester.tap(find.byTooltip('Download the rates now'));
    await tester.pumpAndSettle();
    expect(rates.updates, 1);
    // A private person's rate isn't required.
    await save(tester);
    expect(finance.entries.single.rate, isNull);
  });
}
