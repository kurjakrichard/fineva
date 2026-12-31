import 'package:uuid/uuid.dart';

/// The ids of the rows: UUIDs, so two devices never give the same one to
/// different rows.
///
/// A row that is made from another (an invoice payment's entry, a side of a
/// transfer, a month of a tax year, a built-in category) gets a fixed id,
/// counted from the other's: two devices that make it offline make the same
/// row, not two. Without it a payment would be booked twice after they sync.
///
/// Never change how a fixed id is made: the saved rows have it.
abstract final class RowIds {
  static const Uuid _uuid = Uuid();
  static const String _namespace = '6d0d3b0e-5a0c-4d53-9d0b-2f6c1c7a4e91';

  static String _fixed(List<Object> parts) =>
      _uuid.v5(_namespace, parts.join(':'));

  /// A new row's.
  static String fresh() => _uuid.v4();

  /// The entry booking a payment of an invoice: its net (or whole) amount,
  /// or its VAT ([vat]).
  static String paymentEntry(String paymentId, {bool vat = false}) =>
      _fixed(['payment', paymentId, vat ? 'vat' : 'net']);

  /// A side of a transfer: the account it goes from, or [to].
  static String transferSide(String transferId, {bool to = false}) =>
      _fixed(['transfer', transferId, to ? 'to' : 'from']);

  /// What an item of a bank's statement was imported as: the entry, or the
  /// transfer. [nth] of the account's items of the same day and signed
  /// amount in the statement (from 0).
  static String statementItem(
    String accountId,
    String date,
    int amount,
    int nth,
  ) => _fixed(['statement', accountId, date, amount, nth]);

  static String taxMonth(String userId, int year, int month) =>
      _fixed(['taxMonth', userId, year, month]);

  /// An upload of the sync: the same when it is sent again.
  static String upload(String queueId, int? transactionId, String changes) =>
      _fixed(['upload', queueId, transactionId ?? '', changes]);

  /// A user's category made from the built-in one with [key].
  static String builtInCategory(String userId, String key) =>
      _fixed(['category', userId, key]);

  /// The note that a user has been given the built-in category with [key].
  static String givenCategory(String userId, String key) =>
      _fixed(['given', userId, key]);

  /// A rate typed in: one of a currency, base and day. The same on every
  /// device and for everyone, so on the server only unique per owner.
  static String manualRate(String currency, String base, String date) =>
      _fixed(['rate', currency, base, date]);
}
