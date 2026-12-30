import 'package:equatable/equatable.dart';

import '../../utils/utils.dart';
import 'db_model.dart';
import 'entry.dart';

/// A user: name, address and tax identifiers, and what they chose in the
/// onboarding: personal or sole proprietor finances, and the sole
/// proprietor's taxation. Every user has their own accounts and categories
/// (and so entries). None until the first onboarding is finished.
///
/// The business fields (and [taxNumber]) are kept for a personal profile
/// too, so switching back to sole proprietor restores them.
class Profile extends Equatable implements DbModel {
  const Profile({
    this.id,
    this.name = '',
    this.address = '',
    this.taxId = '',
    this.taxNumber = '',
    this.userType = UserType.personal,
    this.taxRegime = TaxRegime.flatRate,
    this.vatStatus = VatStatus.exempt,
    this.euReporting = false,
    this.euVatNumber = '',
    this.vatPeriod = VatPeriod.quarterly,
    this.costRatio = 45,
    this.mainOccupation = true,
    this.qualifiedActivity = true,
    this.mainCurrency = Currency.huf,
    this.rateSource = RateSource.mnb,
    this.rateSourceReported = false,
    this.businessStart,
    this.localTaxRate = 200,
    this.localTaxMethod = LocalTaxMethod.banded,
  });

  /// The cost ratios (költséghányad) of flat-rate taxation in percent:
  /// general, the activities the law lists, retail.
  static const List<int> costRatios = [45, 80, 90];

  static const String table = 'profiles';

  /// Null until saved.
  @override
  final String? id;

  /// The user's name. Empty only in a profile saved before schema 3.
  final String name;

  /// Postal address in one line: "1234 Budapest, Fő utca 1."
  final String address;

  /// Tax identification number of a private person (adóazonosító jel): 10
  /// digits, see [parseTaxId]. Empty if not given.
  final String taxId;

  /// Tax number of a sole proprietor (adószám) as 12345678-1-12, see
  /// [parseTaxNumber]. Empty if not given.
  final String taxNumber;

  final UserType userType;
  final TaxRegime taxRegime;
  final VatStatus vatStatus;

  /// Has an EU VAT number and files the recapitulative statement of
  /// intra-EU transactions (közösségi adószám, összesítő nyilatkozat).
  final bool euReporting;

  /// The EU VAT number (közösségi adószám) as HU12345678, see
  /// [parseEuVatNumber]. Required for [euReporting], empty otherwise.
  final String euVatNumber;

  /// How often the VAT return is filed, if [VatStatus.registered].
  final VatPeriod vatPeriod;

  /// The cost ratio of flat-rate taxation in percent, one of [costRatios].
  final int costRatio;

  /// Főfoglalkozású: no employment of at least 36 hours a week beside the
  /// business, so the minimum contribution bases apply (flat-rate tax).
  final bool mainOccupation;

  /// The activity needs at least a secondary-level qualification (legalább
  /// középfokú iskolai végzettség vagy szakképzettség): the minimum
  /// contribution base is the garantált bérminimum, not the minimálbér
  /// (since schema 18; true before it, as the calculation was then).
  final bool qualifiedActivity;

  /// The currency the dashboard and the statistics show everything in,
  /// converted at [rateSource]'s rates. Always HUF for a sole proprietor
  /// (the taxes are in forints); a personal user chooses it.
  final Currency mainCurrency;

  /// Where the rates for [mainCurrency] come from; manual rates are used
  /// with any source, on their own day before a downloaded one. For a sole
  /// proprietor see [rateSourceInUse].
  final RateSource rateSource;

  /// A sole proprietor's choice of the MNB's or the ECB's rate is reported
  /// to NAV (since schema 16); without it (the law's default) the rate of
  /// their own credit institution is typed in.
  final bool rateSourceReported;

