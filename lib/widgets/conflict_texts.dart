import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' show BuildContext;

import '../data/data_export.dart';
import '../l10n/l10n.dart';
import '../providers/providers.dart';
import '../utils/utils.dart';
import 'confirm_dialog.dart';

typedef ConflictField = ({String label, String changed, String current});
typedef ConflictRowText = ({String title, List<ConflictField> fields});

/// The rows of a conflict in words: only what differs, and only what the
/// user knows of. An invoice's booked entries follow it, so they aren't
/// shown beside it.
class ConflictTexts {
  ConflictTexts(this.l10n, this.names, this.conflict);

  final AppLocalizations l10n;
  final ConflictNames names;
  final SyncConflict conflict;

  static const String _none = '–';

  late final List<ConflictRowText> rows = [
    for (final row in conflict.rows)
      if (row.differs && !_hidden(row))
        if (_row(row) case final text when text.fields.isNotEmpty) text,
  ];

  bool _hidden(ConflictRow row) => switch (row.table) {
    AppSchema.transfers || AppSchema.givenCategories => true,
    AppSchema.entries =>
      (row.changed ?? row.current)?['payment_id'] != null &&
          conflict.rows.any(
            (r) =>
                r.differs &&
                (r.table == AppSchema.invoices ||
                    r.table == AppSchema.invoicePayments),
          ),
    _ => false,
  };

  ConflictRowText _row(ConflictRow row) {
    final changed = row.changed;
    final current = row.current;
    final columns = changed != null && current != null
        ? row.differing
        // Only one of them is there: what is known of it.
        : [
            for (final MapEntry(:key, :value) in (changed ?? current!).entries)
              if (value != null && value != '') key,
          ];
    return (
      title: _title(row),
      fields: [
        if (changed == null || current == null)
          (
            label: '',
            changed: changed == null ? l10n.syncDeleted : '',
            current: current == null ? l10n.syncMissing : '',
          ),
        for (final column in columns)
          if (_label(row.table, column) case final label?)
            (
              label: label,
              changed: changed == null ? '' : _value(row, changed, column),
              current: current == null ? '' : _value(row, current, column),
            ),
      ],
    );
  }

  String _title(ConflictRow row) {
    final values = (row.current ?? row.changed)!;
    String named(String kind, Object? name) =>
        name == null || name == '' ? kind : '$kind: $name';
    return switch (row.table) {
      AppSchema.profiles => named(l10n.profile, values['name']),
      AppSchema.accounts => named(l10n.account, values['name']),
      AppSchema.categories => named(
        l10n.category,
        l10n.categoryName(EntryCategory.fromMap({'id': row.id, ...values})),
      ),
      AppSchema.invoices => named(l10n.paymentInvoice, values['number']),
      AppSchema.invoicePayments => named(
        l10n.addPayment,
        _invoice(values['invoice_id'])?['number'],
      ),
      AppSchema.entries => named(
        values['transfer_id'] == null ? l10n.entry : l10n.transfer,
        names.accounts[values['account_id']]?.name,
      ),
      AppSchema.assets => named(l10n.assets, values['name']),
      AppSchema.taxMonths => DateFormat.yMMMM(
        l10n.localeName,
      ).format(DateTime(values['year']! as int, values['month']! as int)),
      _ => named(l10n.exchangeRates, values['currency']),
    };
  }

  /// Null: not for the user (which row it belongs to).
  String? _label(String table, String column) => switch ((table, column)) {
    (AppSchema.invoices, 'partner_name') => l10n.partnerName,
    (AppSchema.invoices, 'partner_tax_number') => l10n.taxNumber,
    (AppSchema.invoices, 'partner_location') => l10n.partner,
    (AppSchema.invoices, 'number') => l10n.invoiceNumber,
    (AppSchema.invoices, 'direction') => l10n.paymentInvoice,
    (AppSchema.assets, 'amount') => l10n.assetCost,
    (AppSchema.assets, 'rate') => l10n.depreciationRate,
    (AppSchema.assets, 'invoice_number') => l10n.invoiceNumber,
    (AppSchema.taxMonths, 'main_occupation') => l10n.occupation,
    (AppSchema.taxMonths, 'children') => l10n.children,
    (AppSchema.taxMonths, 'under25') => l10n.allowanceUnder25,
    (AppSchema.taxMonths, 'mother') => l10n.allowanceMother,
    (AppSchema.taxMonths, 'first_marriage') => l10n.allowanceFirstMarriage,
    (AppSchema.taxMonths, 'severely_disabled') => l10n.allowancePersonal,
    (AppSchema.taxMonths, 'reduced_capacity') => l10n.reducedCapacity,
    (AppSchema.entries || AppSchema.categories, 'type') => l10n.filterType,
    (AppSchema.accounts, 'type') => l10n.accountType,
    (_, 'name') => l10n.name,
    (_, 'description') => l10n.invoiceDescription,
    (_, 'account_id') => l10n.account,
    (_, 'paid_account_id') => l10n.bookedOn,
    (_, 'category_id') => l10n.category,
    (_, 'amount') => l10n.amount,
    (_, 'date') => l10n.date,
    (_, 'note') => l10n.note,
    (_, 'rate' || 'exchange_rate') => l10n.exchangeRate,
    (_, 'paid_exchange_rate') => l10n.paidExchangeRate,
    (_, 'method' || 'payment_method') => l10n.paymentMethod,
    (_, 'issue_date') => l10n.issueDate,
    (_, 'fulfillment_date') => l10n.fulfillmentDate,
    (_, 'due_date') => l10n.dueDate,
    (_, 'closed_date') => l10n.closedDate,
    (_, 'currency') => l10n.currency,
    (_, 'net_amount') => l10n.netAmount,
    (_, 'vat_code') => l10n.vatCode,
    (_, 'vat_amount') => l10n.vatAmount,
    (_, 'vat_deductible') => l10n.vatDeductible,
    (_, 'purchase_date') => l10n.purchaseDate,
    (_, 'supplier') => l10n.supplier,
    _ => null,
  };

