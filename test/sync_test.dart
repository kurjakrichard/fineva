import 'dart:async';
import 'dart:typed_data';

import 'package:fineva/data/data_export.dart';
import 'package:fineva/providers/providers.dart';
import 'package:fineva/utils/utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:powersync/powersync.dart' show SyncOptions;
import 'package:shared_preferences/shared_preferences.dart';

import 'sync_server_fake.dart';
import 'test_database.dart';

/// A device: the app's providers on a database of its own.
class _Device {
  _Device(this.server, this.db, this.prefs)
    : client = FakeSyncClient(server),
      datasource = db.datasource {
    container = _container();
  }

  final FakeSyncServer server;
  final TestDatabase db;
  final SharedPreferences prefs;
  FakeSyncClient client;
  FinanceDatasource datasource;
  late ProviderContainer container;

  ProviderContainer _container() => ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      financeDatasourceProvider.overrideWithValue(datasource),
      syncServerProvider.overrideWithValue(client),
      syncOptionsProvider.overrideWithValue(
        const SyncOptions(retryDelay: Duration(milliseconds: 100)),
      ),
    ],
  );

  /// Closes the app and starts it again, signed in as it was.
  Future<void> restart() async {
    container.dispose();
    await datasource.close();
    client = FakeSyncClient(server, account: client.account);
    datasource = db.open();
    container = _container();
    sync;
  }

  SyncNotifier get sync => container.read(syncProvider.notifier);
  SyncState get state => container.read(syncProvider);
  FinanceNotifier get finance => container.read(financeProvider.notifier);
  FinanceState get data => container.read(financeProvider);

  Future<SyncStart> prepare() =>
      sync.prepare(FakeSyncServer.account.email, FakeSyncServer.password);

  Future<void> switchOn({bool useServer = false}) async {
    await prepare();
    await sync.start(useServer: useServer);
  }

  Future<void> synced() => until(
    () => state.activity == SyncActivity.done && state.pending == 0,
    () => '$state',
  );

  Future<void> dispose() async {
    container.dispose();
    await datasource.close();
    await db.dispose();
  }
}

