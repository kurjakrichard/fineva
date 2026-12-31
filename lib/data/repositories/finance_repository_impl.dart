import 'dart:typed_data';

import '../built_in_categories.dart';
import '../datasource/finance_datasource.dart';
import '../../utils/utils.dart';
import '../models/models.dart';
import 'finance_repository.dart';

class FinanceRepositoryImpl implements FinanceRepository {
  FinanceRepositoryImpl(this._datasource);

  final FinanceDatasource _datasource;

  // Insert without id, update with id. Returns the row's id.
  /// Inserts [item] without id, or updates it if it is of [userId].
  Future<String> _save(String table, DbModel item, String? userId) async {
    final id = item.id;
    if (id == null) return _datasource.insert(table, item);
    await _datasource.update(table, item, userId: userId);
    return id;
  }

  static const String _byUser = 'user_id = ?';

  @override
  Future<List<Profile>> getProfiles() => _datasource.getAll(
    Profile.table,
    Profile.fromMap,
    orderBy: 'created_at, id',
  );

  @override
  Future<String> saveProfile(Profile profile) async {
    final id = profile.id;
    if (id == null) return _datasource.insertProfile(profile);
    await _datasource.update(Profile.table, profile);
    return id;
  }

  @override
  Future<String?> convertedProfile(int oldId) =>
      _datasource.convertedProfile(oldId);

  /// Its accounts (and their entries) and categories go with it (ON DELETE
  /// CASCADE).
  @override
  Future<void> deleteProfile(Profile profile) =>
      _datasource.delete(Profile.table, profile.id!);

  @override
  Future<List<Account>> getAccounts(String userId) => _datasource.getAll(
    Account.table,
    Account.fromMap,
    where: _byUser,
    whereArgs: [userId],
    orderBy: 'name',
  );

  @override
  Future<String> saveAccount(Account account) =>
      _save(Account.table, account, account.userId);

  /// Its entries go with it (ON DELETE CASCADE).
  @override
  Future<void> deleteAccount(Account account) =>
      _datasource.delete(Account.table, account.id!, userId: account.userId);

  @override
  Future<Map<String, int>> getAccountBalances(String userId) =>
      _datasource.accountBalances(userId);

  @override
  Future<int> getEntryCount(Account account) =>
      _datasource.entryCount(account.id!);

  @override
  Future<List<EntryCategory>> getCategories(String userId) =>
      _datasource.getAll(
        EntryCategory.table,
        EntryCategory.fromMap,
        where: _byUser,
        whereArgs: [userId],
        orderBy: 'type, created_at, id',
      );

  @override
  Future<String> saveCategory(EntryCategory category) =>
      _save(EntryCategory.table, category, category.userId);

  /// Its entries stay, without category (ON DELETE SET NULL).
  @override
  Future<void> deleteCategory(EntryCategory category) => _datasource.delete(
    EntryCategory.table,
    category.id!,
    userId: category.userId,
  );

  @override
  Future<List<Entry>> getEntries(String userId) => _datasource.getAll(
    Entry.table,
    Entry.fromMap,
    where: 'account_id IN (SELECT id FROM ${Account.table} WHERE user_id = ?)',
    whereArgs: [userId],
    // The opening entry the oldest of its day.
    orderBy: 'date DESC, opening ASC, created_at DESC, id DESC',
  );

  @override
  Future<String> saveEntry(Entry entry, String userId) =>
      _datasource.saveEntry(entry, userId);

  @override
  Future<String> saveTransfer(
    String? id,
    String userId,
    Entry from,
    Entry to,
  ) => _datasource.saveTransfer(id, userId, from, to);

  @override
  Future<int> saveStatement(
    String userId,
    List<Entry> entries,
    Map<String, ({Entry from, Entry to})> transfers,
  ) => _datasource.saveStatement(userId, entries, transfers);

  @override
  Future<void> deleteTransfer(String id, String userId) =>
      _datasource.deleteTransfer(id, userId);

  @override
  Future<int> updateEntries(List<Entry> entries) =>
      _datasource.updateAll(Entry.table, entries);

  @override
  Future<void> deleteEntry(Entry entry, String userId) =>
      _datasource.deleteEntry(entry.id!, userId);

  @override
  Future<List<Invoice>> getInvoices(String userId) async {
    final (invoices, payments) = await (
      _datasource.getAll(
        Invoice.table,
        Invoice.fromMap,
        where: _byUser,
        whereArgs: [userId],
        orderBy: 'fulfillment_date DESC, created_at DESC, id DESC',
      ),
      _datasource.getPayments(userId),
    ).wait;
    final byInvoice = <String, List<InvoicePayment>>{};
    for (final payment in payments) {
      (byInvoice[payment.invoiceId!] ??= []).add(payment);
    }
    return [
      for (final invoice in invoices)
        invoice.copyWith(payments: byInvoice[invoice.id] ?? const []),
    ];
  }

  @override
  Future<String> saveInvoice(
    Invoice invoice,
    List<Entry> entries, {
    Set<String> replaced = const {},
  }) => _datasource.saveInvoice(invoice, entries, replaced: replaced);

  @override
  Future<List<String>> saveInvoices(List<(Invoice, List<Entry>)> invoices) =>
      _datasource.saveInvoices(invoices);

  /// Its booked entries go with it (ON DELETE CASCADE).
  @override
  Future<void> deleteInvoice(Invoice invoice) =>
      _datasource.deleteInvoice(invoice.id!, invoice.userId!);

  @override
  Future<List<TaxMonth>> getTaxMonths(String userId) => _datasource.getAll(
    TaxMonth.table,
    TaxMonth.fromMap,
    where: _byUser,
    whereArgs: [userId],
    orderBy: 'year, month',
  );

  @override
  Future<void> saveTaxYear(String userId, int year, List<TaxMonth> months) =>
      _datasource.saveTaxYear(userId, year, months);

  @override
  Future<List<Asset>> getAssets(String userId) => _datasource.getAll(
    Asset.table,
    Asset.fromMap,
    where: _byUser,
    whereArgs: [userId],
    orderBy: 'purchase_date DESC, created_at DESC, id DESC',
  );

  @override
  Future<String> saveAsset(Asset asset) =>
      _save(Asset.table, asset, asset.userId);

  @override
  Future<void> deleteAsset(Asset asset) =>
      _datasource.delete(Asset.table, asset.id!, userId: asset.userId);

  @override
  Future<List<ExchangeRate>> getRates() => _datasource.getRates();

  @override
  Future<int> saveRates(List<ExchangeRate> rates) =>
      _datasource.saveRates(rates);

  @override
  Future<void> deleteRate(ExchangeRate rate) => _datasource.deleteRate(rate);

  @override
  Future<Map<Currency, DateTime>> lastRateDays(RateSource source) =>
      _datasource.lastRateDays(source);

  @override
  Future<Map<Currency, DateTime>> firstRateDays(RateSource source) =>
      _datasource.firstRateDays(source);

  @override
  Future<({Set<Currency> currencies, DateTime? firstDay})> rateNeeds() =>
      _datasource.rateNeeds();

  @override
  Future<void> addBusinessCategories(String userId) =>
      _datasource.addBuiltIns(userId, BuiltInSet.itemized);

  @override
  Future<Uint8List> backup() => _datasource.backup();

  @override
  Future<void> restore(Uint8List bytes) => _datasource.restore(bytes);
}
