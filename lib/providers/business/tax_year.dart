import 'dart:math' show min;

/// The legal amounts of a tax year that the sole proprietor calculations
/// use. Rates are in basis points (1/100 of a percent): 1850 is 18.5%.
class TaxYear {
  const TaxYear({
    required this.year,
    required this.minimumWage,
    required this.guaranteedMinimumWage,
    required this.under25Limit,
    required this.familyAllowances,
    this.familyAllowancesFromJuly,
    this.generalCostRatio = 45,
    this.chamberFee = 5000,
    this.motherLimit,
    this.provisional = false,
  });

  final int year;

  /// Minimálbér, monthly.
  final int minimumWage;

  /// Garantált bérminimum, monthly: the minimum contribution base in main
  /// occupation if the activity needs a secondary-level qualification.
  final int guaranteedMinimumWage;

  /// The monthly limit of the under 25s' allowance (25 év alattiak
  /// kedvezménye): the average gross earnings of July of the year before.
  final int under25Limit;

  /// The monthly családi kedvezmény (tax base allowance) for each child
  /// with one, two, three or more children.
  final List<int> familyAllowances;

  /// The same from July if it changed then (2025).
  final List<int>? familyAllowancesFromJuly;

  /// Első házasok kedvezménye, a month.
  static const int firstMarriageAllowance = 33335;

  /// The general cost ratio of flat-rate taxation in percent (the profile's
  /// 45 means it; 80 and 90 stay).
  final int generalCostRatio;

  /// Chamber fee (kamarai hozzájárulás) of the year, paid in the first
  /// quarter; none from 2027.
  final int chamberFee;

  /// The monthly limit of the income the mothers' exemption covers; none
  /// before 2027.
  final int? motherLimit;

  /// The amounts follow decisions not yet published (Magyar Közlöny):
  /// to be checked.
  final bool provisional;

  static const int szjaRate = 1500;
  static const int tbRate = 1850;
  static const int szochoRate = 1300;

  /// Local business tax (helyi iparűzési adó); the municipality may set
  /// less.
  static const int localTaxRate = 200;

  /// KATA: the yearly revenue limit and the monthly tax.
  static const int kataRevenueLimit = 18000000;
  static const int kataMonthlyTax = 50000;

  static const List<TaxYear> known = [
    TaxYear(
      year: 2025,
      minimumWage: 290800,
      guaranteedMinimumWage: 348800,
      under25Limit: 656785,
      familyAllowances: [66670, 133330, 220000],
      familyAllowancesFromJuly: [100000, 200000, 330000],
      generalCostRatio: 40,
    ),
    TaxYear(
      year: 2026,
      minimumWage: 322800,
      guaranteedMinimumWage: 373200,
      under25Limit: 715765,
      familyAllowances: [133340, 266660, 440000],
    ),
    // After the minimum wage agreement (19 November 2026) and the tax
    // package adopted on 24 November 2026, not yet published: the
    // allowances become tax credits (20 000, 40 000, 66 000 Ft a child:
    // their tax base here), the mothers' exemption up to 1 million a month,
    // no chamber fee; the general cost ratio stays 45%.
    TaxYear(
      year: 2027,
      minimumWage: 347000,
      guaranteedMinimumWage: 396000,
      under25Limit: 745500,
      familyAllowances: [133333, 266667, 440000],
      chamberFee: 0,
      motherLimit: 1000000,
      provisional: true,
    ),
  ];

  /// The amounts of [year]; the latest known year's after it, the first
  /// one's before.
  static TaxYear of(int year) {
    TaxYear? result;
    for (final known in TaxYear.known) {
      if (known.year <= year) result = known;
    }
    final found = result ?? TaxYear.known.first;
    return found.year == year
        ? found
        : TaxYear(
            year: year,
            minimumWage: found.minimumWage,
            guaranteedMinimumWage: found.guaranteedMinimumWage,
            under25Limit: found.under25Limit,
            // The latest.
            familyAllowances:
                found.familyAllowancesFromJuly ?? found.familyAllowances,
            generalCostRatio: found.generalCostRatio,
            chamberFee: found.chamberFee,
            motherLimit: found.motherLimit,
          );
  }

  /// True if the amounts were set for [year], not taken from another year.
  bool get isKnown => known.any((k) => k.year == year);

  /// The tax-free income of a flat-rate sole proprietor: half of the
  /// yearly minimum wage.
  int get taxFreeIncome => minimumWage * 12 ~/ 2;

  /// The yearly revenue limit of flat-rate taxation: ten times the yearly
  /// minimum wage.
  int get flatRateRevenueLimit => minimumWage * 12 * 10;

  /// The monthly minimum TB contribution base (járulékalap) of a sole
  /// proprietor in main occupation: the garantált bérminimum if the
  /// activity needs a secondary-level qualification ([qualified]), the
  /// minimálbér otherwise.
  int contributionMinimum({required bool qualified}) =>
      qualified ? guaranteedMinimumWage : minimumWage;

  /// The monthly minimum SZOCHO base in main occupation: from 2026 the same
  /// as [contributionMinimum], before it 112.5% of the minimálbér.
  int szochoMinimum({required bool qualified}) => year >= 2026
      ? contributionMinimum(qualified: qualified)
      : (minimumWage * 1.125).round();

  /// The családi kedvezmény of [month] (1-12) with [children]: each
  /// child's.
  int familyAllowance(int children, int month) {
    if (children <= 0) return 0;
    final amounts = month >= 7
        ? familyAllowancesFromJuly ?? familyAllowances
        : familyAllowances;
    return children * amounts[min(children, 3) - 1];
  }

  /// Személyi kedvezmény (súlyos fogyatékosság), a month: a third of the
  /// minimálbér.
  int get personalAllowance => (minimumWage / 3).round();

  /// The SZOCHO allowance of megváltozott munkaképesség is the SZOCHO on
  /// at most this base a month: twice the minimálbér.
  int get reducedCapacityLimit => 2 * minimumWage;

  /// [amount] times [rate] (in basis points), rounded to a forint.
  static int percent(num amount, int rate) => (amount * rate / 10000).round();
}

/// [date], or the next Monday if it is on a weekend. (Public holidays are
/// not known.)
DateTime workday(DateTime date) => switch (date.weekday) {
  DateTime.saturday => date.add(const Duration(days: 2)),
  DateTime.sunday => date.add(const Duration(days: 1)),
  _ => date,
};
