import 'dart:io';

import 'package:fineva/data/data_export.dart';
import 'package:fineva/data/datasource/legacy_database.dart';
import 'package:fineva/data/datasource/legacy_schema.dart';
import 'package:fineva/providers/providers.dart' show currentDay;
import 'package:fineva/utils/utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import 'test_database.dart';

/// The databases from before the sync (schema versions 1 to 20): each is
/// converted at the first start.
void main() {
  late TestDatabase testDb;

  setUp(() async => testDb = await TestDatabase.create());
  tearDown(() => testDb.dispose());

  /// Makes a database of an old [version] where the app finds it, with the
  /// rows [fill] adds.
  void oldDatabase(int version, void Function(Database db) fill) {
    final db = sqlite3.open(testDb.legacyPath);
    db.execute('PRAGMA foreign_keys = ON');
    LegacySchema.upgrade(db, 0, to: version);
    fill(db);
    db.close();
  }

  int insert(Database db, String table, Map<String, Object?> row) {
    db.execute(
      'INSERT INTO $table (${row.keys.join(', ')}) '
      'VALUES (${List.filled(row.length, '?').join(', ')})',
      row.values.toList(),
    );
    return db.lastInsertRowId;
  }

  int user(Database db, String name, {bool business = true}) =>
      insert(db, 'profiles', {
        'name': name,
        'user_type': business ? 'soleProprietor' : 'personal',
        'tax_regime': 'flatRate',
        'vat_status': 'exempt',
      });

  int invoice(
    Database db,
    int user,
    String number,
    String day, {
    String direction = 'outgoing',
    int net = 1000,
    int vat = 0,
    int? account,
  }) => insert(db, 'invoices', {
    'user_id': user,
    'direction': direction,
    'number': number,
    'partner_location': 'domestic',
    'payment_method': 'cash',
    'issue_date': day,
    'fulfillment_date': day,
    'currency': 'HUF',
    'exchange_rate': exchangeRateScale,
    'net_amount': net,
    'vat_code': vat == 0 ? 'aam' : 'vat27',
    'vat_amount': vat,
    'paid_account_id': ?account,
  });

  int entry(
    Database db,
    int account,
    String type,
    int amount,
    String day, {
    Map<String, Object?> more = const {},
  }) => insert(db, 'entries', {
    'account_id': account,
    'type': type,
    'amount': amount,
    'date': day,
    ...more,
  });

  Future<List<Entry>> entriesOf(String user) =>
      FinanceRepositoryImpl(testDb.datasource).getEntries(user);

  test('version 1 data without a profile gets a user of its own', () async {
    oldDatabase(1, (db) {
      final food = insert(db, 'categories', {
        'name': 'Food',
        'type': 'expense',
        'color': 0xFFF4511E,
        'system_key': 'food',
      });
      final account = insert(db, 'accounts', {
        'name': 'Old',
        'type': 'cash',
        'currency': 'HUF',
        'initial_balance': 7,
      });
      entry(
        db,
        account,
        'expense',
        5,
        '2026-01-02',
        more: {'category_id': food},
      );
    });

    final db = testDb.datasource;
    final user = (await db.getAll(Profile.table, Profile.fromMap)).single;
    expect(user.name, '');
    expect(user.userType, UserType.personal);
    expect(await db.convertedProfile(1), user.id);
    final account = (await db.getAll(Account.table, Account.fromMap)).single;
    expect(account.name, 'Old');
    expect(account.userId, user.id);
    final categories = await db.getAll(
      EntryCategory.table,
      EntryCategory.fromMap,
    );
    final category = categories.singleWhere((c) => c.systemKey == 'food');
    expect(category.id, RowIds.builtInCategory(user.id!, 'food'));
    expect(category.scope, CategoryScope.personal);
    expect(category.icon, 'shopping_cart');
    final entries = await entriesOf(user.id!);
    final spent = entries.singleWhere((e) => !e.opening);
    expect(spent.categoryId, category.id);
    // Version 11: the opening balance is an entry, on the first entry's day.
    final opening = entries.singleWhere((e) => e.opening);
    expect(opening.signedAmount, 7);
    expect(opening.date, DateTime(2026, 1, 2));
    expect(opening.categoryId, isNull);
    expect(await db.accountBalances(user.id!), {account.id: 2});
  });

  test('an overdrawn opening balance without entries: an expense today; '
      'none for 0', () async {
    oldDatabase(1, (db) {
      for (final (name, balance) in [('Card', -500), ('Zero', 0)]) {
        insert(db, 'accounts', {
          'name': name,
          'type': 'card',
          'currency': 'HUF',
          'initial_balance': balance,
        });
      }
    });
    final opening = (await testDb.datasource.getAll(
      Entry.table,
      Entry.fromMap,
    )).single;
    expect(opening.opening, isTrue);
    expect(opening.type, EntryType.expense);
    expect(opening.amount, 500);
    expect(opening.date, currentDay());
  });

  test('a version 1 database without data has no user yet', () async {
    oldDatabase(1, (db) {});
    expect(
      await testDb.datasource.getAll(Profile.table, Profile.fromMap),
      isEmpty,
    );
  });

  test('the version 3 profile becomes the first user with the data', () async {
    oldDatabase(3, (db) {
      insert(db, 'profile', {
        'id': 1,
        'user_type': 'soleProprietor',
        'tax_regime': 'kata',
        'vat_status': 'registered',
        'eu_reporting': 1,
        'name': 'Kiss Anna',
        'tax_number': '10773381-2-44',
      });
      insert(db, 'accounts', {
        'name': 'Bank',
        'type': 'bank',
        'currency': 'EUR',
      });
    });
    final db = testDb.datasource;
    final user = (await db.getAll(Profile.table, Profile.fromMap)).single;
    expect(
      user,
      Profile(
        id: user.id,
        name: 'Kiss Anna',
        taxNumber: '10773381-2-44',
        userType: UserType.soleProprietor,
        taxRegime: TaxRegime.kata,
        vatStatus: VatStatus.registered,
        euReporting: true,
      ),
    );
    final account = (await db.getAll(Account.table, Account.fromMap)).single;
    expect(account.userId, user.id);
  });

  test("version 12: an entry's old HUF rate becomes its rate", () async {
    oldDatabase(11, (db) {
      final account = insert(db, 'accounts', {
        'user_id': user(db, 'Anna'),
        'name': 'Euro',
        'type': 'bank',
        'currency': 'EUR',
      });
      for (final rate in [3860700, null]) {
        entry(
          db,
          account,
          'income',
          100,
          '2026-03-04',
          more: {'exchange_rate': rate},
        );
      }
    });
    final entries = await testDb.datasource.getAll(
      Entry.table,
      Entry.fromMap,
      orderBy: 'created_at',
    );
    expect(entries.map((e) => e.rate), [386.07, null]);
    expect(entries.first.exchangeRate, 3860700);
    expect(entries.first.rateSource, isNull);
  });

  test('version 15: what users have had is given, so they get only the '
      'categories added later', () async {
    void category(Database db, int user, String name, String? key) =>
        insert(db, 'categories', {
          'user_id': user,
          'name': name,
          'type': 'expense',
          'color': 0,
          'system_key': key,
        });
    oldDatabase(14, (db) {
      // Anna deleted all but Salary, and renamed Housing.
      final anna = user(db, 'Anna', business: false);
      category(db, anna, 'Salary', 'salary');
      category(db, anna, 'Rent', null);
      category(db, user(db, 'Béla'), 'VAT', 'bizVat');
      user(db, 'Cili');
    });
    BuiltInCategory added(String key, BuiltInSet set) => BuiltInCategory(
      set: set,
      names: {'en': key},
      category: EntryCategory(
        name: key,
        type: EntryType.expense,
        systemKey: key,
        scope: CategoryScope.business,
      ),
    );
    final db = testDb.open(
      builtIns: BuiltInCategories([
        ...BuiltInCategories.current.all,
        added('gifts', BuiltInSet.personal),
        added('bizNew', BuiltInSet.business),
        added('bizItemizedNew', BuiltInSet.itemized),
      ]),
    );
    addTearDown(db.close);
    Future<List<String?>> keys(int oldId) async => [
      for (final c in await db.getAll(
        EntryCategory.table,
        EntryCategory.fromMap,
        where: 'user_id = ?',
        whereArgs: [await db.convertedProfile(oldId)],
        orderBy: 'created_at, id',
      ))
        c.systemKey,
    ];
    expect(await keys(1), ['salary', null, 'gifts']);
    expect(await keys(2), ['bizVat', 'bizNew', 'bizItemizedNew']);
    expect(await keys(3), ['bizNew']);
  });

  test("version 16: an invoice's payment becomes its first payment; no "
      'one has reported the MNB or the ECB yet', () async {
    oldDatabase(15, (db) {
      final ev = user(db, 'EV');
      final paid = invoice(db, ev, 'A-1', '2026-03-01', net: 100000);
      db.execute(
        "UPDATE invoices SET paid_date = '2026-03-10', paid_amount = 40000 "
        'WHERE id = ?',
        [paid],
      );
      invoice(db, ev, 'A-2', '2026-03-01');
    });
    final db = testDb.datasource;
    final profile = (await db.getAll(Profile.table, Profile.fromMap)).single;
    expect(profile.rateSourceReported, isFalse);
    // Their own bank's rates, typed in.
    expect(profile.rateSourceInUse, RateSource.manual);
    final invoices = await FinanceRepositoryImpl(db).getInvoices(profile.id!);
    final paid = invoices.firstWhere((i) => i.number == 'A-1');
    final payment = paid.payments.single;
    expect(payment.date, DateTime(2026, 3, 10));
    expect(payment.method, PaymentMethod.cash);
    expect(paid.openAmount, 60000);
    expect(invoices.firstWhere((i) => i.number == 'A-2').payments, isEmpty);
  });

  test("version 17: the revenue record's sorszám stored, in date order, "
      'each year apart; an incoming invoice has none', () async {
    oldDatabase(16, (db) {
      final ev = user(db, 'EV');
      // Recorded in another order than received.
      for (final (number, day, direction) in [
        ('A-3', '2026-03-09', 'outgoing'),
        ('A-1', '2026-01-09', 'outgoing'),
        ('B-1', '2026-02-01', 'incoming'),
        ('A-2', '2026-02-09', 'outgoing'),
        ('Z-1', '2025-12-09', 'outgoing'),
      ]) {
        insert(db, 'invoice_payments', {
          'invoice_id': invoice(db, ev, number, day, direction: direction),
          'date': day,
          'amount': 1000,
          'method': 'cash',
        });
      }
    });
    final db = testDb.datasource;
    final invoices = await FinanceRepositoryImpl(db)
        .getInvoices((await db.convertedProfile(1))!);
    expect(
      {for (final i in invoices) i.number: i.payments.single.recordNumber},
      {'A-1': 1, 'A-2': 2, 'A-3': 3, 'Z-1': 1, 'B-1': null},
    );
  });

  test('versions 18 to 20: the defaults of a sole proprietor', () async {
    oldDatabase(17, (db) => user(db, 'EV'));
    final db = testDb.datasource;
    final profile = (await db.getAll(Profile.table, Profile.fromMap)).single;
    // The garantált bérminimum, as calculated before.
    expect(profile.qualifiedActivity, isTrue);
    expect(profile.businessStart, isNull);
    expect(profile.localTaxRate, 200);
    expect(profile.localTaxMethod, LocalTaxMethod.banded);
  });

  group('version 20', () {
    /// Two payments on a day with their VAT apart, one without; a
    /// transfer; tax months; a rate typed in and a downloaded one; the
    /// same built-in category twice.
    void fill(Database db) {
      user(db, 'Other', business: false);
      final ev = user(db, 'EV');
      final bank = insert(db, 'accounts', {
        'user_id': ev,
        'name': 'Bank',
        'type': 'bank',
        'currency': 'HUF',
      });
      final cash = insert(db, 'accounts', {
        'user_id': ev,
        'name': 'Cash',
        'type': 'cash',
        'currency': 'HUF',
      });
      for (var i = 0; i < 2; i++) {
        insert(db, 'categories', {
          'user_id': ev,
          'name': 'VAT $i',
          'type': 'expense',
          'color': 0,
          'system_key': 'bizVat',
        });
      }
      final sale = invoice(
        db,
        ev,
        'A-1',
        '2026-03-01',
        net: 100000,
        vat: 27000,
        account: bank,
      );
      for (final (day, amount) in [
        ('2026-03-05', 63500),
        ('2026-03-05', 12700),
      ]) {
        insert(db, 'invoice_payments', {
          'invoice_id': sale,
          'date': day,
          'amount': amount,
          'method': 'transfer',
        });
      }
      for (final amount in [50000, 13500, 10000, 2700]) {
        entry(
          db,
          bank,
          'income',
          amount,
          '2026-03-05',
          more: {'invoice_id': sale},
        );
      }
      final small = invoice(db, ev, 'A-2', '2026-03-02', account: bank);
      insert(db, 'invoice_payments', {
        'invoice_id': small,
        'date': '2026-03-05',
        'amount': 1000,
        'method': 'cash',
      });
      entry(
        db,
        bank,
        'income',
        1000,
        '2026-03-05',
        more: {'invoice_id': small},
      );
      final transfer = insert(db, 'transfers', {'user_id': ev});
      entry(
        db,
        bank,
        'expense',
        500,
        '2026-03-06',
        more: {'transfer_id': transfer},
      );
      entry(
        db,
        cash,
        'income',
        500,
        '2026-03-06',
        more: {'transfer_id': transfer},
      );
      for (var month = 1; month <= 12; month++) {
        insert(db, 'tax_months', {'user_id': ev, 'year': 2026, 'month': month});
      }
      for (final source in ['manual', 'mnb']) {
        insert(db, 'exchange_rates', {
          'source': source,
          'date': '2026-03-05',
          'currency': 'EUR',
          'base': 'HUF',
          'rate': 390.5,
        });
      }
    }

    test('every row that is made from another gets its fixed id', () async {
      oldDatabase(20, fill);
      final db = testDb.datasource;
      final user = (await db.convertedProfile(2))!;
      final repository = FinanceRepositoryImpl(db);
      final invoices = await repository.getInvoices(user);
      final entries = await repository.getEntries(user);
      Entry byId(String id) => entries.singleWhere((e) => e.id == id);

      final sale = invoices.firstWhere((i) => i.number == 'A-1');
      expect(sale.payments.map((p) => p.amount), [63500, 12700]);
      final booked = [
        for (final payment in sale.payments)
          for (final vat in [false, true])
            byId(RowIds.paymentEntry(payment.id!, vat: vat)),
      ];
      expect(booked.map((e) => e.amount), [50000, 13500, 10000, 2700]);
      expect(booked.map((e) => e.paymentId).toSet(), {
        for (final payment in sale.payments) payment.id,
      });
      expect(booked.every((e) => e.invoiceId == sale.id), isTrue);
      final small = invoices.firstWhere((i) => i.number == 'A-2');
      expect(byId(RowIds.paymentEntry(small.payments.single.id!)).amount, 1000);

      final transfer = entries.firstWhere((e) => e.isTransfer).transferId!;
      expect(byId(RowIds.transferSide(transfer)).signedAmount, -500);
      expect(byId(RowIds.transferSide(transfer, to: true)).signedAmount, 500);

      final months = await repository.getTaxMonths(user);
      expect(months.map((m) => m.id), [
        for (var m = 1; m <= 12; m++) RowIds.taxMonth(user, 2026, m),
      ]);
      final rates = await repository.getRates();
      expect(
        {for (final rate in rates) rate.source: rate.id},
        {
          RateSource.manual: RowIds.manualRate('EUR', 'HUF', '2026-03-05'),
          RateSource.mnb: null,
        },
      );
      // Both of the doubled category are kept.
      final categories = await repository.getCategories(user);
      expect(categories.where((c) => c.systemKey == 'bizVat'), hasLength(2));
    });

    test('the old database is not touched, and converted only once', () async {
      oldDatabase(20, fill);
      final before = File(testDb.legacyPath).readAsBytesSync();
      final db = testDb.datasource;
      await db.delete(Profile.table, (await db.convertedProfile(1))!);
      await db.close();
      expect(File(testDb.legacyPath).readAsBytesSync(), before);

      final again = testDb.open();
      addTearDown(again.close);
      expect(await again.getAll(Profile.table, Profile.fromMap), hasLength(1));
      // Nothing but the databases is left behind.
      await again.close();
      expect(
        File(testDb.path).parent.listSync().map((f) => f.uri.pathSegments.last),
        unorderedEquals(['legacy.db', 'test.db']),
      );
    });

    test('an old backup is restored through the same conversion', () async {
      oldDatabase(20, fill);
      final bytes = File(testDb.legacyPath).readAsBytesSync();
      File(testDb.legacyPath).deleteSync();
      final db = testDb.datasource;
      await db.insertProfile(const Profile(name: 'Replaced'));
      await db.restore(bytes);
      expect(
        (await FinanceRepositoryImpl(db).getProfiles()).map((p) => p.name),
        ['Other', 'EV'],
      );
      expect(await entriesOf((await db.convertedProfile(2))!), hasLength(7));
    });

    test('a conversion that fails leaves no database, and the next start '
        'tries again', () async {
      File(testDb.legacyPath).writeAsStringSync('not a database at all');
      await expectLater(testDb.datasource.database, throwsA(anything));
      expect(File(testDb.path).existsSync(), isFalse);
      File(testDb.legacyPath).deleteSync();
      oldDatabase(20, fill);
      expect(await testDb.datasource.convertedProfile(2), isNotNull);
    });

    test('rows of no user are left out', () async {
      oldDatabase(20, (db) {
        fill(db);
        insert(db, 'accounts', {
          'name': 'Lost',
          'type': 'cash',
          'currency': 'HUF',
        });
      });
      final target = '${testDb.path}.converted';
      convertLegacyDatabase(testDb.legacyPath, target);
      final db = sqlite3.open(target);
      expect(db.select('SELECT name FROM accounts'), hasLength(2));
      db.close();
    });
  });
}
