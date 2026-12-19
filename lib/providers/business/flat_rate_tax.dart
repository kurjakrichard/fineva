import 'dart:math' show max, min;

import '../../data/data_export.dart';
import '../../utils/utils.dart';
import 'tax_year.dart';

/// The allowances (kedvezmények) that reduce the SZJA base, in the order
/// they are used (Szja tv.): the mothers' exemption first, the családi
/// kedvezmény last (what it leaves goes to the TB contribution).
enum TaxAllowance { mother, under25, personal, firstMarriage, family }

/// One quarter of flat-rate taxation (átalányadózás). Amounts in forints.
class FlatRateQuarter {
  const FlatRateQuarter({
    required this.quarter,
    required this.revenue,
    required this.income,
    required this.taxableIncome,
    required this.contributionBase,
    required this.szochoBase,
    required this.contributionMinimum,
    required this.szochoMinimum,
    required this.szja,
    required this.tb,
    required this.szocho,
    this.localTaxParts = const [],
    required this.chamberFee,
    required this.deadline,
    this.allowances = const {},
    this.familyCredit = 0,
    this.szochoCredit = 0,
  });

  /// 1-4.
  final int quarter;

  /// The paid net revenue of the quarter.
  final int revenue;

  /// Revenue minus the cost ratio.
  final int income;

  /// The costs counted: the cost ratio of the revenue ([revenue] -
  /// [income]).
  int get cost => revenue - income;

  /// The part of the income above the yearly tax-free income: the tax base
  /// (átalányadó alap).
  final int taxableIncome;
  int get taxFreeIncome => income - taxableIncome;

  /// The allowances used in the quarter, by kind (only the ones used).
  final Map<TaxAllowance, int> allowances;
  int get allowanceTotal => allowances.values.fold(0, (sum, a) => sum + a);

  /// The base of the SZJA: the tax base less the allowances.
  int get szjaBase => taxableIncome - allowanceTotal;

  /// TB contribution base (járulékalap): the taxable income cumulated
  /// from the year's start less the bases of the previous quarters, at
  /// least [contributionMinimum].
  final int contributionBase;
  final int szochoBase;

  /// The quarter's minimum bases: the monthly minimum for each month in
  /// main occupation (for the days of the business in the month it
  /// started), otherwise 0.
  final int contributionMinimum;
  final int szochoMinimum;

  /// The income doesn't reach the minimum: the contributions are due on
  /// the minimum.
  bool get contributionAtMinimum =>
      contributionMinimum > 0 && contributionBase == contributionMinimum;
  bool get szochoAtMinimum => szochoMinimum > 0 && szochoBase == szochoMinimum;

  final int szja;

  /// The TB contribution and the SZOCHO on their bases, before the
  /// allowances ([familyCredit], [szochoCredit]).
  final int tb;
  final int szocho;

  /// Családi járulékkedvezmény: the családi kedvezmény the SZJA base left,
  /// taken from the TB contribution.
  final int familyCredit;

  /// The SZOCHO allowance of megváltozott munkaképesség.
  final int szochoCredit;

  int get tbDue => tb - familyCredit;
  int get szochoDue => szocho - szochoCredit;

  /// The payments of the local business tax (helyi iparűzési adó, to the
  /// municipality) due in the quarter, each with its own deadline.
  final List<LocalTaxPart> localTaxParts;

  /// What they come to (a balance to get back is counted against the
  /// advance, not paid out).
  int get localTax =>
      max(0, localTaxParts.fold(0, (sum, part) => sum + part.amount));

  /// Kamarai hozzájárulás.
  final int chamberFee;

  /// When the quarter's taxes are due: the 12th of the next month.
  final DateTime deadline;

  int get total => szja + tbDue + szochoDue + localTax + chamberFee;
}

/// A tax to pay: its NAV tax code (adónem) and bank account, if it goes to
/// NAV; [deadline] if it isn't the quarter's.
typedef TaxPayment = ({TaxKind kind, int amount, DateTime? deadline});

/// A year's local business tax: by the band ([banded], sávos) or on the
/// revenue; its [base].
typedef LocalTaxOfYear = ({bool banded, int base, int tax});

/// A payment of the local business tax: the advance for [year], or the
/// balance of [year] (what its tax is more than the advances, less if
/// negative).
typedef LocalTaxPart = ({
  int year,
  bool advance,
  int amount,
  DateTime deadline,
});

