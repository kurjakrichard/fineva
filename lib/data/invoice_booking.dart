import '../utils/utils.dart';
import 'models/models.dart';
import 'row_ids.dart';

/// The entries that book [invoice]'s payments on [account], each on its
/// day: none while it is unpaid or has no account, or if [account]'s
/// currency is neither the invoice's nor forint.
///
/// A paid amount goes in the account's currency (in forints at the
/// payments' exchange rate); a foreign currency entry keeps the rate for the
/// business taxes. For a [category] with a tax treatment (itemized taxation)
/// the VAT part is a separate entry, as in the cash-flow ledger: in the VAT
/// category for a cost, in the non-taxable income for a sale, if
/// [categories] has one. The VAT of a cost that may not be deducted
/// ([Invoice.vatDeductible], and any if not [deductsVat], see
/// `Profile.deductsVat`) is part of the cost. A negative payment (a credit note) books the other
/// way.
///
/// Each payment must have its id ([Invoice.withPaymentIds]): an entry's id is
/// made from it, so booking it again gives the same entry.
List<Entry> invoiceEntries(
  Invoice invoice, {
  required Account? account,
  required EntryCategory? category,
  required List<EntryCategory> categories,
  required bool deductsVat,
}) {
  if (invoice.payments.isEmpty || account == null) return const [];
  final rate = invoice.paidExchangeRate ?? invoice.exchangeRate;
  final sameCurrency = account.currency == invoice.currency;
  if (!sameCurrency && account.currency != Currency.huf) return const [];
  int inAccount(int amount) =>
      sameCurrency ? amount : invoice.currency.toHuf(amount, rate);

  final outgoing = invoice.direction == InvoiceDirection.outgoing;
  final vatApart = outgoing
      ? invoice.vatAmount
      : deductsVat
      ? invoice.deductibleOf(invoice.vatAmount)
      : 0;
  EntryCategory? vatCategory;
  if (category != null &&
      category.taxTreatment != TaxTreatment.none &&
      vatApart != 0 &&
      invoice.gross != 0) {
    final treatment = outgoing
        ? TaxTreatment.nonTaxableIncome
        : TaxTreatment.vat;
    vatCategory = categories
        .where((c) => c.taxTreatment == treatment)
        .firstOrNull;
  }
  final note = [
    invoice.number,
    if (invoice.partnerName.isNotEmpty) invoice.partnerName,
  ].join(' · ');

  Entry? entry(InvoicePayment payment, int amount, {bool vat = false}) {
    final value = inAccount(amount);
    if (value == 0) return null;
    final income = outgoing == value > 0;
    final paymentId = payment.id!;
    return Entry(
      id: RowIds.paymentEntry(paymentId, vat: vat),
      accountId: account.id!,
      categoryId: (vat ? vatCategory : category)?.id,
      type: income ? EntryType.income : EntryType.expense,
      amount: value.abs(),
      date: payment.date,
      note: note,
      rate: account.currency == Currency.huf ? null : rate / exchangeRateScale,
      invoiceId: invoice.id,
      paymentId: paymentId,
    );
  }

  return [
    for (final payment in invoice.payments)
      ...() {
        final paid = payment.amount;
        final vatPart = vatCategory == null
            ? 0
            : (paid * vatApart / invoice.gross).round();
        return [
          ?entry(payment, paid - vatPart),
          if (vatPart != 0) ?entry(payment, vatPart, vat: true),
        ];
      }(),
  ];
}

/// Whether [entry] can become the booking of an invoice's payment
/// ([withEntry]): a saved one recorded by itself, not an invoice's, a side of
/// a transfer or an opening balance.
bool isLinkable(Entry entry) =>
    entry.id != null &&
    entry.invoiceId == null &&
    !entry.isTransfer &&
    !entry.opening;

/// [invoice] with [entry], recorded before it on [account], as one more
/// payment: its day, amount and note, booked where it is, so saving the
/// invoice puts the payment's entry in place of it and the balances stay.
/// Its category becomes the booking's too, if it is the first payment.
///
/// Null if it can't be one: not [isLinkable], another currency, the other
/// way (a cost for a sale), more than what is open, or the invoice's other
/// payments are booked elsewhere (an invoice has one account).
Invoice? withEntry(Invoice invoice, Entry entry, Account account) {
  if (!isLinkable(entry) ||
      account.id != entry.accountId ||
      account.currency != invoice.currency) {
    return null;
  }
  final first = invoice.payments.isEmpty;
  if (!first && invoice.paidAccountId != entry.accountId) return null;
  final amount = invoice.direction == InvoiceDirection.outgoing
      ? entry.signedAmount
      : -entry.signedAmount;
  final open = invoice.openAmount;
  if (open == 0 || amount.sign != open.sign || amount.abs() > open.abs()) {
    return null;
  }
  return invoice.copyWith(
    payments: [
      ...invoice.payments,
      InvoicePayment(
        id: RowIds.fresh(),
        invoiceId: invoice.id,
        date: entry.date,
        amount: amount,
        method: switch (account.type) {
          AccountType.cash => PaymentMethod.cash,
          AccountType.card => PaymentMethod.card,
          AccountType.bank || AccountType.savings => PaymentMethod.transfer,
        },
        note: entry.note,
      ),
    ]..sort((a, b) => a.date.compareTo(b.date)),
    paidAccountId: () => entry.accountId,
    categoryId: first && entry.categoryId != null
        ? () => entry.categoryId
        : null,
  );
}
