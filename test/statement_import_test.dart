import 'package:fineva/config/config.dart';
import 'package:fineva/data/data_export.dart';
import 'package:fineva/l10n/l10n.dart';
import 'package:fineva/pages/pages.dart';
import 'package:fineva/providers/providers.dart';
import 'package:fineva/utils/utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_database.dart';

const _anna = Profile(id: 'u', name: 'Kiss Anna');
const _bank = Account(
  id: 'bank',
  userId: 'u',
  name: 'OTP',
  type: AccountType.bank,
  bankAccount: '11773016-01234567-00000000',
);
const _cash = Account(id: 'cash', userId: 'u', name: 'Cash');
const _savings = Account(
  id: 'savings',
  userId: 'u',
  name: 'Savings',
  type: AccountType.savings,
  bankAccount: '11773016-07654321',
);
const _food = EntryCategory(id: 'food', name: 'Food', type: EntryType.expense);
const _fees = EntryCategory(id: 'fees', name: 'Fees', type: EntryType.expense);
const _pay = EntryCategory(id: 'pay', name: 'Pay', type: EntryType.income);

StatementLine _line(int day, int amount, String text, {int? made}) =>
    StatementLine(
      booked: DateTime(2026, 11, day),
      made: made == null ? null : DateTime(2026, 11, made),
      amount: amount,
      description: text,
    );

BankStatement _statement(
  List<StatementLine> lines, {
  String number = '11773016-01234567',
  Currency currency = Currency.huf,
}) => BankStatement(
  accountNumber: number,
  currency: currency,
  number: '011/2026',
  from: DateTime(2026, 11),
  to: DateTime(2026, 11, 30),
  opening: 1000,
  closing: lines.fold(1000, (sum, line) => sum + line.amount),
  lines: lines,
);

Entry _entry(
  String id,
  int day,
  int amount, {
  String account = 'bank',
  String? category,
  String note = '',
  bool opening = false,
  String? transfer,
}) => Entry(
  id: id,
  accountId: account,
  categoryId: category,
  type: amount < 0 ? EntryType.expense : EntryType.income,
  amount: amount.abs(),
  date: DateTime(2026, 11, day),
  note: note,
  opening: opening,
  transferId: transfer,
);

FinanceState _state(List<Entry> entries) => FinanceState(
  loaded: true,
  profiles: const [_anna],
  profile: _anna,
  accounts: const [_bank, _cash, _savings],
  categories: const [_food, _fees, _pay],
  entries: entries,
);

/// No database: remembers what was saved.
class _FakeFinance extends FinanceNotifier {
  _FakeFinance(this.initial);

  final FinanceState initial;
  List<Entry>? entries;
  Map<String, ({Entry from, Entry to})>? transfers;

  @override
  FinanceState build() => initial;

  @override
  Future<bool> saveStatement(
    List<Entry> entries,
    Map<String, ({Entry from, Entry to})> transfers,
  ) async {
    this.entries = entries;
    this.transfers = transfers;
    return true;
  }
}