enum TaxKind {
  szja('103', '10032000-06056353'),
  szocho('258', '10032000-06055912'),
  tb('406', '10032000-06055802'),
  localTax(null, null),
  chamberFee(null, '12100011-10639683');

  const TaxKind(this.code, this.account);

  /// NAV adónem kód.
  final String? code;

  /// The account to transfer it to; the municipality's for the local tax.
  final String? account;
}

/// Flat-rate taxation of [year] from the paid outgoing invoices, as the
/// "Átalányadózás" sheet of the income record workbooks calculates it:
/// revenue counts in the month it was paid (each payment of an invoice in
/// its own), the income is the revenue minus the cost ratio, the SZJA is
/// due on the income above half of the yearly minimum wage less the
/// allowances, the contributions on the same (cumulated), at least on the
/// minimum in the months of main occupation (the minimálbér, or the
/// garantált bérminimum for an activity needing a secondary-level
/// qualification; the workbook always takes the latter).
///
/// [months] (the year's twelve, see [TaxMonth.ofYear]) tell the occupation
/// and the allowances of each month. In the year the business started
/// ([Profile.businessStart]) the revenue limit and the local tax are for
/// its days, the minimums from its first day.
///
/// The local business tax ([localTaxOf]) is paid when due
/// ([Profile.localTaxMethod]): by the band once a year by 31 May (the
/// advance, the year before's tax, and the balance of the year before),
/// otherwise half of an advance on 15 March and 15 September and the
/// balance by 31 May. In its first year a business pays no advance; the
/// years before are calculated from their invoices (one without any, as
/// the year after it).
class FlatRateTax {
  FlatRateTax(
    List<Invoice> invoices,
    Profile profile,
    int year, {
    List<TaxMonth>? months,
  }) : taxYear = TaxYear.of(year),
       // The general ratio of the year (40% in 2025), 80 and 90 as set.
       costRatio = profile.costRatio >= 80
           ? profile.costRatio
           : TaxYear.of(year).generalCostRatio,
       qualifiedActivity = profile.qualifiedActivity,
       start = profile.businessStart,
       localTaxRate = profile.localTaxRate,
       localTaxMethod = profile.localTaxMethod,
       months = months ?? TaxMonth.ofYear(const [], year, profile) {
    final revenue = List.filled(12, 0);
    for (final invoice in invoices) {
      if (invoice.direction != InvoiceDirection.outgoing) continue;
      // Each payment in the month it came in; the other years' for their
      // local tax.
      for (final payment in invoice.payments) {
        final amount = invoice.netHuf(payment.amount);
        final paidIn = payment.date.year;
        _revenueOfYears[paidIn] = (_revenueOfYears[paidIn] ?? 0) + amount;
        if (paidIn == year) revenue[payment.date.month - 1] += amount;
      }
    }
    monthlyRevenue = revenue;
    _calculate();
  }

  /// The local business tax rate in basis points, and how its base is set.
  final int localTaxRate;
  final LocalTaxMethod localTaxMethod;

  /// The revenue of every year with payments.
  final Map<int, int> _revenueOfYears = {};

  final TaxYear taxYear;
  final int costRatio;
  final bool qualifiedActivity;

  /// The first day of the business, if it matters.
  final DateTime? start;

  /// The year's twelve months: occupation, allowances.
  final List<TaxMonth> months;

  /// The monthly minimum TB contribution base in main occupation (see
  /// [TaxYear.contributionMinimum]).
  int get monthlyContributionMinimum =>
      taxYear.contributionMinimum(qualified: qualifiedActivity);

  /// The monthly minimum SZOCHO base in main occupation.
  int get monthlySzochoMinimum =>
      taxYear.szochoMinimum(qualified: qualifiedActivity);

  /// Main occupation in a month of the business: the minimums apply.
  bool get anyMainOccupation =>
      months.any((m) => m.mainOccupation && activeDays(m.month) > 0);

  /// The year began without the business: it started in it (or later).
  bool get partYear {
    final start = this.start;
    return start != null && start.year >= taxYear.year;
  }

  int _daysOf(int month) => DateTime(taxYear.year, month + 1, 0).day;

  int get daysOfYear =>
      DateTime(taxYear.year + 1).difference(DateTime(taxYear.year)).inDays;

  /// The days of [month] (1-12) of the business: none before its start.
  int activeDays(int month) {
    final days = _daysOf(month);
    final start = this.start;
    if (!partYear) return days;
    if (start!.year > taxYear.year || month < start.month) return 0;
    return month == start.month ? days - start.day + 1 : days;
  }

