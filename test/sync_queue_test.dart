import 'package:fineva/data/data_export.dart';
import 'package:fineva/utils/utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:powersync/powersync.dart' show CrudEntry;

import 'test_database.dart';

/// What the database collects for the upload (without a server).
void main() {
  late TestDatabase testDb;
  late FinanceDatasource db;
  late String user;
  late String bank;
  late String cash;

  setUp(() async {
    testDb = await TestDatabase.create();
    db = testDb.datasource;
    user = await db.insertProfile(
      const Profile(
        name: 'EV',
        userType: UserType.soleProprietor,
        taxRegime: TaxRegime.itemized,
      ),
    );
    bank = await db.insert(Account.table, Account(userId: user, name: 'Bank'));
    cash = await db.insert(Account.table, Account(userId: user, name: 'Cash'));
  });
  tearDown(() => testDb.dispose());

  /// The changes queued, by the transactions they were made in, taken out
  /// of the queue.
  Future<List<List<CrudEntry>>> queued() async {
    final transactions = <List<CrudEntry>>[];
    while (true) {
      final next = await (await db.database).getNextCrudTransaction();
      if (next == null) return transactions;
      transactions.add(next.crud);
      await next.complete();
    }
  }

  String text(CrudEntry e) => '${e.op.name} ${e.table}';

  Entry side(String account, EntryType type, int amount) => Entry(
    accountId: account,
    type: type,
    amount: amount,
    date: DateTime(2026, 3, 5),
  );

  Invoice sale({
    String? id,
    List<InvoicePayment> payments = const [],
    String number = 'A-1',
  }) => Invoice(
    id: id,
    userId: user,
    direction: InvoiceDirection.outgoing,
    number: number,
    issueDate: DateTime(2026, 3),
    fulfillmentDate: DateTime(2026, 3),
    netAmount: 1000,
    vatCode: VatCode.aam,
    payments: payments,
    paidAccountId: bank,
  );

  /// Saves [invoice] booked on the bank account, as the app does.
  Future<Invoice> save(Invoice invoice) async {
    final ready = invoice.withPaymentIds();
    final repository = FinanceRepositoryImpl(db);
    final id = await repository.saveInvoice(
      ready,
      invoiceEntries(
        ready,
        account: Account(id: bank, userId: user, name: 'Bank'),
        category: null,
        categories: const [],
        deductsVat: true,
      ),
    );
    return (await repository.getInvoices(user)).firstWhere((i) => i.id == id);
  }

  final payment = InvoicePayment(date: DateTime(2026, 3, 5), amount: 600);

  test('never switched on: nothing is collected', () async {
    final saved = await save(sale(payments: [payment]));
    await db.deleteInvoice(saved.id!, user);
    expect(await (await db.syncQueue).isOn, isFalse);
    expect(await queued(), isEmpty);
    final triggers = await (await db.database).getAll(
      "SELECT name FROM sqlite_master WHERE type = 'trigger' "
      "AND name NOT LIKE 'ps_%' AND name NOT LIKE 'powersync%'",
    );
    expect(triggers, isEmpty);
  });

  test('switched on: every row there is, parents first; without the '
      'sorszám and the downloaded rates', () async {
    await save(sale(payments: [payment]));
    await db.saveRates([
      for (final source in [RateSource.mnb, RateSource.manual])
        ExchangeRate(
          source: source,
          date: DateTime(2026, 3, 5),
          currency: Currency.eur,
          base: Currency.huf,
          rate: 390.5,
        ),
    ]);
    await (await db.syncQueue).start(uploadExisting: true);
    final crud = (await queued()).expand((t) => t).toList();
    expect(crud.every((e) => e.op.name == 'put'), isTrue);
    expect({for (final e in crud) e.table}.toList(), [
      'profiles', 'accounts', 'categories', 'given_categories', //
      'invoices', 'invoice_payments', 'entries', 'manual_rates',
    ]);
    final paid = crud.singleWhere((e) => e.table == 'invoice_payments');
    expect(paid.opData, isNot(contains('record_number')));
    expect(paid.opData, containsPair('amount', 600));
    expect(crud.where((e) => e.table == 'manual_rates'), hasLength(1));
  });

  test('stopped for good: the triggers and the queue go, the data stays, '
      'and it can start again', () async {
    final queue = await db.syncQueue;
    await queue.start(uploadExisting: true);
    await save(sale(payments: [payment]));
    await queue.stop();
    expect(await queue.isOn, isFalse);
    await save(sale(number: 'A-2'));
    expect(await queued(), isEmpty);
    expect(await FinanceRepositoryImpl(db).getInvoices(user), hasLength(2));
    await queue.start(uploadExisting: true);
    final crud = (await queued()).expand((t) => t);
    expect(crud.where((e) => e.table == 'invoices'), hasLength(2));
  });

  test('a version 21 database that syncs is upgraded: nothing is queued by '
      'it, what came down for the new column is there, later changes are '
      'collected with it', () async {
    final kept = await save(sale());
    final set = await save(sale(number: 'A-2'));
    final queue = await db.syncQueue;
    await queue.start(uploadExisting: false);
    final raw = await db.database;
    // Back to version 21, with its triggers.
    await raw.writeTransaction((tx) async {
      await SyncQueue.dropTriggers(tx);
      await tx.execute('ALTER TABLE invoices DROP COLUMN vat_deductible');
      await SyncQueue.createTriggers(tx);
      await tx.execute('INSERT INTO ps_buckets (id, name) VALUES (1, ?)', [
        'all',
      ]);
      await tx.execute(
        'INSERT INTO ps_oplog (bucket, op_id, row_type, row_id, data, hash) '
        "VALUES (1, 1, 'invoices', ?, ?, 0)",
        [set.id, '{"vat_deductible":50}'],
      );
      await tx.execute('PRAGMA user_version = 21');
    });
    await db.close();

    db = testDb.open();
    addTearDown(db.close);
    expect(await queued(), isEmpty);
    expect(await (await db.syncQueue).isOn, isTrue);
    final invoices = {
      for (final i in await FinanceRepositoryImpl(db).getInvoices(user))
        i.id: i.vatDeductible,
    };
    expect(invoices, {kept.id: 100, set.id: 50});
    await db.update(
      Invoice.table,
      Invoice.fromMap({'id': kept.id, ...kept.toMap(), 'vat_deductible': 70}),
    );
    final change = (await queued()).single.single;
    expect(change.opData, {'vat_deductible': 70});
    expect(change.previousValues, containsPair('vat_deductible', null));
  });

  group('switched on', () {
    setUp(() async => (await db.syncQueue).start(uploadExisting: false));

    test('an invoice, its payment and its entry in one transaction; saved '
        'again as it is, nothing', () async {
      final saved = await save(sale(payments: [payment]));
      expect((await queued()).single.map(text), [
        'put invoices',
        'put invoice_payments',
        'put entries',
      ]);
      await save(saved);
      expect(await queued(), isEmpty);
    });

    test('a changed payment changes its entry in place, with only the '
        'changed columns', () async {
      final saved = await save(sale(payments: [payment]));
      final id = saved.payments.single.id!;
      await queued();
      await save(
        saved.copyWith(payments: [saved.payments.single.copyWith(amount: 700)]),
      );
      final crud = (await queued()).single;
      expect(
        {for (final e in crud) (text(e), e.id): e.opData},
        {
          ('patch invoice_payments', id): {'amount': 700},
          ('patch entries', RowIds.paymentEntry(id)): {'amount': 700},
        },
      );
    });

    test('a deleted payment takes its entry with it', () async {
      final saved = await save(sale(payments: [payment]));
      await queued();
      await save(saved.copyWith(payments: const []));
      expect(
        (await queued()).single.map(text),
        unorderedEquals(['delete invoice_payments', 'delete entries']),
      );
    });

    test('a renumbered payment is not a change', () async {
      await save(sale(payments: [payment]));
      await queued();
      // An earlier one: the first becomes the second.
      await save(
        sale(
          number: 'A-0',
          payments: [InvoicePayment(date: DateTime(2026, 3, 1), amount: 100)],
        ),
      );
      final crud = (await queued()).single;
      expect(crud.where((e) => e.op.name != 'put'), isEmpty);
    });

    test('a transfer saved again keeps its two sides', () async {
      final id = await db.saveTransfer(
        null,
        user,
        side(bank, EntryType.expense, 500),
        side(cash, EntryType.income, 500),
      );
      expect((await queued()).single, hasLength(3));
      await db.saveTransfer(
        id,
        user,
        side(bank, EntryType.expense, 400),
        side(cash, EntryType.income, 400),
      );
      expect(
        {for (final e in (await queued()).single) e.id: text(e)},
        {
          RowIds.transferSide(id): 'patch entries',
          RowIds.transferSide(id, to: true): 'patch entries',
        },
      );
    });

    test(
      'a tax year saved again changes only the month that differs',
      () async {
        final months = [
          for (var m = 1; m <= 12; m++) TaxMonth(year: 2026, month: m),
        ];
        await db.saveTaxYear(user, 2026, months);
        expect((await queued()).single, hasLength(12));
        months[4] = months[4].copyWith(children: 2);
        await db.saveTaxYear(user, 2026, months);
        final change = (await queued()).single.single;
        expect(change.id, RowIds.taxMonth(user, 2026, 5));
        expect(change.opData, {'children': 2});
      },
    );

    test(
      'a backup has none of it, and restoring one switches it off',
      () async {
        await save(sale(payments: [payment]));
        final bytes = await db.backup();
        await db.restore(bytes);
        expect(await (await db.syncQueue).isOn, isFalse);
        expect(await queued(), isEmpty);
        expect(await FinanceRepositoryImpl(db).getInvoices(user), hasLength(1));
      },
    );
  });

  test(
    "a built-in category renamed, then given again: both are there",
    () async {
      await db.addBuiltIns(user, BuiltInSet.itemized);
      Future<List<EntryCategory>> categories() =>
          FinanceRepositoryImpl(db).getCategories(user);
      final it = (await categories()).firstWhere((c) => c.systemKey == 'bizIt');
      await db.update(EntryCategory.table, it.copyWith(name: 'Computers'));
      await db.addBuiltIns(user, BuiltInSet.itemized);
      final after = await categories();
      expect(after.where((c) => c.name == 'Computers'), hasLength(1));
      expect(after.where((c) => c.systemKey == 'bizIt'), hasLength(1));
    },
  );
}