  String _value(ConflictRow row, Map<String, Object?> values, String column) {
    final value = values[column];
    if (column == 'vat_deductible') return '${value ?? 100}%';
    if (value == null || value == '') return _none;
    return switch ((row.table, column)) {
      (AppSchema.assets, 'rate') => '${(value as int) / 100}%',
      (AppSchema.entries || AppSchema.manualRates, 'rate') => rateInput(
        (value as num).toDouble(),
      ),
      (AppSchema.entries || AppSchema.categories, 'type') => l10n.entryTypeName(
        EntryType.values.byName(value as String),
      ),
      (AppSchema.accounts, 'type') => l10n.accountTypeName(
        AccountType.values.byName(value as String),
      ),
      (AppSchema.taxMonths, 'main_occupation') =>
        value == 1 ? l10n.occupationMain : l10n.occupationSecondary,
      (AppSchema.taxMonths, 'children') => '$value',
      (AppSchema.taxMonths, _) => value == 1 ? l10n.yes : l10n.no,
      (_, 'amount' || 'net_amount' || 'vat_amount') => _currency(
        row.table,
        values,
      ).format(value as int, l10n.localeName),
      (_, 'exchange_rate' || 'paid_exchange_rate') => exchangeRateText(
        value as int,
      ),
      (
        _,
        'date' ||
            'issue_date' ||
            'fulfillment_date' ||
            'due_date' ||
            'closed_date' ||
            'purchase_date',
      ) =>
        DateFormat.yMMMd(l10n.localeName)
            .format(DateTime.parse(value as String)),
      (_, 'account_id' || 'paid_account_id') =>
        names.accounts[value]?.name ?? l10n.syncDeleted,
      (_, 'category_id') => switch (names.categories[value]) {
        final category? => l10n.categoryName(category),
        null => l10n.syncDeleted,
      },
      (_, 'direction') => l10n.invoiceDirectionName(
        InvoiceDirection.values.byName(value as String),
      ),
      (_, 'partner_location') => l10n.partnerLocationName(
        PartnerLocation.values.byName(value as String),
      ),
      (_, 'method' || 'payment_method') => l10n.paymentMethodName(
        PaymentMethod.values.byName(value as String),
      ),
      (_, 'vat_code') => l10n.vatCodeName(
        VatCode.values.byName(value as String),
      ),
      _ => '$value',
    };
  }

  Currency _currency(String table, Map<String, Object?> values) {
    final code = switch (table) {
      AppSchema.invoices => values['currency'],
      AppSchema.invoicePayments => _invoice(values['invoice_id'])?['currency'],
      AppSchema.entries => names.accounts[values['account_id']]?.currency.code,
      _ => null,
    };
    return code == null ? Currency.huf : Currency.fromCode(code as String);
  }

  /// The number and currency of an invoice, also of one only the conflict
  /// has.
  Map<String, Object?>? _invoice(Object? id) {
    final invoice = names.invoices[id];
    if (invoice != null) return invoice.toMap();
    final row = conflict.rows
        .where((r) => r.table == AppSchema.invoices && r.id == id)
        .firstOrNull;
    return row?.current ?? row?.changed;
  }
}

/// "Another device changed this while you had it open": before saving a
/// form of [opened], given what there is [now] (null: deleted). True: save
/// it.
Future<bool> confirmChangedMeanwhile<T>(
  BuildContext context, {
  required T opened,
  required T? now,
}) async {
  final l10n = context.l10n;
  if (now == null) {
    showMessage(context, l10n.deletedMeanwhile);
    return false;
  }
  if (now == opened) return true;
  return showConfirmDialog(
    context,
    l10n.changedMeanwhile,
    confirmText: l10n.save,
  );
}
