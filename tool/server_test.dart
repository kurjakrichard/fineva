// Tests supabase/schema.sql on a real PostgreSQL, with two of the app's
// databases as the devices. Not part of the test suite: it needs podman and
// starts (then removes) a container of its own:
//
//   flutter test tool/server_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:fineva/data/data_export.dart';
import 'package:fineva/utils/utils.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/test_database.dart';

const _me = '00000000-0000-4000-8000-000000000001';
const _other = '00000000-0000-4000-8000-000000000002';

/// What Supabase has: the roles, the accounts and who is signed in.
const _supabase =
    '''
create role anon; create role authenticated;
create schema auth;
create table auth.users (id uuid primary key);
insert into auth.users values ('$_me'), ('$_other');
create function auth.uid() returns uuid language sql stable as
  \$\$ select nullif(current_setting('test.uid', true), '')::uuid \$\$;
grant usage on schema auth, public to anon, authenticated;
alter default privileges in schema public grant all on tables to anon, authenticated;
alter default privileges in schema public grant execute on functions to anon, authenticated;
''';

final _container = 'fineva_server_test_$pid';

Future<ProcessResult> _psql(String sql) async {
  final process = await Process.start('podman', [
    'exec', '-i', _container, 'psql', '-U', 'postgres', //
    '-h', '127.0.0.1', '-qAt', '-v', 'ON_ERROR_STOP=1',
  ]);
  process.stdin.write(sql);
  await process.stdin.close();
  final out = process.stdout.transform(utf8.decoder).join();
  final err = process.stderr.transform(utf8.decoder).join();
  return ProcessResult(
    process.pid,
    await process.exitCode,
    await out,
    await err,
  );
}

Future<String> _sql(String sql) async {
  final result = await _psql(sql);
  if (result.exitCode != 0) throw StateError('${result.stderr}');
  return (result.stdout as String).trim();
}

/// As the app calls it, signed in as [user].
String _as(String user, String sql) =>
    "set test.uid = '$user'; set role authenticated; $sql";

Future<Map<String, Object?>> _call(String sql, {String user = _me}) async =>
    jsonDecode(await _sql(_as(user, sql))) as Map<String, Object?>;

Future<Map<String, Object?>> _upload(
  Object changes, {
  String? id,
  String user = _me,
}) => _call(
  "select public.upload_changes('${id ?? RowIds.fresh()}', "
  '\$json\$${jsonEncode(changes)}\$json\$);',
  user: user,
);

/// The next transaction in [db]'s queue; null without one.
Future<List<Map<String, Object?>>?> _next(FinanceDatasource db) async {
  final next = await (await db.database).getNextCrudTransaction();
  if (next == null) return null;
  await next.complete();
  return [
    for (final e in next.crud)
      {
        'op': e.op.toJson(),
        'table': e.table,
        'id': e.id,
        'data': e.opData,
        'old': e.previousValues,
      },
  ];
}

/// Uploads [db]'s queue; the answers.
Future<List<Map<String, Object?>>> _uploadAll(FinanceDatasource db) async => [
  for (var c = await _next(db); c != null; c = await _next(db))
    await _upload(c),
];