  /// The first day of the business (or of its flat-rate taxation, e.g.
  /// after KATA), if it matters: in its year the revenue limit, the
  /// minimum contributions and the local tax count from it (since schema
  /// 19).
  final DateTime? businessStart;

  /// The local business tax rate of the municipality in basis points (200
  /// is 2%, the most), and how its base is set (since schema 20).
  final int localTaxRate;
  final LocalTaxMethod localTaxMethod;

  /// The rates used: [rateSource], but for a sole proprietor only if
  /// [rateSourceReported], otherwise their own bank's typed in (manual).
  /// The choice is for a whole year.
  RateSource get rateSourceInUse =>
      isSoleProprietor && !rateSourceReported ? RateSource.manual : rateSource;

  bool get isSoleProprietor => userType == UserType.soleProprietor;

  /// Keeps only invoices: a flat-rate, VAT exempt sole proprietor (the
  /// revenue record and the taxes come from the outgoing invoices). No
  /// accounts, entries or balances: their menu is the invoices, the
  /// revenue record and the flat-rate tax, a paid invoice isn't booked.
  /// (One who wants accounts makes a personal user.)
  bool get invoicesOnly =>
      isSoleProprietor &&
      taxRegime == TaxRegime.flatRate &&
      vatStatus == VatStatus.exempt;

  /// The record their taxation requires has only the revenues (bevételi
  /// nyilvántartás: flat-rate, KATA), not the costs too.
  bool get recordsRevenueOnly =>
      isSoleProprietor && taxRegime != TaxRegime.itemized;

  /// Whether the VAT of the purchases can be deducted: only by a VAT
  /// registered one; for an exempt one it is part of the cost.
  bool get deductsVat => vatStatus == VatStatus.registered;

  /// Has VAT to count: VAT registered, or EU reporting (reverse charge).
  bool get hasVat => vatStatus == VatStatus.registered || euReporting;

  /// Has the taxation page: a sole proprietor's itemized or flat-rate taxes
  /// and VAT (an [invoicesOnly] user has their own page of it; KATA without
  /// VAT has only a revenue limit, on the revenue record).
  bool get hasTaxation =>
      isSoleProprietor &&
      !invoicesOnly &&
      (taxRegime != TaxRegime.kata || hasVat);

  /// Can record incoming invoices: with a revenue record only for the VAT
  /// (the costs of the flat-rate tax are a ratio of the revenue).
  bool get incomingInvoices => !recordsRevenueOnly || hasVat;

  /// Everything the onboarding requires is there: a name, and for a sole
  /// proprietor a valid tax number (and EU VAT number for EU reporting).
  /// Users saved by older versions may lack them.
  bool get isComplete =>
      name.isNotEmpty &&
      (!isSoleProprietor ||
          (parseTaxNumber(taxNumber) != null &&
              (!euReporting || parseEuVatNumber(euVatNumber) != null)));

  factory Profile.fromMap(Map<String, Object?> map) => Profile(
    id: map['id'] as String,
    name: map['name'] as String,
    address: map['address'] as String,
    taxId: map['tax_id'] as String,
    taxNumber: map['tax_number'] as String,
    userType: UserType.values.byName(map['user_type'] as String),
    taxRegime: TaxRegime.values.byName(map['tax_regime'] as String),
    vatStatus: VatStatus.values.byName(map['vat_status'] as String),
    euReporting: map['eu_reporting'] == 1,
    euVatNumber: map['eu_vat_number'] as String,
    vatPeriod: VatPeriod.values.byName(map['vat_period'] as String),
    costRatio: map['cost_ratio'] as int,
    mainOccupation: map['main_occupation'] == 1,
    qualifiedActivity: map['qualified_activity'] == 1,
    mainCurrency: Currency.fromCode(map['main_currency'] as String),
    rateSource: RateSource.values.byName(map['rate_source'] as String),
    rateSourceReported: map['rate_source_reported'] == 1,
    businessStart: switch (map['business_start']) {
      final String day => DateTime.parse(day),
      _ => null,
    },
    localTaxRate: map['local_tax_rate'] as int,
    localTaxMethod: LocalTaxMethod.values.byName(
      map['local_tax_method'] as String,
    ),
  );