  int get activeDaysOfYear {
    var days = 0;
    for (var m = 1; m <= 12; m++) {
      days += activeDays(m);
    }
    return days;
  }

  /// The minimum base [monthly] of [month] (1-12): in main occupation, a
  /// thirtieth a day of the business in the month it started.
  int _minimumOf(int monthly, int month) {
    if (!months[month - 1].mainOccupation) return 0;
    final days = activeDays(month);
    return days == _daysOf(month)
        ? monthly
        : (monthly * min(days, 30) / 30).round();
  }

  /// The part of [year] the business was carried on: 0 before its start,
  /// its days in the year it started, otherwise 1.
  double _partOf(int year) {
    final start = this.start;
    if (start == null || start.year < year) return 1;
    if (start.year > year) return 0;
    // In UTC: no daylight saving hour.
    final end = DateTime.utc(year + 1);
    final days = end.difference(DateTime.utc(year)).inDays;
    return end
            .difference(DateTime.utc(start.year, start.month, start.day))
            .inDays /
        days;
  }

  /// The yearly revenue a retailer (90% cost ratio) can have with the
  /// banded local tax, others 25 million (for a whole year).
  int get _bandedLimit => costRatio == 90 ? 120000000 : 25000000;

  /// The revenue of [year] for a whole year.
  double _yearlyRevenue(int year) =>
      (_revenueOfYears[year] ?? 0) / max(_partOf(year), 1 / 366);

  /// The local business tax of [year] (any year, from its invoices): by
  /// the band (2.5, 6 or 8.5 million by the yearly revenue up to 12, 18 or
  /// 25 million, a retailer's 8.5 million up to 120) if chosen and the
  /// revenue of the year and the one before isn't above the limit, for the
  /// days of the business in its first year; otherwise on the revenue (the
  /// deductions of the general method aren't known). None before the
  /// business started.
  ///
  /// An earlier year without any payment recorded isn't known (e.g. the
  /// app was used from a later one; not the year the business started): as
  /// the year after it, so its advance is that year's tax and there is no
  /// balance.
  LocalTaxOfYear localTaxOf(int year) {
    final part = _partOf(year);
    if (part == 0) return (banded: false, base: 0, tax: 0);
    final start = this.start;
    if (year < taxYear.year &&
        !_revenueOfYears.containsKey(year) &&
        (start == null || start.year < year)) {
      return localTaxOf(year + 1);
    }
    final revenue = _revenueOfYears[year] ?? 0;
    final yearly = _yearlyRevenue(year);
    final banded =
        localTaxMethod == LocalTaxMethod.banded &&
        yearly <= _bandedLimit &&
        (_partOf(year - 1) == 0 || _yearlyRevenue(year - 1) <= _bandedLimit);
    final base = banded
        ? ((yearly <= 12000000
                      ? 2500000
                      : yearly <= 18000000
                      ? 6000000
                      : 8500000) *
                  part)
              .round()
        : revenue;
    return (
      banded: banded,
      base: base,
      tax: TaxYear.percent(base, localTaxRate),
    );
  }

  /// The local business tax of this year.
  LocalTaxOfYear get localTaxOfYear => localTaxOf(taxYear.year);

  /// The business was carried on in the year (some of it).
  bool get carriedOn => _partOf(taxYear.year) > 0;

  /// The local tax payments due in this year (see the class).
  List<LocalTaxPart> _localTaxParts() {
    final year = taxYear.year;
    int tax(int year) => localTaxOf(year).tax;
    bool carried(int year) => _partOf(year) > 0;
    final parts = <LocalTaxPart>[];
    void add(
      int of, {
      required bool advance,
      required int amount,
      required int month,
      required int day,
    }) {
      if (amount == 0) return;
      parts.add((
        year: of,
        advance: advance,
        amount: amount,
        deadline: workday(DateTime(year, month, day)),
      ));
    }

    if (localTaxMethod == LocalTaxMethod.banded) {
      // The advance of a year: the tax of the one before (none in the
      // first one).
      int advance(int year) =>
          carried(year) && carried(year - 1) ? tax(year - 1) : 0;
      add(year, advance: true, amount: advance(year), month: 5, day: 31);
      if (carried(year - 1)) {
        add(
          year - 1,
          advance: false,
          amount: tax(year - 1) - advance(year - 1),
          month: 5,
          day: 31,
        );
      }
    } else {
      // The advances from July to June: halves of the tax of the year
      // before, in September and March.
      int september(int year) => carried(year - 1) ? tax(year - 1) ~/ 2 : 0;
      int march(int year) =>
          carried(year - 2) ? tax(year - 2) - tax(year - 2) ~/ 2 : 0;
      add(year, advance: true, amount: march(year), month: 3, day: 15);
      if (carried(year - 1)) {
        add(
          year - 1,
          advance: false,
          amount: tax(year - 1) - march(year - 1) - september(year - 1),
          month: 5,
          day: 31,
        );
      }
      add(year, advance: true, amount: september(year), month: 9, day: 15);
    }
    return parts;
  }

