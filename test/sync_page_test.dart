import 'package:fineva/config/config.dart';
import 'package:fineva/data/data_export.dart';
import 'package:fineva/l10n/l10n.dart';
import 'package:fineva/providers/providers.dart';
import 'package:fineva/utils/utils.dart';
import 'package:fineva/widgets/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeFinance extends FinanceNotifier {
  _FakeFinance(this.initial);

  final FinanceState initial;

  @override
  FinanceState build() => initial;

  final saved = <Entry>[];

  void set(FinanceState value) => state = value;

  @override
  Future<bool> saveEntry(Entry entry) async {
    saved.add(entry);
    return false;
  }

  @override
  Future<void> load() async {}
}

/// Records what the page asks for.
class _FakeSync extends SyncNotifier {
  _FakeSync(this.initial, this.found);

  final SyncState initial;
  final SyncStart found;
  final calls = <String>[];

  @override
  SyncState build() => initial;

  @override
  Future<SyncStart> prepare(String email, String password) async {
    if (password != 'right') throw const SignInException(SignInError.refused);
    calls.add('prepare $email');
    return found;
  }

  @override
  Future<void> cancelStart() async => calls.add('cancel');

  @override
  Future<void> start({
    required bool useServer,
    Duration patience = Duration.zero,
  }) async {
    calls.add('start useServer: $useServer');
    state = const SyncState(
      mode: SyncMode.on,
      activity: SyncActivity.done,
      email: 'a@example.com',
    );
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    state = state.copyWith(mode: SyncMode.paused);
  }

  @override
  Future<void> resume() async {
    calls.add('resume');
    state = state.copyWith(mode: SyncMode.on);
  }

  @override
  Future<void> decide(SyncConflict conflict, {required bool apply}) async {
    if (failure case final failure?) throw failure;
    calls.add('decide ${conflict.id} $apply');
  }

  Object? failure;

  void set(SyncState value) => state = value;

  @override
  Future<void> leave() async {
    calls.add('leave');
    state = const SyncState();
  }
}

