import 'dart:typed_data';

import '../../utils/utils.dart';
import '../models/models.dart';

/// Everything the app reads and writes. Saving a model without id inserts
/// it, with id updates it. Accounts, categories and entries belong to one
/// user: they are read by the user's id.
// A user's rows are only changed and deleted as theirs: an account,
// category, invoice or asset by its `userId`, an entry and a transfer by the
// user given; another user's makes a StateError.
abstract class FinanceRepository {
  /// Every user, in the order they were added. Empty until the first
  /// onboarding is finished.
  Future<List<Profile>> getProfiles();

  /// A new user gets the built-in categories.
  Future<String> saveProfile(Profile profile);

  /// The id of the user that had the whole number [oldId] before the ids
  /// were changed for the sync; null if there is none.
  Future<String?> convertedProfile(int oldId);

  /// The user's accounts, entries and categories go with it.
  Future<void> deleteProfile(Profile profile);

  Future<List<Account>> getAccounts(String userId);
  Future<String> saveAccount(Account account);
  Future<void> deleteAccount(Account account);

  /// Balance of every account of the user by id.
  Future<Map<String, int>> getAccountBalances(String userId);
  Future<int> getEntryCount(Account account);

  Future<List<EntryCategory>> getCategories(String userId);
  Future<String> saveCategory(EntryCategory category);
  Future<void> deleteCategory(EntryCategory category);

  /// Every entry of the user's accounts, the newest first.
  Future<List<Entry>> getEntries(String userId);

  /// An entry of the user with [userId]: on their account, in their
  /// category; a saved one only if theirs (a StateError otherwise).
  Future<String> saveEntry(Entry entry, String userId);

  /// Saves a transfer (a new one without [id]) of the current user as its
  /// sides [from] and [to]; returns its id.
  Future<String> saveTransfer(String? id, String userId, Entry from, Entry to);

  /// Saves what was chosen of a bank's statement at once: [entries] with
  /// their ids, [transfers] by id; the ones already there stay as they are.
  /// Returns how many are new.
  Future<int> saveStatement(
    String userId,
    List<Entry> entries,
    Map<String, ({Entry from, Entry to})> transfers,
  );

  /// Deletes a transfer of the user with [userId], both its sides.
  Future<void> deleteTransfer(String id, String userId);

  /// Updates saved [entries] at once; returns how many.
  Future<int> updateEntries(List<Entry> entries);
  Future<void> deleteEntry(Entry entry, String userId);

  /// The user's invoices, the newest (by fulfillment) first.
  /// With their payments.
  Future<List<Invoice>> getInvoices(String userId);

  /// With the [entries] booking its payment (see `invoiceEntries`), in
  /// place of those booked before, and of the ones with the ids
  /// [replaced], recorded by themselves (deleted).
  Future<String> saveInvoice(
    Invoice invoice,
    List<Entry> entries, {
    Set<String> replaced = const {},
  });

  /// Several in one transaction (a payment moved from one to another).
  Future<List<String>> saveInvoices(List<(Invoice, List<Entry>)> invoices);
  Future<void> deleteInvoice(Invoice invoice);

  /// The user's assets, the newest first.
  /// [userId]'s saved [TaxMonth]s, by year and month.
  Future<List<TaxMonth>> getTaxMonths(String userId);

  /// The twelve [months] of [year] of [userId] in place of the saved ones.
  Future<void> saveTaxYear(String userId, int year, List<TaxMonth> months);

  Future<List<Asset>> getAssets(String userId);
  Future<String> saveAsset(Asset asset);
  Future<void> deleteAsset(Asset asset);

  /// Adds the categories of itemized taxation the user doesn't have yet.
  Future<void> addBusinessCategories(String userId);

  /// Every exchange rate (shared by the users).
  Future<List<ExchangeRate>> getRates();

  /// Saves [rates]; one of the same source, currency, base and day is
  /// replaced. Returns how many.
  Future<int> saveRates(List<ExchangeRate> rates);
  Future<void> deleteRate(ExchangeRate rate);

  /// The last day with a rate of [source], by currency.
  Future<Map<Currency, DateTime>> lastRateDays(RateSource source);
  Future<Map<Currency, DateTime>> firstRateDays(RateSource source);

  /// The currencies every user needs rates for, and the first day of an
  /// entry or invoice.
  Future<({Set<Currency> currencies, DateTime? firstDay})> rateNeeds();

  /// The whole database (every user) as the bytes of a file.
  Future<Uint8List> backup();

  /// Replaces the whole database with a [backup]; throws a BackupException
  /// if it can't.
  Future<void> restore(Uint8List bytes);
}