void main() {
  final podman = Process.runSync('podman', ['--version']).exitCode == 0;
  late TestDatabase testA;
  late TestDatabase testB;
  late FinanceDatasource a;
  late FinanceDatasource b;
  late String user;
  late String bank;
  late Invoice sale;

  setUpAll(() async {
    if (!podman) fail('podman is needed');
    BuiltInCategories.current = BuiltInCategories.parse(
      File(BuiltInCategories.asset).readAsStringSync(),
    );
    final run = await Process.run('podman', [
      'run', '-d', '--rm', '--name', _container, '--network', 'none', //
      '-e', 'POSTGRES_HOST_AUTH_METHOD=trust',
      'docker.io/library/postgres:17-alpine',
    ]);
    if (run.exitCode != 0) fail('${run.stderr}');
    for (var i = 0; (await _psql('select 1')).exitCode != 0; i++) {
      if (i == 100) fail('PostgreSQL did not start');
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    await _sql(_supabase);
    await _sql(File('supabase/schema.sql').readAsStringSync());
    await _sql(File('supabase/powersync.sql').readAsStringSync());
  });
  tearDownAll(() => Process.run('podman', ['rm', '-f', '-t', '0', _container]));

  Future<Invoice> invoiceOf(FinanceDatasource db) async =>
      (await FinanceRepositoryImpl(db).getInvoices(user)).single;

  Future<void> save(FinanceDatasource db, Invoice invoice) async {
    final ready = invoice.withPaymentIds();
    await db.saveInvoice(
      ready,
      invoiceEntries(
        ready,
        account: Account(id: bank, name: 'Bank'),
        category: null,
        categories: const [],
        deductsVat: true,
      ),
    );
  }

  InvoicePayment paid(int amount) =>
      InvoicePayment(date: DateTime(2026, 3, 5), amount: amount);

  /// A row on the server; null without one.
  Future<Object?> value(String table, String id, String column) async {
    final text = await _sql(
      'select to_json($column) from public.$table '
      "where owner_id = '$_me' and id = '$id'",
    );
    return text.isEmpty ? null : jsonDecode(text);
  }

  Future<int> count(String table) async =>
      int.parse(await _sql('select count(*) from public.$table'));

  /// Device A with an invoice paid in part, uploaded; device B with the
  /// same rows.
  setUp(() async {
    await _sql(
      'delete from auth.users; delete from fineva_private.uploads; '
      "insert into auth.users values ('$_me'), ('$_other')",
    );
    testA = await TestDatabase.create();
    testB = await TestDatabase.create();
    a = testA.datasource;
    b = testB.datasource;
    user = await a.insertProfile(
      const Profile(
        name: 'EV',
        userType: UserType.soleProprietor,
        taxRegime: TaxRegime.itemized,
      ),
    );
    bank = await a.insert(Account.table, Account(userId: user, name: 'Bank'));
    await a.saveRates([
      ExchangeRate(
        source: RateSource.manual,
        date: DateTime(2026, 3, 5),
        currency: Currency.eur,
        base: Currency.huf,
        rate: 390.57,
      ),
    ]);
    await save(
      a,
      Invoice(
        userId: user,
        direction: InvoiceDirection.outgoing,
        number: "A'1 ő",
        issueDate: DateTime(2026, 3),
        fulfillmentDate: DateTime(2026, 3),
        netAmount: 1000,
        vatCode: VatCode.aam,
        payments: [paid(600)],
        paidAccountId: bank,
      ),
    );
    sale = await invoiceOf(a);
    await b.restore(await a.backup());
    await (await a.syncQueue).start(uploadExisting: true);
    await (await b.syncQueue).start(uploadExisting: false);
    expect(await _uploadAll(a), [
      {'status': 'applied'},
    ]);
  });
  tearDown(() async {
    await testA.dispose();
    await testB.dispose();
  });

  test('what a device has is on the server', () async {
    final db = await a.database;
    for (final MapEntry(key: table, value: columns)
        in AppSchema.synced.entries) {
      final local = await db.getAll(
        'SELECT id, ${columns.join(', ')} FROM $table ORDER BY id',
      );
      final server = jsonDecode(
        await _sql(
          "select coalesce(json_agg(to_jsonb(t) - 'owner_id' order by id), "
          "'[]') from public.$table t",
        ),
      ) as List;
      expect(server, [
        for (final row in local) {...row},
      ], reason: table);
    }
  });

  test('changed one after the other offline: every step applies', () async {
    await save(a, sale.copyWith(payments: [paid(100)]));
    final second = await invoiceOf(a);
    await save(a, second.copyWith(payments: [...second.payments, paid(200)]));
    await a.deleteInvoice(sale.id!, user);
    expect(await _uploadAll(a), List.filled(3, {'status': 'applied'}));
    expect(await count('invoices'), 0);
    expect(await count('entries'), 0);
  });

  test('both changed the same payment: a conflict, nothing of it applied, '
      'then the user takes theirs', () async {
    final payment = sale.payments.single;
    await save(a, sale.copyWith(payments: [payment.copyWith(amount: 700)]));
    await save(
      b,
      sale.copyWith(payments: [payment.copyWith(amount: 800), paid(50)]),
    );
    await _uploadAll(a);
    final answer = (await _uploadAll(b)).single;
    expect(answer['status'], 'conflict');
    final rows = (answer['rows']! as List).cast<Map<String, Object?>>();
    expect(
      rows.singleWhere((r) => r['id'] == payment.id)['row'],
      containsPair('amount', 700),
    );
    // The payment B added isn't there, its row is null.
    expect(rows.where((r) => r['row'] == null), hasLength(2));
    expect(await count('invoice_payments'), 1);
    expect(await count('sync_conflicts'), 1);

    final id = await _sql('select id from public.sync_conflicts');
    expect(await _call("select public.resolve_conflict('$id', true);"), {
      'status': 'applied',
    });
    expect(await value('invoice_payments', payment.id!, 'amount'), 800);
    expect(
      await value('entries', RowIds.paymentEntry(payment.id!), 'amount'),
      800,
    );
    expect(await count('invoice_payments'), 2);
    expect(await count('sync_conflicts'), 0);
    // Decided on the other device too: nothing happens.
    expect(await _call("select public.resolve_conflict('$id', false);"), {
      'status': 'dropped',
    });
  });

  test("the user keeps the server's", () async {
    final payment = sale.payments.single;
    await save(a, sale.copyWith(payments: [payment.copyWith(amount: 700)]));
    await save(b, sale.copyWith(payments: [payment.copyWith(amount: 800)]));
    await _uploadAll(a);
    await _uploadAll(b);
    final id = await _sql('select id from public.sync_conflicts');
    await _call("select public.resolve_conflict('$id', false);");
    expect(await value('invoice_payments', payment.id!, 'amount'), 700);
    expect(await count('sync_conflicts'), 0);
  });

  test('both made the same change: no conflict', () async {
    final payment = sale.payments.single;
    for (final db in [a, b]) {
      await save(db, sale.copyWith(payments: [payment.copyWith(amount: 700)]));
      expect(await _uploadAll(db), [
        {'status': 'applied'},
      ]);
    }
    expect(await count('entries'), 1);
  });

  test('deleted here, changed there: a conflict either way', () async {
    await a.deleteInvoice(sale.id!, user);
    await save(b, sale.copyWith(payments: [paid(10)]));
    await _uploadAll(b);
    expect((await _uploadAll(a)).single['status'], 'conflict');
    expect(await count('invoices'), 1);
  });

  test('an invoice deleted here, a payment added there: not lost', () async {
    await a.deleteInvoice(sale.id!, user);
    await save(b, sale.copyWith(payments: [...sale.payments, paid(10)]));
    await _uploadAll(b);
    expect((await _uploadAll(a)).single['status'], 'conflict');
    expect(await count('invoice_payments'), 2);
  });

  test('a changed row deleted there: a conflict; taking it back fails while '
      'what it needs is gone', () async {
    await a.deleteInvoice(sale.id!, user);
    await save(
      b,
      sale.copyWith(payments: [sale.payments.single.copyWith(amount: 5)]),
    );
    await _uploadAll(a);
    expect((await _uploadAll(b)).single['status'], 'conflict');
    final id = await _sql('select id from public.sync_conflicts');
    final answer = await _call("select public.resolve_conflict('$id', true);");
    expect(answer['status'], 'refused');
    expect(await count('sync_conflicts'), 1);
    expect(await count('invoice_payments'), 0);
  });

  test('an account changed on both, in other columns: both stay', () async {
    final account = (await a.getById(Account.table, bank, Account.fromMap))!;
    await a.update(Account.table, account.copyWith(name: 'OTP'));
    await b.update(Account.table, account.copyWith(swift: 'OTPVHUHB'));
    await _uploadAll(a);
    expect(await _uploadAll(b), [
      {'status': 'applied'},
    ]);
    expect(await value('accounts', bank, 'name'), 'OTP');
    expect(await value('accounts', bank, 'swift'), 'OTPVHUHB');
  });

  test('a category deleted: its entries, those of the other device too, stay '
      'without', () async {
    final category = (await FinanceRepositoryImpl(a).getCategories(user))
        .firstWhere((c) => c.type == EntryType.income);
    final entry = await b.saveEntry(
      Entry(
        accountId: bank,
        categoryId: category.id,
        type: EntryType.income,
        amount: 1,
        date: DateTime(2026, 3, 5),
      ),
      user,
    );
    await _uploadAll(b);
    await a.delete(EntryCategory.table, category.id!, userId: user);
    expect((await _uploadAll(a)).single['status'], 'applied');
    expect(await value('entries', entry, 'category_id'), isNull);
    expect(await count('entries'), 2);
  });

  test('a renamed built-in category is not put back by a device that gives '
      'it later', () async {
    final category = (await FinanceRepositoryImpl(a).getCategories(user)).first;
    await a.update(EntryCategory.table, category.copyWith(name: 'Mine'));
    await _uploadAll(a);
    final row = await _sql(
      "select to_jsonb(t) - 'owner_id' || '{\"name\": \"Built in\"}' "
      "from public.categories t where id = '${category.id}'",
    );
    expect(
      await _upload([
        {
          'op': 'PUT',
          'table': 'categories',
          'id': category.id,
          'data': jsonDecode(row),
        },
      ]),
      {'status': 'applied'},
    );
    expect(await value('categories', category.id!, 'name'), 'Mine');
  });

  test('the deductible VAT: a server upgraded to it, and an app without it: '
      'no conflict until it is set', () async {
    await _sql('alter table public.invoices drop column vat_deductible');
    // A new row of the new app before the upgrade: not refused.
    await save(
      a,
      Invoice(
        userId: user,
        direction: InvoiceDirection.incoming,
        number: 'B-1',
        issueDate: DateTime(2026, 3),
        fulfillmentDate: DateTime(2026, 3),
        netAmount: 1000,
        vatCode: VatCode.vat27,
        vatAmount: 270,
      ),
    );
    final crud = await (await a.database).getNextCrudTransaction();
    final changes = SyncConnector.parts(crud!.crud).single;
    await crud.complete();
    expect(await _upload(changes), {'status': 'applied'});

    final upgrade = File('supabase/upgrades/22_vat_deductible.sql')
        .readAsStringSync();
    await _sql(upgrade);
    await _sql(upgrade);
    final id = changes.single['id']! as String;
    final row = {...changes.single['data']! as Map<String, Object?>};
    Future<Object?> patch(
      Map<String, Object?> data,
      Map<String, Object?> old,
    ) async => (await _upload([
      {'op': 'PATCH', 'table': 'invoices', 'id': id, 'data': data, 'old': old},
    ]))['status'];
    expect(await patch({'number': 'B-2'}, row), 'applied');
    row['number'] = 'B-2';
    expect(await patch({'vat_deductible': 50}, row), 'applied');
    expect(await value('invoices', id, 'vat_deductible'), 50);
    expect(await patch({'number': 'B-3'}, row), 'conflict');
    row['vat_deductible'] = 50;
    expect(await patch({'vat_deductible': 101}, row), 'refused');
    expect(await patch({'vat_deductible': null}, row), 'applied');
  });

  test('a transaction sent again is done once', () async {
    final id = RowIds.fresh();
    await save(a, sale.copyWith(payments: [paid(1)]));
    final changes = (await _next(a))!;
    await _upload(changes, id: id);
    await save(b, sale.copyWith(payments: const []));
    await _uploadAll(b);
    expect(await _upload(changes, id: id), {'status': 'applied'});
  });

  test('refused, kept for the user: a wrong amount, an unknown column or '
      'table', () async {
    final payment = sale.payments.single;
    for (final (table, data) in [
      ('entries', {'amount': 0}),
      ('entries', {'amount': 'x'}),
      ('entries', {'from_a_newer_app': 1}),
      ('sync_conflicts', {'kind': 'x'}),
      ('users', {'id': 'x'}),
    ]) {
      final answer = await _upload([
        {
          'op': 'PATCH',
          'table': 'invoice_payments',
          'id': payment.id,
          'data': {'note': 'x'},
          'old': await _saved(a, 'invoice_payments', payment.id!),
        },
        {
          'op': 'PATCH',
          'table': table,
          'id': RowIds.paymentEntry(payment.id!),
          'data': data,
          'old': await _saved(a, 'entries', RowIds.paymentEntry(payment.id!)),
        },
      ]);
      expect(answer['status'], 'refused', reason: '$table $data');
    }
    expect(await value('invoice_payments', payment.id!, 'note'), '');
    expect(await count('sync_conflicts'), 5);
  });

  test("another account sees, changes and refers to nothing of it; the same "
      'fixed id can be theirs too', () async {
    final rate = RowIds.manualRate('EUR', 'HUF', '2026-03-05');
    final data = {
      'created_at': 1, 'date': '2026-03-05', 'currency': 'EUR', //
      'base': 'HUF', 'rate': 1.5,
    };
    expect(
      await _upload([
        {'op': 'PUT', 'table': 'manual_rates', 'id': rate, 'data': data},
      ], user: _other),
      {'status': 'applied'},
    );
    expect(await value('manual_rates', rate, 'rate'), 390.57);
    final refused = await _upload([
      {
        'op': 'PUT',
        'table': 'transfers',
        'id': RowIds.fresh(),
        // Their user_id, and an owner given in the data.
        'data': {'created_at': 1, 'user_id': user, 'owner_id': _me},
      },
      {'op': 'DELETE', 'table': 'profiles', 'id': user},
    ], user: _other);
    expect(refused['status'], 'conflict');
    expect(
      [for (final r in refused['rows']! as List) (r as Map)['row']],
      [null, null],
    );
    expect(await count('profiles'), 1);
    expect(await count('transfers'), 0);
  });

  test('the tables only through the functions, those only signed in', () async {
    for (final sql in [
      _as(_me, 'select * from public.entries;'),
      _as(_me, 'delete from public.entries;'),
      _as(_me, 'select * from public.sync_conflicts;'),
      _as(_me, 'select * from fineva_private.uploads;'),
      _as(_me, "select fineva_private.rows_of('$_me', '[]');"),
      "set role anon; select public.upload_changes('$_me', '[]');",
      _as('', "select public.upload_changes('$_me', '[]');"),
      _as('', "select public.resolve_conflict('$_me', true);"),
    ]) {
      final result = await _psql(sql);
      expect(result.exitCode, isNot(0), reason: sql);
      expect(result.stderr, matches('permission denied|No sync'), reason: sql);
    }
  });

  test('a deleted account takes all its rows', () async {
    await _sql("delete from auth.users where id = '$_me'");
    for (final table in AppSchema.synced.keys) {
      expect(await count(table), 0, reason: table);
    }
  });

  test('the biggest part of a first upload is quick: Supabase stops a '
      'request after 8 seconds', () async {
    final rows = [
      for (var i = 0; i < SyncConnector.partSize; i++)
        {
          'op': 'PUT',
          'table': 'entries',
          'id': RowIds.fresh(),
          'data': {
            'created_at': i, 'account_id': bank, 'type': 'income', //
            'amount': 100, 'date': '2026-03-05', 'note': '', 'opening': 0,
          },
        },
    ];
    final before = await count('entries');
    final watch = Stopwatch()..start();
    expect(await _upload(rows), {'status': 'applied'});
    printOnFailure('${watch.elapsed}');
    // ignore: avoid_print
    print('${rows.length} rows: ${watch.elapsedMilliseconds} ms');
    expect(watch.elapsed, lessThan(const Duration(seconds: 3)));
    expect(await count('entries'), before + rows.length);
  });
}

/// The synced columns of a row of [db].
Future<Map<String, Object?>> _saved(
  FinanceDatasource db,
  String table,
  String id,
) async {
  final row = await (await db.database).get(
    'SELECT ${AppSchema.synced[table]!.join(', ')} FROM $table WHERE id = ?',
    [id],
  );
  return {...row};
}