  /// The paid net revenue of each month.
  late final List<int> monthlyRevenue;
  late final List<FlatRateQuarter> quarters;

  int get revenue => monthlyRevenue.fold(0, (sum, r) => sum + r);

  /// The yearly limit; for the days of the business in the year it
  /// started.
  int get revenueLimit => partYear
      ? (taxYear.flatRateRevenueLimit * activeDaysOfYear / daysOfYear).round()
      : taxYear.flatRateRevenueLimit;
  bool get overLimit => revenue > revenueLimit;

  /// The revenue up to which no SZJA is due.
  int get taxFreeRevenue =>
      (taxYear.taxFreeIncome * 100 / (100 - costRatio)).round();

  int get total => quarters.fold(0, (sum, q) => sum + q.total);

  void _calculate() {
    final year = taxYear.year;
    final taxFree = taxYear.taxFreeIncome;
    // Each local tax payment in the quarter of its day.
    final localTaxParts = _localTaxParts();
    final firstQuarter = partYear
        ? (start!.year > year ? 0 : (start!.month - 1) ~/ 3 + 1)
        : 1;

    // The taxable income of each month (above the tax-free income).
    final monthlyTaxable = List.filled(12, 0.0);
    var income = 0.0;
    var taxableSoFar = 0.0;
    for (var m = 0; m < 12; m++) {
      income += monthlyRevenue[m] * (100 - costRatio) / 100;
      final taxable = max(0.0, income - taxFree);
      monthlyTaxable[m] = taxable - taxableSoFar;
      taxableSoFar = taxable;
    }

    var cumulativeIncome = 0.0;
    var taxableBefore = 0.0; // up to the previous quarter
    var contributionBefore = 0; // the bases of the previous quarters
    var szochoBefore = 0;
    // The allowances not used yet go on to the next quarters.
    final unused = {for (final kind in TaxAllowance.values) kind: 0};
    quarters = [
      for (var q = 1; q <= 4; q++)
        () {
          final quarterMonths = [for (var m = q * 3 - 2; m <= q * 3; m++) m];
          var quarterRevenue = 0;
          var quarterIncome = 0.0;
          var minBase = 0;
          var minSzochoBase = 0;
          for (final m in quarterMonths) {
            quarterRevenue += monthlyRevenue[m - 1];
            quarterIncome += monthlyRevenue[m - 1] * (100 - costRatio) / 100;
            minBase += _minimumOf(monthlyContributionMinimum, m);
            minSzochoBase += _minimumOf(monthlySzochoMinimum, m);
          }
          cumulativeIncome += quarterIncome;
          final cumulativeTaxable = max(0.0, cumulativeIncome - taxFree);
          final taxable = cumulativeTaxable - taxableBefore;
          taxableBefore = cumulativeTaxable;
          final taxableIncome = taxable.round();
          final income = quarterIncome.round();

          final contributionBase = max(
            minBase,
            max(0, cumulativeTaxable.round() - contributionBefore),
          );
          contributionBefore += contributionBase;
          final szochoBase = max(
            minSzochoBase,
            max(0, cumulativeTaxable.round() - szochoBefore),
          );
          szochoBefore += szochoBase;

          // The allowances, in their order, up to the tax base.
          var rest = taxableIncome;
          final allowances = <TaxAllowance, int>{};
          void use(TaxAllowance kind, int amount) {
            final used = min(amount, rest);
            if (used <= 0) return;
            allowances[kind] = used;
            rest -= used;
          }

          // The mothers' exemption: the taxable income of their months, from
          // 2027 up to a limit a month (what is left goes on).
          var mothers = 0.0;
          for (final m in quarterMonths) {
            if (!months[m - 1].mother) continue;
            mothers += monthlyTaxable[m - 1];
            unused[TaxAllowance.mother] =
                unused[TaxAllowance.mother]! + (taxYear.motherLimit ?? 0);
          }
          final motherLimit = taxYear.motherLimit == null
              ? mothers.round()
              : min(mothers.round(), unused[TaxAllowance.mother]!);
          use(TaxAllowance.mother, motherLimit);
          if (taxYear.motherLimit != null) {
            unused[TaxAllowance.mother] =
                unused[TaxAllowance.mother]! -
                (allowances[TaxAllowance.mother] ?? 0);
          }
          for (final m in quarterMonths) {
            final month = months[m - 1];
            unused[TaxAllowance.under25] =
                unused[TaxAllowance.under25]! +
                (month.under25 ? taxYear.under25Limit : 0);
            unused[TaxAllowance.personal] =
                unused[TaxAllowance.personal]! +
                (month.severelyDisabled ? taxYear.personalAllowance : 0);
            unused[TaxAllowance.firstMarriage] =
                unused[TaxAllowance.firstMarriage]! +
                (month.firstMarriage ? TaxYear.firstMarriageAllowance : 0);
            unused[TaxAllowance.family] =
                unused[TaxAllowance.family]! +
                taxYear.familyAllowance(month.children, m);
          }
          for (final kind in TaxAllowance.values.skip(1)) {
            use(kind, unused[kind]!);
            unused[kind] = unused[kind]! - (allowances[kind] ?? 0);
          }
          final allowanceTotal = allowances.values.fold(0, (s, a) => s + a);

          // What the családi kedvezmény left goes to the TB contribution on
          // the taxable income (on the minimum: on the tax-free income too).
          final tb = TaxYear.percent(contributionBase, TaxYear.tbRate);
          final creditBase = min(
            contributionBase,
            taxableIncome +
                (contributionBase == minBase ? income - taxableIncome : 0),
          );
          final familyCredit = min(
            min(tb, TaxYear.percent(creditBase, TaxYear.tbRate)),
            TaxYear.percent(unused[TaxAllowance.family]!, TaxYear.szjaRate),
          );
          unused[TaxAllowance.family] = max(
            0,
            unused[TaxAllowance.family]! -
                (familyCredit * 10000 / TaxYear.szjaRate).round(),
          );

          // Megváltozott munkaképesség: no SZOCHO on up to twice the
          // minimálbér a month.
          var capacityBase = 0;
          for (final m in quarterMonths) {
            if (months[m - 1].reducedCapacity) {
              capacityBase += taxYear.reducedCapacityLimit;
            }
          }
          final szocho = TaxYear.percent(szochoBase, TaxYear.szochoRate);
          final szochoCredit = min(
            szocho,
            TaxYear.percent(min(szochoBase, capacityBase), TaxYear.szochoRate),
          );

          return FlatRateQuarter(
            quarter: q,
            revenue: quarterRevenue,
            income: income,
            taxableIncome: taxableIncome,
            allowances: allowances,
            contributionBase: contributionBase,
            szochoBase: szochoBase,
            contributionMinimum: minBase,
            szochoMinimum: minSzochoBase,
            szja: TaxYear.percent(taxable - allowanceTotal, TaxYear.szjaRate),
            tb: tb,
            familyCredit: familyCredit,
            szocho: szocho,
            szochoCredit: szochoCredit,
            localTaxParts: [
              for (final part in localTaxParts)
                if ((part.deadline.month - 1) ~/ 3 + 1 == q) part,
            ],
            chamberFee: q == firstQuarter ? taxYear.chamberFee : 0,
            deadline: workday(DateTime(year, q * 3 + 1, 12)),
          );
        }(),
    ];
  }

  /// What to pay for [quarter] (1-4).
  List<TaxPayment> payments(int quarter) {
    final q = quarters[quarter - 1];
    return [
      (kind: TaxKind.szja, amount: q.szja, deadline: null),
      (kind: TaxKind.szocho, amount: q.szochoDue, deadline: null),
      (kind: TaxKind.tb, amount: q.tbDue, deadline: null),
      if (q.localTax > 0)
        (
          kind: TaxKind.localTax,
          amount: q.localTax,
          deadline: q.localTaxParts.first.deadline,
        ),
      if (q.chamberFee > 0)
        (kind: TaxKind.chamberFee, amount: q.chamberFee, deadline: null),
    ];
  }
}