Future<void> until(
  FutureOr<bool> Function() done, [
  String Function()? what,
]) async {
  final end = DateTime.now().add(const Duration(seconds: 10));
  while (!await done()) {
    if (DateTime.now().isAfter(end)) fail('Timed out ${what?.call() ?? ''}');
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

void main() {
  late FakeSyncServer server;
  final devices = <_Device>[];

  Future<_Device> device() async {
    // Each its own settings.
    SharedPreferences.resetStatic();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final device = _Device(server, await TestDatabase.create(), prefs);
    devices.add(device);
    return device;
  }

  Future<void> addUser(_Device d, String name) async {
    expect(await d.finance.saveProfile(Profile(name: name)), isTrue);
    expect(await d.finance.saveAccount(const Account(name: 'Bank')), isTrue);
  }

  Entry entry(_Device d, int amount, {Entry? of}) => Entry(
    id: of?.id,
    accountId: d.data.accounts.first.id!,
    type: EntryType.income,
    amount: amount,
    date: DateTime(2026, 3, 5),
  );

  setUp(() async {
    server = FakeSyncServer();
    await server.start();
  });
  tearDown(() async {
    for (final d in devices) {
      await d.dispose();
    }
    devices.clear();
    await server.stop();
  });

  /// Two devices with the same user and an entry of 100.
  Future<(_Device, _Device)> pair() async {
    final a = await device();
    await addUser(a, 'Anna');
    await a.finance.saveEntry(entry(a, 100));
    await a.switchOn();
    await a.synced();
    final b = await device();
    await b.switchOn(useServer: true);
    await b.synced();
    return (a, b);
  }

  test('never switched on: the server is not touched', () async {
    final a = await device();
    expect(a.state.mode, SyncMode.off);
    await addUser(a, 'Anna');
    await a.finance.saveEntry(entry(a, 100));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(a.client.opened, 0);
    expect(server.requests, 0);
    expect(await SyncQueue(await a.datasource.database).isOn, isFalse);
  });

  test('switched on: the data goes up, with a backup first; an empty '
      'device gets it, and the changes after it on both sides', () async {
    final (a, b) = await pair();
    expect(server.tables['entries'], hasLength(1));
    expect(b.data.profile!.name, 'Anna');
    expect(b.data.entries.single.amount, 100);
    final backups = await (await a.datasource.autoBackups).list();
    expect(
      {for (final x in backups) x.kind},
      {AutoBackupKind.start, AutoBackupKind.daily},
    );

    await b.finance.saveEntry(entry(b, 50));
    await until(() => a.data.entries.length == 2);
    expect(a.data.balances.values.single, 150);
    await a.finance.deleteEntry(
      a.data.entries.firstWhere((e) => e.amount == 100),
    );
    await until(() => b.data.entries.length == 1);
    expect(b.data.balances.values.single, 50);
  });

  test('the sorszám is counted after a download', () async {
    final (a, b) = await pair();
    await a.finance.saveProfile(
      a.data.profile!.copyWith(userType: UserType.soleProprietor),
    );
    Invoice sale(String number, int day) => Invoice(
      userId: a.data.profile!.id,
      direction: InvoiceDirection.outgoing,
      number: number,
      issueDate: DateTime(2026, 3, day),
      fulfillmentDate: DateTime(2026, 3, day),
      netAmount: 1000,
      vatCode: VatCode.aam,
      payments: [InvoicePayment(date: DateTime(2026, 3, day), amount: 1000)],
      paidAccountId: a.data.accounts.first.id,
    );
    expect(await a.finance.saveInvoice(sale('2', 9)), isTrue);
    expect(await a.finance.saveInvoice(sale('1', 2)), isTrue);
    Map<String, int?> numbers(_Device d) => {
      for (final i in d.data.invoices) i.number: i.payments.single.recordNumber,
    };
    await until(
      () => '${numbers(b)}' == '${numbers(a)}' && numbers(b).length == 2,
      () => '${numbers(b)}',
    );
    expect(numbers(b), {'1': 1, '2': 2});
  });

  test('paused: the changes are collected, and go up when it goes on; also '
      'after a restart', () async {
    final (a, b) = await pair();
    await a.sync.pause();
    await a.finance.saveEntry(entry(a, 7));
    await until(() => a.state.pending > 0);
    expect(a.state.mode, SyncMode.paused);
    await a.restart();
    expect(a.state.mode, SyncMode.paused);
    await until(() => a.state.pending > 0);
    expect(a.client.opened, 0);
    await b.finance.saveEntry(entry(b, 9));
    await b.synced();
    expect(server.tables['entries'], hasLength(2));

    await a.sync.resume();
    await a.synced();
    await until(() => a.data.entries.length == 3 && b.data.entries.length == 3);
  });

  test('left on, it goes on after a restart', () async {
    final (a, b) = await pair();
    await a.restart();
    await a.synced();
    await b.finance.saveEntry(entry(b, 9));
    await until(() => a.data.entries.length == 2);
  });

  test('offline: shown, and what changed goes up later; an upload whose '
      'answer is lost is done once', () async {
    final (a, _) = await pair();
    server.online = false;
    await a.finance.saveEntry(entry(a, 7));
    await until(() => a.state.pending > 0 && a.state.error != null);
    server
      ..loseAnswer = true
      ..online = true;
    final before = server.uploads.length;
    await a.synced();
    expect(server.uploads.length, before + 1);
    expect(server.tables['entries'], hasLength(2));
    expect(a.data.balances.values.single, 107);
  });

  test("a conflict: the server's row comes back here, the change is kept "
      'for the user', () async {
    final (a, b) = await pair();
    await b.sync.pause();
    final saved = b.data.entries.single;
    await b.finance.saveEntry(entry(b, 300, of: saved));
    await a.finance.saveEntry(entry(a, 200, of: a.data.entries.single));
    await a.synced();
    await b.sync.resume();
    await until(
      () => b.state.conflicts == 1 && b.data.entries.single.amount == 200,
      () => '${b.state} ${b.data.entries.single.amount}',
    );
    await b.synced();
    await until(() => a.state.conflicts == 1);
    expect(a.data.entries.single.amount, 200);
  });

  test('a conflict of a deletion: the row comes back', () async {
    final (a, b) = await pair();
    await b.sync.pause();
    await b.finance.deleteEntry(b.data.entries.single);
    expect(b.data.entries, isEmpty);
    await a.finance.saveEntry(entry(a, 200, of: a.data.entries.single));
    await a.synced();
    await b.sync.resume();
    await until(() => b.data.entries.length == 1);
    expect(b.data.entries.single.amount, 200);
  });

  test('a refused new row goes from here too, the later ones go up', () async {
    final (a, _) = await pair();
    await a.sync.pause();
    await a.finance.saveEntry(entry(a, 7));
    await a.finance.saveEntry(entry(a, 8));
    server.refuse = true;
    await a.sync.resume();
    await a.synced();
    await until(() => a.data.entries.length == 2);
    expect({for (final e in a.data.entries) e.amount}, {100, 8});
    expect(a.state.conflicts, 1);
  });

  group('deciding a conflict', () {
    late _Device a;
    late _Device b;

    /// [onA] goes up first, then [onB], made without knowing of it.
    Future<SyncConflict> clash(
      Future<void> Function() onA,
      Future<void> Function() onB,
    ) async {
      await b.sync.pause();
      await onB();
      await onA();
      await a.synced();
      await b.sync.resume();
      await until(() => b.state.conflicts == 1, () => '${b.state}');
      await b.synced();
      return (await b.datasource.getConflicts()).single;
    }

    Future<void> decided(int Function(_Device d) value, int expected) async {
      await until(
        () =>
            value(a) == expected &&
            value(b) == expected &&
            a.state.conflicts == 0 &&
            b.state.conflicts == 0,
        () => '${value(a)} ${value(b)} ${a.state} ${b.state}',
      );
      await a.synced();
      await b.synced();
    }

    setUp(() async => (a, b) = await pair());

    for (final apply in [true, false]) {
      test('an entry changed on both: ${apply ? 'the change' : 'the current'} '
          'is on both devices', () async {
        final conflict = await clash(
          () => a.finance.saveEntry(entry(a, 200, of: a.data.entries.single)),
          () => b.finance.saveEntry(entry(b, 300, of: b.data.entries.single)),
        );
        final row = conflict.rows.single;
        expect(row.differing, ['amount']);
        expect((row.changed!['amount'], row.current!['amount']), (300, 200));
        await b.sync.decide(conflict, apply: apply);
        await decided((d) => d.data.entries.single.amount, apply ? 300 : 200);
      });
    }

    test('it can be decided on the other device too', () async {
      await clash(
        () => a.finance.saveEntry(entry(a, 200, of: a.data.entries.single)),
        () => b.finance.saveEntry(entry(b, 300, of: b.data.entries.single)),
      );
      await until(() => a.state.conflicts == 1);
      final conflict = (await a.datasource.getConflicts()).single;
      await a.sync.decide(conflict, apply: true);
      await decided((d) => d.data.entries.single.amount, 300);
    });

    test('the change is a whole row, not mixed with the current one', () async {
      Entry noted(_Device d, int amount, String note) => Entry(
        id: d.data.entries.single.id,
        accountId: d.data.accounts.single.id!,
        type: EntryType.income,
        amount: amount,
        date: DateTime(2026, 3, 5),
        note: note,
      );
      final conflict = await clash(
        () => a.finance.saveEntry(noted(a, 200, '')),
        () => b.finance.saveEntry(noted(b, 100, 'mine')),
      );
      await b.sync.decide(conflict, apply: true);
      await decided((d) => d.data.entries.single.amount, 100);
      expect(a.data.entries.single.note, 'mine');
    });

    test('deleted here, changed there: deleted if chosen', () async {
      final conflict = await clash(
        () => a.finance.saveEntry(entry(a, 200, of: a.data.entries.single)),
        () => b.finance.deleteEntry(b.data.entries.single),
      );
      expect(conflict.rows.single.changed, isNull);
      await b.sync.decide(conflict, apply: true);
      await decided((d) => d.data.entries.length, 0);
    });

    test('changed here, deleted there: comes back if chosen', () async {
      final conflict = await clash(
        () => a.finance.deleteEntry(a.data.entries.single),
        () => b.finance.saveEntry(entry(b, 300, of: b.data.entries.single)),
      );
      expect(conflict.rows.single.current, isNull);
      await b.sync.decide(conflict, apply: true);
      await decided((d) => d.data.entries.length, 1);
      expect(a.data.entries.single.amount, 300);
    });

    test('an entry of a deleted account: it can not be applied, nothing '
        'changes, and it can be dropped', () async {
      final conflict = await clash(() async {
        await a.finance.deleteEntry(a.data.entries.single);
        expect(await a.finance.deleteAccount(a.data.accounts.single), isTrue);
      }, () => b.finance.saveEntry(entry(b, 300, of: b.data.entries.single)));
      await expectLater(
        b.sync.decide(conflict, apply: true),
        throwsA(isA<ConflictNotApplied>()),
      );
      for (final table in [Entry.table, Account.table]) {
        final rows = await (await b.datasource.database).getAll(
          'SELECT id FROM $table',
        );
        expect(rows, isEmpty, reason: table);
      }
      await until(() => b.data.entries.isEmpty);
      expect(b.state.conflicts, 1);
      await b.sync.decide(conflict, apply: false);
      await decided((d) => d.data.entries.length, 0);
    });

    test('the server is not reached: it stays on the list, and is settled '
        'when the change got there', () async {
      final conflict = await clash(
        () => a.finance.saveEntry(entry(a, 200, of: a.data.entries.single)),
        () => b.finance.saveEntry(entry(b, 300, of: b.data.entries.single)),
      );
      server.online = false;
      await expectLater(
        b.sync.decide(conflict, apply: true),
        throwsA(isNot(isA<ConflictNotApplied>())),
      );
      server.online = true;
      await b.synced();
      final again = (await b.datasource.getConflicts()).single;
      expect(again.settled, isTrue);
      await b.sync.decide(again, apply: false);
      await decided((d) => d.data.entries.single.amount, 300);
    });

    test("an invoice: its entries are booked by the version chosen, and it's "
        'paid more than its amount by two devices at once', () async {
      Invoice sale(
        _Device d, {
        Invoice? of,
        int net = 1000,
        List<int> paid = const [],
      }) => Invoice(
        id: of?.id,
        userId: d.data.profile!.id,
        direction: InvoiceDirection.outgoing,
        number: 'A-1',
        issueDate: DateTime(2026, 3),
        fulfillmentDate: DateTime(2026, 3),
        netAmount: net,
        vatCode: VatCode.aam,
        payments: [
          ...?of?.payments,
          for (final amount in paid)
            InvoicePayment(date: DateTime(2026, 3, 9), amount: amount),
        ],
        paidAccountId: d.data.accounts.single.id,
      );
      Entry booked(_Device d) =>
          d.data.entries.firstWhere((e) => e.invoiceId != null);
      expect(await a.finance.saveInvoice(sale(a, paid: [400])), isTrue);
      await a.synced();
      await until(() => b.data.entries.length == 2);
      final conflict = await clash(
        () => a.finance.saveInvoice(
          sale(a, of: a.data.invoices.single, net: 2000),
        ),
        () => b.finance.saveInvoice(
          sale(b, of: b.data.invoices.single, net: 3000),
        ),
      );
      await b.sync.decide(conflict, apply: true);
      await decided((d) => d.data.invoices.single.netAmount, 3000);
      expect(booked(a).amount, 400);
      expect(a.container.read(syncProblemsProvider).count, 0);

      // Both pay the rest: no conflict, but too much.
      await b.sync.pause();
      for (final d in [a, b]) {
        expect(
          await d.finance.saveInvoice(
            sale(d, of: d.data.invoices.single, net: 3000, paid: [2600]),
          ),
          isTrue,
        );
      }
      await b.sync.resume();
      await until(() => a.data.invoices.single.payments.length == 3);
      await until(() => b.data.invoices.single.payments.length == 3);
      for (final d in [a, b]) {
        expect(d.state.conflicts, 0);
        expect(d.container.read(syncProblemsProvider).overpaid, hasLength(1));
        expect(d.container.read(syncDecisionsProvider), 1);
      }
    });

    test('a payment recorded from a dialog opened before another device '
        'recorded one keeps that one', () async {
      Invoice sale() => Invoice(
        userId: a.data.profile!.id,
        direction: InvoiceDirection.outgoing,
        number: 'A-1',
        issueDate: DateTime(2026, 3),
        fulfillmentDate: DateTime(2026, 3),
        netAmount: 1000,
        vatCode: VatCode.aam,
        paidAccountId: a.data.accounts.single.id,
      );
      await a.finance.saveInvoice(sale());
      await until(() => b.data.invoices.length == 1);
      final opened = b.data.invoices.single;
      InvoicePayment paid(int amount) =>
          InvoicePayment(date: DateTime(2026, 3, 9), amount: amount);
      await a.finance.savePayment(a.data.invoices.single, paid(100));
      await until(() => b.data.invoices.single.payments.length == 1);
      expect(await b.finance.savePayment(opened, paid(200)), isTrue);
      expect(b.data.invoices.single.payments, hasLength(2));
    });
  });

  test('both have data: kept as two users, or the server\'s only', () async {
    final (a, _) = await pair();
    final c = await device();
    await addUser(c, 'Cili');
    final start = await c.prepare();
    expect(start.needsChoice, isTrue);
    expect(start.canKeepBoth, isTrue);
    expect(start.server.values, ['Anna']);
    await c.sync.start(useServer: false);
    await until(() => c.data.profiles.length == 2);
    await until(() => a.data.profiles.length == 2);

    final d = await device();
    await addUser(d, 'Dora');
    await d.switchOn(useServer: true);
    await d.synced();
    expect({for (final p in d.data.profiles) p.name}, {'Anna', 'Cili'});
    expect(d.data.profile, isNotNull);
    expect(server.tables['profiles'], hasLength(2));
  });

  test('left for good: the data stays on both sides, nothing goes up any '
      'more; switched on again only the server\'s can be used', () async {
    final (a, _) = await pair();
    await a.sync.leave();
    expect(a.state, const SyncState());
    expect(a.client.account, isNull);
    await a.finance.saveEntry(entry(a, 7));
    expect(a.data.entries, hasLength(2));
    expect(server.tables['entries'], hasLength(1));
    await a.restart();
    expect(a.state.mode, SyncMode.off);
    expect((await a.prepare()).canKeepBoth, isFalse);
    await a.sync.start(useServer: true);
    await a.synced();
    expect(a.data.entries, hasLength(1));
  });

  test('a restored backup switches it off, and the server keeps its '
      'data; a wrong file changes nothing', () async {
    final (a, _) = await pair();
    final backup = (await (await a.datasource.autoBackups).list()).last;
    await a.finance.saveEntry(entry(a, 7));
    await a.synced();
    await expectLater(
      a.sync.restore(Uint8List.fromList([1, 2, 3])),
      throwsA(isA<BackupException>()),
    );
    await a.synced();
    expect(a.state.mode, SyncMode.on);

    await a.sync.restoreAuto(backup);
    expect(a.state.mode, SyncMode.off);
    expect(a.data.entries, hasLength(1));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(server.tables['entries'], hasLength(2));
  });

  test('the session ended: nothing goes up until signed in again, with '
      'the same account only', () async {
    final (a, _) = await pair();
    await a.client.signOut();
    await until(() => a.state.activity == SyncActivity.signedOut);
    await a.finance.saveEntry(entry(a, 7));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(server.tables['entries'], hasLength(1));

    Matcher fails(SignInError error) =>
        throwsA(isA<SignInException>().having((e) => e.error, 'error', error));
    await expectLater(
      a.sync.signInAgain(FakeSyncServer.other.email, FakeSyncServer.password),
      fails(SignInError.otherAccount),
    );
    await expectLater(
      a.sync.signInAgain(FakeSyncServer.account.email, 'wrong'),
      fails(SignInError.refused),
    );
    expect(server.tables['entries'], hasLength(1));
    await a.sync.signInAgain(
      FakeSyncServer.account.email,
      FakeSyncServer.password,
    );
    await a.synced();
    expect(server.tables['entries'], hasLength(2));
  });

  test('a big first upload goes in parts, parents first', () async {
    final a = await device();
    await addUser(a, 'Anna');
    for (var i = 0; i < 700; i++) {
      await a.datasource.saveEntry(entry(a, i + 1), a.data.profile!.id!);
    }
    await a.switchOn();
    await a.synced();
    expect(server.tables['entries'], hasLength(700));
    expect(server.uploads.length, greaterThan(1));
  });

  test('only so many automatic backups are kept', () async {
    final a = await device();
    final backups = await a.datasource.autoBackups;
    for (var i = 0; i < 9; i++) {
      await backups.save(AutoBackupKind.daily, Uint8List.fromList([i]));
    }
    await backups.save(AutoBackupKind.start, Uint8List.fromList([9]));
    final kept = await backups.list();
    expect(kept, hasLength(AutoBackupKind.daily.kept + 1));
    expect(kept.first.kind, AutoBackupKind.start);
  });
}