void main() {
  group('whose statement it is', () {
    test('the zeros at the end and the IBAN do not matter', () {
      final statement = _statement(const []);
      expect(StatementImport.mismatch(_bank, statement), isNull);
      expect(
        StatementImport.mismatch(
          _bank.copyWith(bankAccount: 'HU42 1177 3016 0123 4567 0000 0000'),
          statement,
        ),
        isNull,
      );
    });

    test('another account, another currency, no number', () {
      final statement = _statement(const []);
      expect(
        StatementImport.mismatch(_savings, statement),
        StatementMismatch.account,
      );
      expect(
        StatementImport.mismatch(_bank.copyWith(bankAccount: ''), statement),
        StatementMismatch.unknownNumber,
      );
      expect(
        StatementImport.mismatch(
          _bank,
          _statement(const [], currency: Currency.eur),
        ),
        StatementMismatch.currency,
      );
      expect(StatementImport.accountOf(_state([]), statement), _bank);
    });
  });

  group('what is recorded already', () {
    List<String?> recorded(List<Entry> entries, List<StatementLine> lines) => [
      for (final item in StatementImport.plan(
        _state(entries),
        _bank,
        _statement(lines),
      ))
        item.recorded?.id,
    ];

    test('the same amount about that day, each entry only once', () {
      expect(
        recorded(
          [
            _entry('far', 20, -500),
            _entry('near', 6, -500),
            _entry('income', 6, 500),
            _entry('elsewhere', 6, -500, account: 'cash'),
          ],
          [_line(5, -500, 'SHOP'), _line(6, -500, 'SHOP')],
        ),
        // The one of the same day has it.
        [null, 'near'],
      );
    });

    test('recorded on the day of the card payment', () {
      expect(
        recorded(
          [_entry('paid', 2, -500)],
          [_line(9, -500, 'SHOP', made: 2), _line(9, -500, 'SHOP')],
        ),
        ['paid', null],
      );
    });

    test('the opening balance is none; what is before it has it', () {
      final items = StatementImport.plan(
        _state([_entry('opening', 5, 700, opening: true)]),
        _bank,
        _statement([_line(4, 700, 'A'), _line(5, 700, 'B')]),
      );
      expect([for (final i in items) i.recorded], [null, null]);
      expect([for (final i in items) i.isNew], [false, true]);
    });

    test('imported before: known by its id, even if changed since', () {
      final lines = [
        _line(5, -500, 'SHOP'),
        _line(5, -500, 'SHOP'),
        _line(6, -900, 'ATM'),
      ];
      final ids = [
        for (final item in StatementImport.plan(
          _state([]),
          _bank,
          _statement(lines),
        ))
          item.id,
      ];
      expect(ids.toSet(), hasLength(3));
      expect(
        recorded([
          _entry(ids[1], 25, -80),
          _entry('side', 6, -900, transfer: ids[2]),
        ], lines),
        [null, ids[1], 'side'],
      );
    });
  });

  group('suggestions', () {
    StatementChoice suggest(
      StatementLine line, {
      List<Entry> entries = const [],
      Map<String, StatementChoice> remembered = const {},
    }) => StatementImport.plan(
      _state(entries),
      _bank,
      _statement([line]),
      remembered: remembered,
    ).single.choice;

    test('the category of an earlier note that is in the text', () {
      final earlier = [
        _entry('1', 1, -10, category: 'fees', note: 'bolt'),
        _entry('2', 1, -10, category: 'food', note: 'Kisbolt'),
        _entry('3', 1, 10, category: 'pay', note: 'Kisbolt Szeged'),
      ];
      expect(
        suggest(_line(5, -500, 'VÁSÁRLÁS, KISBOLT SZEGED'), entries: earlier),
        const StatementChoice(note: 'Kisbolt', categoryId: 'food'),
      );
      // Only whole words.
      expect(
        suggest(_line(5, -500, 'VÁSÁRLÁS, KISBOLTOK'), entries: earlier),
        const StatementChoice(note: 'KISBOLTOK'),
      );
    });

    test('never a transfer, not even one kept earlier', () {
      expect(
        suggest(
          _line(5, -500, 'ÁTUTALÁS, K.0012, 11773016-07654321-00000000, X Y'),
        ).transferAccountId,
        isNull,
      );
      expect(
        suggest(_line(5, -500, 'KÉSZPÉNZFELVÉT ATM-OTP, Szeged')),
        const StatementChoice(note: 'KÉSZPÉNZFELVÉT ATM-OTP, Szeged'),
      );
      expect(
        StatementChoice.decode('{"a": {"note": "", "transfer": "cash"}}'),
        isEmpty,
      );
    });

    test('what was chosen for the like the last time, if still there', () {
      final kind = StatementImport.plan(
        _state([]),
        _bank,
        _statement([_line(5, -500, 'VÁSÁRLÁS, KISBOLT 0123')]),
      ).single.kind;
      final line = _line(9, -70, 'VÁSÁRLÁS, KISBOLT 0456');
      expect(
        suggest(
          line,
          remembered: StatementChoice.decode(
            StatementChoice.encode({
              kind: const StatementChoice(categoryId: 'food'),
            }),
          ),
        ),
        const StatementChoice(note: 'KISBOLT 0456', categoryId: 'food'),
      );
      expect(
        suggest(
          line,
          remembered: {kind: const StatementChoice(categoryId: 'deleted')},
        ),
        const StatementChoice(note: 'KISBOLT 0456'),
      );
    });

    test('broken saved choices are none', () {
      expect(StatementChoice.decode('{"a": 1'), isEmpty);
      expect(StatementChoice.decode('{"a": 1}'), isEmpty);
    });
  });

  test('saved at once, and only once; not to another user', () async {
    final testDb = await TestDatabase.create();
    addTearDown(testDb.dispose);
    final db = testDb.datasource;
    final anna = await db.insertProfile(const Profile(name: 'Anna'));
    final bela = await db.insertProfile(const Profile(name: 'Béla'));
    Future<Account> account(String name) async {
      final id = await db.insert(
        Account.table,
        Account(userId: anna, name: name),
      );
      return Account(id: id, userId: anna, name: name);
    }

    final bank = await account('Bank');
    final cash = await account('Cash');
    final state = FinanceState(
      loaded: true,
      profile: Profile(id: anna),
      accounts: [bank, cash],
    );
    final made = StatementImport.toSave(
      state,
      bank,
      StatementImport.plan(
        state,
        bank,
        _statement([
          _line(5, -500, 'SHOP'),
          _line(5, -500, 'SHOP'),
          _line(6, -900, 'KÉSZPÉNZFELVÉT ATM'),
        ]),
      ).map(
        // The third made a transfer by the user.
        (item) => item.line.amount == -900
            ? item.withChoice(StatementChoice(transferAccountId: cash.id))
            : item,
      ),
    );
    await expectLater(
      db.saveStatement(bela, made.entries, made.transfers),
      throwsStateError,
    );
    Future<List<Entry>> saved() => db.getAll(Entry.table, Entry.fromMap);
    expect(await saved(), isEmpty);

    expect(await db.saveStatement(anna, made.entries, made.transfers), 3);
    int sum(List<Entry> entries, Account account) => entries
        .where((e) => e.accountId == account.id)
        .fold(0, (sum, e) => sum + e.signedAmount);
    expect(await saved(), hasLength(4));
    expect(sum(await saved(), bank), -1900);
    expect(sum(await saved(), cash), 900);

    // Again, one of them changed since: it stays so.
    final first = made.entries.first;
    await db.saveEntry(
      Entry(
        id: first.id,
        accountId: first.accountId,
        type: first.type,
        amount: first.amount,
        date: first.date,
        note: 'Changed',
      ),
      anna,
    );
    expect(await db.saveStatement(anna, made.entries, made.transfers), 0);
    expect(await saved(), hasLength(4));
    expect((await saved()).where((e) => e.note == 'Changed'), hasLength(1));
  });

  group('the page', () {
    late _FakeFinance finance;
    late SharedPreferences prefs;
    late GoRouter router;

    Future<void> pumpApp(
      WidgetTester tester,
      BankStatement statement, {
      List<Entry> entries = const [],
      String locale = 'en',
    }) async {
      tester.view.physicalSize = const Size(1080, 3600);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({shareLocaleKey: locale});
      prefs = await SharedPreferences.getInstance();
      finance = _FakeFinance(_state(entries));
      router = GoRouter(
        navigatorKey: navigationKey,
        initialLocation: '/accounts/bank',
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
            locale: Locale(locale),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final button = find.byType(StatementImportButton);
      expect(button, findsOneWidget);
      openStatement(
        tester.element(button),
        tester.element(button) as WidgetRef,
        _bank,
        statement,
      );
      await tester.pumpAndSettle();
    }

    testWidgets('imports the chosen ones, with what was set', (tester) async {
      await pumpApp(
        tester,
        _statement([
          _line(4, -500, 'VÁSÁRLÁS, KISBOLT 01'),
          _line(5, -600, 'VÁSÁRLÁS, KISBOLT 02'),
          _line(6, -900, 'KÉSZPÉNZFELVÉT ATM'),
          _line(7, -70, 'HAVIDÍJ*'),
        ]),
        entries: [
          _entry('fee', 7, -70, category: 'fees', note: 'Bank fee'),
          _entry('opening', 1, 1000, opening: true),
        ],
      );
      // The fee is recorded: left out, and then it all matches.
      expect(find.textContaining('Seems recorded already'), findsOneWidget);
      expect(find.text('The two are the same.'), findsOneWidget);
      expect(find.text('3 chosen items have no category'), findsOneWidget);
      expect(find.text('Import 3 items'), findsOneWidget);

      // The category of one shop's item: the other gets it too.
      await tester.tap(find.text('KISBOLT 01'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('No category').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Food').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Food'), findsNWidgets(2));
      expect(find.text('KISBOLT 02'), findsOneWidget);

      // The cash made a transfer, only because it was asked for.
      await tester.tap(find.text('KÉSZPÉNZFELVÉT ATM'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Not a transfer').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cash').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      // Leaving one out: it doesn't match.
      final second = find.descendant(
        of: find.ancestor(
          of: find.text('KISBOLT 02'),
          matching: find.byType(ListTile),
        ),
        matching: find.byType(Checkbox),
      );
      await tester.tap(second);
      await tester.pumpAndSettle();
      expect(find.textContaining('Difference:'), findsOneWidget);
      await tester.tap(second);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Import 3 items'));
      await tester.pumpAndSettle();
      expect(find.byType(StatementImportPage), findsNothing);
      expect(find.text('3 items imported'), findsOneWidget);
      expect(
        [for (final e in finance.entries!) (e.note, e.categoryId, e.amount)],
        [('KISBOLT 01', 'food', 500), ('KISBOLT 02', 'food', 600)],
      );
      final transfer = finance.transfers!.values.single;
      expect(transfer.from.accountId, 'bank');
      expect(transfer.to.accountId, 'cash');
      expect(transfer.to.amount, 900);
      final remembered = StatementChoice.decode(
        prefs.getString('${shareStatementKey}u'),
      );
      expect(remembered, hasLength(1));
      expect(
        remembered['expense:kisbolt'],
        const StatementChoice(categoryId: 'food'),
      );
    });

    testWidgets("another account's is refused", (tester) async {
      await pumpApp(
        tester,
        _statement([_line(4, -5, 'X')], number: '11773016-07654321'),
      );
      expect(
        find.text('The statement is of another account: Savings.'),
        findsOneWidget,
      );
      expect(find.byType(StatementImportPage), findsNothing);
    });

    testWidgets('asks before dropping what was set', (tester) async {
      await pumpApp(tester, _statement([_line(4, -5, 'SHOP')]), locale: 'hu');
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.textContaining('Kilépsz importálás nélkül?'), findsOneWidget);
      await tester.tap(find.text('Kilépés'));
      await tester.pumpAndSettle();
      expect(find.byType(StatementImportPage), findsNothing);
      expect(finance.entries, isNull);
    });
  });
}
