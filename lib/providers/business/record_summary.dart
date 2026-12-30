import '../../data/data_export.dart';
import '../../utils/utils.dart';
import '../finance/finance_state.dart';

/// A received amount in forints: the net part (the VAT's base, the revenue
/// of a flat-rate or KATA user) and the VAT.
typedef NetAndVat = ({int net, int vat});

/// [payment] of [invoice] in forints, at the invoice's rate: the same as the
/// taxes count it.
NetAndVat paymentParts(Invoice invoice, InvoicePayment payment) {
  final net = invoice.netHuf(payment.amount);
  return (net: net, vat: invoice.huf(payment.amount) - net);
}

/// What the tax calculations of a sole proprietor miss.
extension RecordEntries on FinanceState {
  /// Whether [entry] is a revenue without an invoice: the revenue and the
  /// VAT are counted from the invoices, so it is in neither. Every income of
  /// a revenue record (flat-rate, KATA); of an itemized user's the ones in a
  /// revenue category. Never an invoices only user's: theirs has no entries.
  bool isUnlinked(Entry entry) {
    final profile = this.profile;
    if (profile == null || !profile.isSoleProprietor || profile.invoicesOnly) {
      return false;
    }
    return entry.type == EntryType.income &&
        isLinkable(entry) &&
        (profile.recordsRevenueOnly ||
            category(entry.categoryId)?.taxTreatment == TaxTreatment.revenue);
  }

  /// The [isUnlinked] entries from [start] to before [end].
  List<Entry> unlinkedIn(DateTime start, DateTime end) => [
    for (final entry in entries)
      if (!entry.date.isBefore(start) &&
          entry.date.isBefore(end) &&
          isUnlinked(entry))
        entry,
  ];
}