void main() {
  late _FakeSync sync;

  Future<void> pump(
    WidgetTester tester, {
    SyncState state = const SyncState(),
    SyncStart found = const SyncStart(server: {}, device: {'1': 'Anna'}),
    Routes route = Routes.settings,
    FinanceState finance = const FinanceState(
      profiles: [Profile(id: '1', name: 'Anna')],
      profile: Profile(id: '1', name: 'Anna'),
      loaded: true,
    ),
    double width = 360,
    String language = 'en',
    List<SyncConflict> conflicts = const [],
    ConflictNames names = const ConflictNames(),
  }) async {
    tester.view.physicalSize = Size(width, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final router = GoRouter(
      navigatorKey: navigationKey,
      initialLocation: route.path,
      routes: appRoutes,
    );
    addTearDown(router.dispose);
    sync = _FakeSync(state, found);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          financeProvider.overrideWith(() => _FakeFinance(finance)),
          syncProvider.overrideWith(() => sync),
          autoBackupsProvider.overrideWith((ref) => const []),
          syncConflictsProvider.overrideWith((ref) => conflicts),
          conflictNamesProvider.overrideWith((ref) => names),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> signIn(WidgetTester tester, [String password = 'right']) async {
    await tester.enterText(find.byType(TextFormField).first, 'a@example.com');
    await tester.enterText(find.byType(TextFormField).last, password);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
  }

  testWidgets('off by default; switched on after signing in', (tester) async {
    await pump(tester);
    expect(find.text('Leave the server'), findsNothing);
    await tap(tester, 'Online sync (test)');
    await signIn(tester, 'wrong');
    expect(find.text('Wrong e-mail or password'), findsOneWidget);
    expect(sync.calls, isEmpty);
    await signIn(tester);
    expect(sync.calls, ['prepare a@example.com', 'start useServer: false']);
    expect(find.textContaining('Synced'), findsOneWidget);
    expect(find.text('Leave the server'), findsOneWidget);
  });

  testWidgets('the typed password can be shown, and hidden again', (
    tester,
  ) async {
    await pump(tester);
    await tap(tester, 'Online sync (test)');
    await tester.enterText(find.byType(TextFormField).last, 'right');
    bool hidden() =>
        tester.widget<EditableText>(find.byType(EditableText).last).obscureText;
    expect(hidden(), isTrue);
    await tester.tap(find.byTooltip('Show the password'));
    await tester.pumpAndSettle();
    expect(hidden(), isFalse);
    expect(find.text('right'), findsOneWidget);
    await tester.tap(find.byTooltip('Hide the password'));
    await tester.pumpAndSettle();
    expect(hidden(), isTrue);
  });

  testWidgets('data on both sides: the user chooses, or it stays off', (
    tester,
  ) async {
    const both = SyncStart(server: {'2': 'Bea'}, device: {'1': 'Anna'});
    await pump(tester, found: both);
    await tap(tester, 'Online sync (test)');
    await signIn(tester);
    expect(find.textContaining('Bea'), findsOneWidget);
    await tap(tester, 'Cancel');
    expect(sync.calls.last, 'cancel');
    expect(sync.state.mode, SyncMode.off);

    await tap(tester, 'Online sync (test)');
    await signIn(tester);
    await tap(tester, "Use the server's data");
    expect(sync.calls.last, 'start useServer: true');
  });

  testWidgets('the same user on both sides: only the server\'s data', (
    tester,
  ) async {
    const same = SyncStart(server: {'1': 'Anna'}, device: {'1': 'Anna'});
    await pump(tester, found: same);
    await tap(tester, 'Online sync (test)');
    await signIn(tester);
    expect(find.text('Keep both'), findsNothing);
    expect(find.text("Use the server's data"), findsOneWidget);
  });

  testWidgets('the switch pauses and goes on; leaving asks first', (
    tester,
  ) async {
    await pump(
      tester,
      state: const SyncState(
        mode: SyncMode.on,
        activity: SyncActivity.offline,
        email: 'a@example.com',
        pending: 3,
      ),
    );
    expect(find.textContaining('3 changes not uploaded'), findsOneWidget);
    await tap(tester, 'Online sync (test)');
    await tap(tester, 'Online sync (test)');
    expect(sync.calls, ['pause', 'resume']);
    await tap(tester, 'Leave the server');
    expect(find.textContaining("3 changes aren't"), findsOneWidget);
    await tap(tester, 'Cancel');
    expect(sync.calls, ['pause', 'resume']);
    await tap(tester, 'Leave the server');
    await tester.tap(find.widgetWithText(TextButton, 'Leave the server'));
    await tester.pumpAndSettle();
    expect(sync.calls.last, 'leave');
  });

  for (final language in ['en', 'hu']) {
    testWidgets('the state is on the dashboard only while it is on, also on '
        'a narrow phone ($language)', (tester) async {
      await pump(tester, route: Routes.dashboard, language: language);
      expect(
        find.descendant(
          of: find.byType(SyncStatusIcon),
          matching: find.byType(Icon),
        ),
        findsNothing,
      );
      await tester.pumpWidget(const SizedBox());
      await pump(
        tester,
        route: Routes.dashboard,
        language: language,
        state: const SyncState(mode: SyncMode.on, pending: 12),
      );
      expect(find.text('12'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  const bank = Account(id: 'bank', userId: '1', name: 'Bank');
  Map<String, Object?> row(int amount, String note) => {
    'id': 'e1',
    'created_at': 1,
    ...Entry(
      accountId: 'bank',
      type: EntryType.expense,
      amount: amount,
      date: DateTime(2026, 3, 5),
      note: note,
    ).toMap(),
  };
  final conflict = SyncConflict(
    id: 'c1',
    madeAt: DateTime(2026, 3, 6, 10, 30),
    refused: false,
    rows: [
      ConflictRow(
        table: 'entries',
        id: 'e1',
        changed: row(300, 'Food'),
        current: row(200, 'Food'),
      ),
    ],
  );
  const done = SyncState(
    mode: SyncMode.on,
    activity: SyncActivity.done,
    conflicts: 1,
  );

  for (final language in ['en', 'hu']) {
    testWidgets('a conflict from the dashboard: only what differs, and the '
        'choice, on a narrow phone ($language)', (tester) async {
      await pump(
        tester,
        route: Routes.dashboard,
        language: language,
        state: done,
        conflicts: [conflict],
        names: const ConflictNames(accounts: {'bank': bank}),
      );
      await tester.tap(find.byIcon(Icons.sync_problem));
      await tester.pumpAndSettle();
      expect(find.textContaining('Bank'), findsOneWidget);
      expect(find.textContaining('300'), findsOneWidget);
      expect(find.textContaining('200'), findsOneWidget);
      expect(find.text('Food'), findsNothing);
      expect(tester.takeException(), isNull);
      await tap(
        tester,
        language == 'en' ? 'Use the change' : 'A módosítás legyen',
      );
      expect(sync.calls, ['decide c1 true']);
      // Gone until the server's answer comes.
      expect(find.textContaining('300'), findsNothing);
    });
  }

  testWidgets('a change that can not be applied stays; offline nothing can be '
      'decided', (tester) async {
    await pump(
      tester,
      route: Routes.syncConflicts,
      state: done,
      conflicts: [conflict],
      names: const ConflictNames(accounts: {'bank': bank}),
    );
    sync.failure = const ConflictNotApplied('x');
    await tap(tester, 'Use the change');
    expect(find.textContaining("This change can't be used"), findsOneWidget);
    expect(find.textContaining('300'), findsOneWidget);
    sync
      ..failure = null
      ..set(done.copyWith(activity: SyncActivity.offline));
    await tester.pumpAndSettle();
    expect(find.text('Deciding needs a working sync.'), findsOneWidget);
    await tester.tap(find.text('Keep the current'));
    await tester.pumpAndSettle();
    expect(sync.calls, isEmpty);
  });

  testWidgets('every table has its texts, also deleted ones', (tester) async {
    final rows = <String, Map<String, Object?>>{
      Profile.table: const Profile(name: 'Anna').toMap(),
      Account.table: bank.toMap(),
      EntryCategory.table: const EntryCategory(
        name: 'Food',
        type: EntryType.expense,
        color: 1,
      ).toMap(),
      Invoice.table: Invoice(
        userId: '1',
        direction: InvoiceDirection.incoming,
        number: 'A-1',
        issueDate: DateTime(2026),
        fulfillmentDate: DateTime(2026),
        dueDate: DateTime(2026),
        netAmount: 1,
        vatCode: VatCode.vat27,
        paidAccountId: 'bank',
        paidExchangeRate: 1000000,
        categoryId: 'gone',
      ).toMap(),
      InvoicePayment.table: InvoicePayment(
        invoiceId: 'i',
        date: DateTime(2026),
        amount: 5,
      ).toMap(),
      Asset.table: Asset(
        userId: '1',
        name: 'PC',
        purchaseDate: DateTime(2026),
        invoiceNumber: '1',
        supplier: 'S',
        amount: 10,
        rate: 3300,
      ).toMap(),
      TaxMonth.table: const TaxMonth(year: 2026, month: 5).toMap(),
      AppSchema.manualRates: {
        'date': '2026-01-02', 'currency': 'EUR', 'base': 'HUF', 'rate': 390, //
      },
      Entry.table: row(1, 'x'),
    };
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final MapEntry(key: table, value: values) in rows.entries) {
      for (final gone in [true, false]) {
        final texts = ConflictTexts(
          context.l10n,
          const ConflictNames(accounts: {'bank': bank}),
          SyncConflict(
            id: 'c',
            madeAt: DateTime(2026),
            refused: true,
            rows: [
              ConflictRow(
                table: table,
                id: 'x',
                changed: gone ? null : values,
                current: gone ? values : null,
              ),
            ],
          ),
        );
        expect(texts.rows.single.title, isNotEmpty, reason: table);
        expect(texts.rows.single.fields.length, greaterThan(1), reason: table);
      }
    }
  });

  testWidgets('an entry changed on another device while it is edited: asked '
      'before saving over it', (tester) async {
    Entry entry(int amount) => Entry(
      id: 'e1',
      accountId: 'bank',
      type: EntryType.expense,
      amount: amount,
      date: DateTime(2026, 3, 5),
    );
    FinanceState state(List<Entry> entries) => FinanceState(
      profiles: const [Profile(id: '1', name: 'Anna')],
      profile: const Profile(id: '1', name: 'Anna'),
      accounts: const [bank],
      entries: entries,
      loaded: true,
    );
    await pump(tester, route: Routes.dashboard, finance: state([entry(100)]));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    );
    final finance = container.read(financeProvider.notifier) as _FakeFinance;
    navigationKey.currentContext!.pushNamed(
      Routes.entry.name,
      queryParameters: {editEntryParameter: '1'},
      extra: entry(100),
    );
    await tester.pumpAndSettle();
    finance.set(state([entry(200)]));
    await tester.pumpAndSettle();
    await tap(tester, 'Save');
    expect(find.textContaining('Another device changed this'), findsOneWidget);
    await tap(tester, 'Cancel');
    expect(finance.saved, isEmpty);
    await tap(tester, 'Save');
    await tap(tester, 'Save');
    expect(finance.saved.single.amount, 100);
  });

  testWidgets('a new device: straight to the data on the server', (
    tester,
  ) async {
    await pump(
      tester,
      route: Routes.onboarding,
      finance: const FinanceState(loaded: true),
      found: const SyncStart(server: {'2': 'Bea'}, device: {}),
    );
    await tap(tester, 'I already use Fineva on another device');
    await signIn(tester);
    expect(sync.calls.last, 'start useServer: true');
  });
}