  @override
  Map<String, Object?> toMap() => {
    'name': name,
    'address': address,
    'tax_id': taxId,
    'tax_number': taxNumber,
    'user_type': userType.name,
    'tax_regime': taxRegime.name,
    'vat_status': vatStatus.name,
    'eu_reporting': euReporting ? 1 : 0,
    'eu_vat_number': euVatNumber,
    'vat_period': vatPeriod.name,
    'cost_ratio': costRatio,
    'main_occupation': mainOccupation ? 1 : 0,
    'qualified_activity': qualifiedActivity ? 1 : 0,
    'main_currency': mainCurrency.code,
    'rate_source': rateSource.name,
    'rate_source_reported': rateSourceReported ? 1 : 0,
    'business_start': switch (businessStart) {
      final day? => Entry.dateText(day),
      null => null,
    },
    'local_tax_rate': localTaxRate,
    'local_tax_method': localTaxMethod.name,
  };

  /// With [taxNumber] typed in. With EU reporting the EU VAT number
  /// follows it (offered: [euVatNumberOf]) while it is empty or the one
  /// the tax number before gave; one typed in otherwise stays.
  Profile withTaxNumber(String taxNumber) {
    final follows =
        euVatNumber.isEmpty || euVatNumber == euVatNumberOf(this.taxNumber);
    return copyWith(
      taxNumber: taxNumber,
      euVatNumber: euReporting && follows
          ? euVatNumberOf(taxNumber) ?? ''
          : null,
    );
  }

  Profile copyWith({
    String? name,
    String? address,
    String? taxId,
    String? taxNumber,
    UserType? userType,
    TaxRegime? taxRegime,
    VatStatus? vatStatus,
    bool? euReporting,
    String? euVatNumber,
    VatPeriod? vatPeriod,
    int? costRatio,
    bool? mainOccupation,
    bool? qualifiedActivity,
    Currency? mainCurrency,
    RateSource? rateSource,
    bool? rateSourceReported,
    DateTime? Function()? businessStart,
    int? localTaxRate,
    LocalTaxMethod? localTaxMethod,
  }) => Profile(
    id: id,
    name: name ?? this.name,
    address: address ?? this.address,
    taxId: taxId ?? this.taxId,
    taxNumber: taxNumber ?? this.taxNumber,
    userType: userType ?? this.userType,
    taxRegime: taxRegime ?? this.taxRegime,
    vatStatus: vatStatus ?? this.vatStatus,
    euReporting: euReporting ?? this.euReporting,
    euVatNumber: euVatNumber ?? this.euVatNumber,
    vatPeriod: vatPeriod ?? this.vatPeriod,
    costRatio: costRatio ?? this.costRatio,
    mainOccupation: mainOccupation ?? this.mainOccupation,
    qualifiedActivity: qualifiedActivity ?? this.qualifiedActivity,
    mainCurrency: mainCurrency ?? this.mainCurrency,
    rateSource: rateSource ?? this.rateSource,
    rateSourceReported: rateSourceReported ?? this.rateSourceReported,
    businessStart: businessStart == null ? this.businessStart : businessStart(),
    localTaxRate: localTaxRate ?? this.localTaxRate,
    localTaxMethod: localTaxMethod ?? this.localTaxMethod,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    address,
    taxId,
    taxNumber,
    userType,
    taxRegime,
    vatStatus,
    euReporting,
    euVatNumber,
    vatPeriod,
    costRatio,
    mainOccupation,
    qualifiedActivity,
    mainCurrency,
    rateSource,
    rateSourceReported,
    businessStart,
    localTaxRate,
    localTaxMethod,
  ];
}
