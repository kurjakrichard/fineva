import 'package:fineva/data/data_export.dart';
import 'package:fineva/providers/providers.dart';
import 'package:fineva/utils/utils.dart';
import 'package:flutter_test/flutter_test.dart';

Invoice _invoice({
  InvoiceDirection direction = InvoiceDirection.outgoing,
  required int net,
  VatCode code = VatCode.aam,
  int? vat,
  DateTime? fulfillment,
  DateTime? paid,
  int? paidAmount,
  int deductible = 100,
}) {
  final date = fulfillment ?? DateTime(2026, 1, 10);
  final vatAmount = vat ?? Invoice.vatOf(net, code);
  return Invoice(
    direction: direction,
    issueDate: date,
    fulfillmentDate: date,
    netAmount: net,
    vatCode: code,
    vatAmount: vatAmount,
    vatDeductible: deductible,
    payments: [
      if (paid != null)
        InvoicePayment(date: paid, amount: paidAmount ?? net + vatAmount),
    ],
  );
}

void main() {
  group('Invoice', () {
    test('forint amounts of a foreign currency invoice', () {
      final invoice = Invoice(
        direction: InvoiceDirection.outgoing,
        issueDate: DateTime(2026),
        fulfillmentDate: DateTime(2026),
        currency: Currency.eur,
        exchangeRate: 3897300, // 389.73 HUF/EUR
        netAmount: 10000, // 100.00 EUR
        vatCode: VatCode.eufad37,
      );
      expect(invoice.huf(invoice.netAmount), 38973);
    });

    test('the net part of a partial payment', () {
      final invoice = _invoice(
        net: 100000,
        code: VatCode.vat27,
        paid: DateTime(2026, 2),
        paidAmount: 63500,
      );
      expect(invoice.gross, 127000);
      expect(invoice.openAmount, 63500);
      expect(invoice.paidNetHuf, 50000);
    });

    test('the VAT date of the workbooks: paid within 45 days, or +45', () {
      final fulfilled = DateTime(2026, 3, 20);
      DateTime vatDate(DateTime? paid, [InvoiceDirection? direction]) =>
          Invoice.vatDateOf(
            direction ?? InvoiceDirection.outgoing,
            fulfilled,
            paid,
          );
      // Open: the fulfillment + 45 days.
      expect(vatDate(null), DateTime(2026, 5, 4));
      // Paid in time: the payment date (on the 45th day too, and before).
      expect(vatDate(DateTime(2026, 4, 2)), DateTime(2026, 4, 2));
      expect(vatDate(DateTime(2026, 5, 4)), DateTime(2026, 5, 4));
      expect(vatDate(DateTime(2026, 3, 1)), DateTime(2026, 3, 1));
      // Paid later: the fulfillment + 45 days.
      expect(vatDate(DateTime(2026, 5, 5)), DateTime(2026, 5, 4));
      // A cost: the fulfillment date.
      expect(
        vatDate(DateTime(2026, 4, 2), InvoiceDirection.incoming),
        fulfilled,
      );
    });

    test('the VAT codes of a direction and a partner location', () {
      expect(VatCode.available(InvoiceDirection.outgoing, PartnerLocation.eu), [
        VatCode.kbaet,
        VatCode.eufad37,
        VatCode.eufade,
        VatCode.eue,
      ]);
      expect(
        VatCode.available(
          InvoiceDirection.incoming,
          PartnerLocation.thirdCountry,
        ),
        [VatCode.ho, VatCode.importServices, VatCode.importGoods],
      );
      expect(
        VatCode.available(InvoiceDirection.outgoing, PartnerLocation.domestic),
        contains(VatCode.aam),
      );
    });
  });

  group('FlatRateTax', () {
    const profile = Profile(userType: UserType.soleProprietor);

    test('without revenue: the minimum contributions, as in the workbook', () {
      final tax = FlatRateTax(const [], profile, 2026);
      final q1 = tax.quarters.first;
      expect(q1.szja, 0);
      expect(q1.contributionBase, 1119600);
      expect(q1.tb, 207126);
      expect(q1.szocho, 145548);
      // The local tax once a year, by 31 May (not a quarter each quarter
      // as in the workbook): the year's total is the same.
      expect(q1.localTax, 0);
      expect(q1.chamberFee, 5000);
      expect(q1.total, 357674);
      expect(tax.quarters[1].localTax, 50000);
      expect(tax.quarters[1].total, 402674);
      expect(tax.total, 1465696);
      expect(tax.revenueLimit, 38736000);
      expect(tax.taxFreeRevenue, 3521455);
    });

    test('without a secondary-level qualification the minimum is the '
        'minimálbér', () {
      final tax = FlatRateTax(
        const [],
        profile.copyWith(qualifiedActivity: false),
        2026,
      );
      final q1 = tax.quarters.first;
      expect(tax.monthlyContributionMinimum, 322800);
      expect(tax.monthlySzochoMinimum, 322800);
      expect(q1.contributionBase, 968400);
      expect(q1.szochoBase, 968400);
      expect(q1.contributionAtMinimum, isTrue);
      expect(q1.tb, 179154);
      expect(q1.szocho, 125892);
    });

    test('before 2026 the SZOCHO minimum was 112.5% of the minimálbér', () {
      final tax = FlatRateTax(const [], profile, 2025);
      expect(tax.monthlyContributionMinimum, 348800);
      expect(tax.monthlySzochoMinimum, 327150);
      expect(tax.quarters.first.contributionBase, 1046400);
      expect(tax.quarters.first.szochoBase, 981450);
    });

    test('not in main occupation there is no minimum', () {
      final tax = FlatRateTax(
        const [],
        profile.copyWith(mainOccupation: false),
        2026,
      );
      expect(tax.quarters.first.tb, 0);
      expect(tax.quarters.first.szocho, 0);
      expect(tax.anyMainOccupation, isFalse);
      expect(tax.quarters.first.contributionAtMinimum, isFalse);
    });

    test('the SZJA is due above the tax-free income, cumulated', () {
      final tax = FlatRateTax(
        [
          for (final month in [1, 4, 7, 10])
            _invoice(net: 2000000, paid: DateTime(2026, month, 15)),
          // Not paid, or paid in another year: no revenue.
          _invoice(net: 999999),
          _invoice(net: 999999, paid: DateTime(2025, 12, 31)),
          // A cost is no revenue.
          _invoice(
            direction: InvoiceDirection.incoming,
            net: 999999,
            paid: DateTime(2026, 1, 20),
          ),
        ],
        profile,
        2026,
      );
      expect(tax.revenue, 8000000);
      expect(tax.quarters.map((q) => q.income), [
        1100000,
        1100000,
        1100000,
        1100000,
      ]);
      // 1 936 800 is tax free.
      expect(tax.quarters.map((q) => q.taxableIncome), [
        0,
        263200,
        1100000,
        1100000,
      ]);
      expect(tax.quarters.map((q) => q.szja), [0, 39480, 165000, 165000]);
      // The cumulated base stays under the minimums paid.
      expect(tax.quarters.map((q) => q.tb), [207126, 207126, 207126, 207126]);
    });

    test('a contribution base above the minimum', () {
      final tax = FlatRateTax(
        [_invoice(net: 6000000, paid: DateTime(2026, 1, 15))],
        profile,
        2026,
      );
      final q1 = tax.quarters.first;
      expect(q1.taxableIncome, 1363200);
      expect(q1.szja, 204480);
      expect(q1.contributionBase, 1363200);
      expect(q1.contributionAtMinimum, isFalse);
      expect(q1.tb, 252192);
      expect(q1.szocho, 177216);
      expect(q1.total, 638888);
      // Nothing more to cumulate: the minimum again.
      expect(tax.quarters[1].contributionBase, 1119600);
      expect(tax.quarters[1].contributionAtMinimum, isTrue);
    });

    test('the local tax band and the revenue limit', () {
      final tax = FlatRateTax(
        [_invoice(net: 40000000, paid: DateTime(2026, 3, 1))],
        profile,
        2026,
      );
      expect(tax.overLimit, isTrue);
      // Above 25 million: not by the band, 2% of the revenue.
      expect(tax.localTaxOfYear, (banded: false, base: 40000000, tax: 800000));
      // Last year has no invoices: as this one, so this year's advance is
      // this year's tax, no balance (31 May is a Sunday).
      expect(tax.quarters[1].localTaxParts, [
        (
          year: 2026,
          advance: true,
          amount: 800000,
          deadline: DateTime(2026, 6),
        ),
      ]);
      // Next year (no invoices yet, not by the band after a year above the
      // limit): the advance is this year's tax.
      final next = FlatRateTax(
        [_invoice(net: 40000000, paid: DateTime(2026, 3, 1))],
        profile,
        2027,
      );
      expect(next.localTaxOfYear, (banded: false, base: 0, tax: 0));
      expect(next.quarters[1].localTaxParts, [
        (
          year: 2027,
          advance: true,
          amount: 800000,
          deadline: DateTime(2027, 5, 31),
        ),
      ]);
    });

    test('the local tax by the band: the yearly revenue, the rate, a '
        "retailer's band", () {
      LocalTaxOfYear local(int net, {int costRatio = 45, int rate = 200}) =>
          FlatRateTax(
            [_invoice(net: net, paid: DateTime(2026, 3, 1))],
            profile.copyWith(costRatio: costRatio, localTaxRate: rate),
            2026,
          ).localTaxOfYear;
      expect(local(12000000), (banded: true, base: 2500000, tax: 50000));
      expect(local(12000001), (banded: true, base: 6000000, tax: 120000));
      expect(local(25000000), (banded: true, base: 8500000, tax: 170000));
      expect(local(25000001).banded, isFalse);
      // A retailer up to 120 million.
      expect(local(100000000, costRatio: 90), (
        banded: true,
        base: 8500000,
        tax: 170000,
      ));
      // The municipality's rate.
      expect(local(10000000, rate: 160).tax, 40000);
    });

    test('the general local tax: halves of the advance in March and '
        'September, the balance in May', () {
      final general = profile.copyWith(localTaxMethod: LocalTaxMethod.general);
      final invoices = [
        for (final (year, net) in [
          (2024, 5000000),
          (2025, 6000000),
          (2026, 4000000),
        ])
          _invoice(net: net, paid: DateTime(year, 2, 1)),
      ];
      final tax = FlatRateTax(invoices, general, 2026);
      expect(tax.localTaxOfYear, (banded: false, base: 4000000, tax: 80000));
      // March: the second half of 2024's 100 000.
      expect(tax.quarters[0].localTaxParts, [
        (
          year: 2026,
          advance: true,
          amount: 50000,
          deadline: DateTime(2026, 3, 16),
        ),
      ]);
      // 2025's 120 000 less its advances: halves of 2023's (no invoices: as
      // 2024's) and 2024's.
      expect(tax.quarters[1].localTaxParts, [
        (
          year: 2025,
          advance: false,
          amount: 20000,
          deadline: DateTime(2026, 6, 1),
        ),
      ]);
      // September: half of 2025's.
      expect(tax.quarters[2].localTaxParts, [
        (
          year: 2026,
          advance: true,
          amount: 60000,
          deadline: DateTime(2026, 9, 15),
        ),
      ]);
      expect(tax.quarters[3].localTaxParts, isEmpty);
      expect(
        tax.payments(1).firstWhere((p) => p.kind == TaxKind.localTax).deadline,
        DateTime(2026, 3, 16),
      );
    });

    test('deadlines: the 12th after the quarter, or the next workday', () {
      final tax = FlatRateTax(const [], profile, 2026);
      expect(tax.quarters.map((q) => q.deadline), [
        DateTime(2026, 4, 13), // the 12th is a Sunday
        DateTime(2026, 7, 13),
        DateTime(2026, 10, 12),
        DateTime(2027, 1, 12),
      ]);
    });

    test('payments with the NAV tax codes', () {
      final payments = FlatRateTax(const [], profile, 2026).payments(1);
      // The local tax isn't due in the first quarter (by the band).
      expect(payments.map((p) => p.kind.code), ['103', '258', '406', null]);
      expect(payments.last.kind, TaxKind.chamberFee);
    });
  });

  group('FlatRateTax by month', () {
    const profile = Profile(userType: UserType.soleProprietor);
    // The year's twelve months as [month] makes them.
    List<TaxMonth> months(TaxMonth Function(TaxMonth month) month) => [
      for (var m = 1; m <= 12; m++) month(TaxMonth(year: 2026, month: m)),
    ];
    final secondary = months((m) => m.copyWith(mainOccupation: false));

    test('the minimum only in the months of main occupation', () {
      final tax = FlatRateTax(
        const [],
        profile,
        2026,
        months: months((m) => m.copyWith(mainOccupation: m.month >= 6)),
      );
      expect(tax.quarters.map((q) => q.contributionBase), [
        0,
        373200,
        1119600,
        1119600,
      ]);
      expect(tax.quarters.map((q) => q.szochoBase), [
        0,
        373200,
        1119600,
        1119600,
      ]);
    });

    test('started during the year: the limit, the minimums and the local '
        'tax for its days, the chamber fee in its quarter', () {
      final tax = FlatRateTax(
        const [],
        profile.copyWith(businessStart: () => DateTime(2026, 5, 16)),
        2026,
      );
      expect(tax.partYear, isTrue);
      expect(tax.activeDays(4), 0);
      expect(tax.activeDays(5), 16);
      expect(tax.activeDaysOfYear, 230);
      expect(tax.revenueLimit, 24408986);
      // May from the 16th: 16 thirtieths of the month's minimum.
      expect(tax.quarters.map((q) => q.contributionBase), [
        0,
        199040 + 373200,
        1119600,
        1119600,
      ]);
      // 2% of the simplified base for 230 days, paid next year: its first
      // year has no advance.
      expect(tax.localTaxOfYear, (banded: true, base: 1575342, tax: 31507));
      expect(tax.quarters.map((q) => q.localTax), [0, 0, 0, 0]);
      expect(tax.quarters.map((q) => q.chamberFee), [0, 5000, 0, 0]);
      // Another year: all of it.
      final next = FlatRateTax(
        const [],
        profile.copyWith(businessStart: () => DateTime(2026, 5, 16)),
        2027,
      );
      expect(next.partYear, isFalse);
      // The advance and the balance of the first year.
      expect(next.quarters[1].localTax, 2 * 31507);
      // No chamber fee from 2027.
      expect(next.quarters.map((q) => q.chamberFee), [0, 0, 0, 0]);
    });

    test("the under 25s' allowance: up to its monthly limit", () {
      final tax = FlatRateTax(
        [_invoice(net: 8000000, paid: DateTime(2026, 1, 15))],
        profile,
        2026,
        months: [for (final m in secondary) m.copyWith(under25: true)],
      );
      final q1 = tax.quarters.first;
      expect(q1.taxableIncome, 2463200);
      expect(q1.allowances, {TaxAllowance.under25: 3 * 715765});
      expect(q1.szjaBase, 315905);
      expect(q1.szja, 47386);
      // No allowance for the contributions.
      expect(q1.contributionBase, 2463200);
      expect(q1.tb, 455692);
      expect(tax.quarters[1].allowances, isEmpty);
    });

    test("the mothers' exemption: the taxable income of their months", () {
      FlatRateTax tax(bool Function(int month) mother) => FlatRateTax(
        [_invoice(net: 6000000, paid: DateTime(2026, 1, 15))],
        profile,
        2026,
        months: [
          for (final m in secondary) m.copyWith(mother: mother(m.month)),
        ],
      );
      final exempt = tax((_) => true).quarters.first;
      expect(exempt.allowances, {TaxAllowance.mother: 1363200});
      expect(exempt.szja, 0);
      expect(exempt.tb, 252192);
      // From February: the January income is taxed.
      final later = tax((month) => month >= 2).quarters.first;
      expect(later.allowances, isEmpty);
      expect(later.szja, 204480);
    });

    test('the allowances in their order: the personal one before the first '
        "marriage's", () {
      final tax = FlatRateTax(
        [_invoice(net: 10684000, paid: DateTime(2026, 1, 15))],
        profile.copyWith(costRatio: 80),
        2026,
        months: [
          for (final m in secondary)
            m.copyWith(severelyDisabled: true, firstMarriage: true),
        ],
      );
      final q1 = tax.quarters.first;
      expect(q1.taxableIncome, 200000);
      expect(q1.allowances, {TaxAllowance.personal: 200000});
      expect(q1.szja, 0);
    });

    test('the családi kedvezmény: what the SZJA base leaves goes to the TB '
        'contribution', () {
      final tax = FlatRateTax(
        [_invoice(net: 6000000, paid: DateTime(2026, 1, 15))],
        profile,
        2026,
        months: months((m) => m.copyWith(children: 2)),
      );
      final q1 = tax.quarters.first;
      expect(q1.taxableIncome, 1363200);
      expect(q1.allowances, {TaxAllowance.family: 1363200});
      expect(q1.szja, 0);
      expect(q1.tb, 252192);
      // 3 × 2 × 266 660 - 1 363 200 = 236 760, 15% of it.
      expect(q1.familyCredit, 35514);
      expect(q1.tbDue, 216678);
      expect(q1.total, q1.tbDue + q1.szochoDue + q1.localTax + q1.chamberFee);
      expect(
        tax.payments(1).firstWhere((p) => p.kind == TaxKind.tb).amount,
        216678,
      );
      // On the minimum without income: nothing from the contribution.
      expect(tax.quarters[1].contributionAtMinimum, isTrue);
      expect(tax.quarters[1].familyCredit, 0);
    });

    test(
      'megváltozott munkaképesség: no SZOCHO up to twice the minimálbér',
      () {
        final tax = FlatRateTax(
          const [],
          profile,
          2026,
          months: months((m) => m.copyWith(reducedCapacity: true)),
        );
        final q1 = tax.quarters.first;
        expect(q1.szocho, 145548);
        expect(q1.szochoCredit, 145548);
        expect(q1.szochoDue, 0);
        expect(q1.tbDue, 207126);
      },
    );

    test('the családi kedvezmény of a year', () {
      final y2025 = TaxYear.of(2025);
      expect(y2025.familyAllowance(1, 6), 66670);
      expect(y2025.familyAllowance(1, 7), 100000);
      expect(y2025.familyAllowance(3, 1), 660000);
      expect(TaxYear.of(2026).familyAllowance(2, 1), 533320);
      expect(TaxYear.of(2026).familyAllowance(5, 12), 2200000);
      expect(TaxYear.of(2026).familyAllowance(0, 1), 0);
      // 2027: a tax credit of 20 000 / 40 000 / 66 000 a child, as a base.
      expect(TaxYear.of(2027).familyAllowance(1, 1), 133333);
      expect(
        TaxYear.percent(TaxYear.of(2027).familyAllowance(1, 1), 1500),
        20000,
      );
      expect(
        TaxYear.percent(TaxYear.of(2027).familyAllowance(2, 1), 1500),
        80000,
      );
      // A later year: the latest amounts.
      expect(TaxYear.of(2028).familyAllowance(1, 1), 133333);
      expect(TaxYear.of(2026).personalAllowance, 107600);
    });
  });

  group('2027', () {
    const profile = Profile(userType: UserType.soleProprietor);

    test('the new minimum wages, limits; no chamber fee; not final yet', () {
      final year = TaxYear.of(2027);
      expect(year.isKnown, isTrue);
      expect(year.provisional, isTrue);
      expect(TaxYear.of(2026).provisional, isFalse);
      expect(year.taxFreeIncome, 2082000);
      expect(year.flatRateRevenueLimit, 41640000);
      expect(year.under25Limit, 745500);
      final tax = FlatRateTax(const [], profile, 2027);
      expect(tax.costRatio, 45);
      expect(tax.quarters.first.contributionBase, 3 * 396000);
      expect(tax.quarters.map((q) => q.chamberFee), [0, 0, 0, 0]);
    });

    test('the general cost ratio of the year: 40% in 2025', () {
      final paid = [_invoice(net: 1000000, paid: DateTime(2025, 2, 1))];
      expect(FlatRateTax(paid, profile, 2025).costRatio, 40);
      expect(FlatRateTax(paid, profile, 2025).quarters.first.income, 600000);
      expect(
        FlatRateTax(paid, profile.copyWith(costRatio: 80), 2025).costRatio,
        80,
      );
    });

    test("the mothers' exemption up to 1 million a month", () {
      final tax = FlatRateTax(
        [_invoice(net: 12000000, paid: DateTime(2027, 1, 15))],
        profile,
        2027,
        months: [
          for (var m = 1; m <= 12; m++)
            TaxMonth(year: 2027, month: m, mainOccupation: false, mother: true),
        ],
      );
      final q1 = tax.quarters.first;
      // 6 600 000 income - 2 082 000 tax free.
      expect(q1.taxableIncome, 4518000);
      expect(q1.allowances, {TaxAllowance.mother: 3000000});
      expect(q1.szjaBase, 1518000);
      // What the limit left goes on: none left after the first quarter's.
      expect(tax.quarters[1].allowances, isEmpty);
    });
  });

  group('TaxMonth.ofYear', () {
    const profile = Profile(id: '1', userType: UserType.soleProprietor);

    test('nothing saved: the profile\'s occupation, no allowances', () {
      final months = TaxMonth.ofYear(
        const [],
        2026,
        profile.copyWith(mainOccupation: false),
      );
      expect(months.map((m) => m.month), [for (var m = 1; m <= 12; m++) m]);
      expect(
        months.every((m) => !m.mainOccupation && m.withoutAllowances),
        isTrue,
      );
    });

    test("a year's own, or the last month saved before it all year", () {
      final saved = [
        for (var m = 1; m <= 12; m++)
          TaxMonth(
            id: '$m',
            userId: '1',
            year: 2025,
            month: m,
            children: m < 12 ? 1 : 2,
          ),
      ];
      expect(TaxMonth.ofYear(saved, 2025, profile), saved);
      final next = TaxMonth.ofYear(saved, 2026, profile);
      expect(next.every((m) => m.year == 2026 && m.id == null), isTrue);
      expect(next.every((m) => m.children == 2), isTrue);
      // Before the first saved: the profile's.
      expect(
        TaxMonth.ofYear(saved, 2024, profile).every((m) => m.children == 0),
        isTrue,
      );
    });
  });

  group('VatSummary', () {
    final q1 = VatReturnPeriod.ofYear(2026, VatPeriod.quarterly).first;
    final invoices = [
      _invoice(net: 100000, code: VatCode.vat27),
      _invoice(net: 10000, code: VatCode.vat5),
      _invoice(net: 200000, code: VatCode.eufad37),
      _invoice(
        direction: InvoiceDirection.incoming,
        net: 40000,
        code: VatCode.vat27,
      ),
      _invoice(
        direction: InvoiceDirection.incoming,
        net: 50000,
        code: VatCode.euServices,
      ),
      // Next quarter.
      _invoice(
        net: 999999,
        code: VatCode.vat27,
        fulfillment: DateTime(2026, 4, 1),
      ),
    ];

    test('periods and deadlines', () {
      expect(VatReturnPeriod.ofYear(2026, VatPeriod.monthly), hasLength(12));
      expect(q1.end, DateTime(2026, 4));
      expect(q1.deadline, DateTime(2026, 4, 20));
      expect(
        VatReturnPeriod.ofYear(2026, VatPeriod.yearly).single.deadline,
        DateTime(2027, 1, 20),
      );
    });

    test('a VAT registered sole proprietor deducts', () {
      final summary = VatSummary(
        invoices,
        const Profile(vatStatus: VatStatus.registered),
        q1,
      );
      expect(summary.payable[27], (base: 100000, vat: 27000));
      expect(summary.payable[5], (base: 10000, vat: 500));
      expect(summary.deductible[27], (base: 40000, vat: 10800));
      expect(summary.reverseCharge, (base: 50000, vat: 13500));
      expect(summary.exemptSales, {PartnerLocation.eu: 200000});
      // In thousands: 27 + 1 + 14 payable, 11 + 14 deductible.
      expect(summary.totalPayable, 42000);
      expect(summary.totalDeductible, 25000);
      expect(summary.balance, 17000);
    });

    test('an outgoing invoice counts in the period of its VAT date', () {
      final march = _invoice(
        net: 100000,
        code: VatCode.vat27,
        fulfillment: DateTime(2026, 3, 20),
      );
      const profile = Profile(vatStatus: VatStatus.registered);
      final q2 = VatReturnPeriod.ofYear(2026, VatPeriod.quarterly)[1];
      // Open: fulfilled in Q1, VAT date May 4.
      expect(VatSummary([march], profile, q1).payable, isEmpty);
      expect(VatSummary([march], profile, q2).payable[27]?.vat, 27000);

      // Paid on March 25: Q1.
      final paid = Invoice(
        direction: march.direction,
        issueDate: march.issueDate,
        fulfillmentDate: march.fulfillmentDate,
        netAmount: march.netAmount,
        vatCode: march.vatCode,
        vatAmount: march.vatAmount,
        payments: [
          InvoicePayment(date: DateTime(2026, 3, 25), amount: march.gross),
        ],
      );
      expect(VatSummary([paid], profile, q1).payable[27]?.vat, 27000);
    });

    test('only the deductible part of a purchase; the self-assessed VAT is '
        'payable whole', () {
      Invoice purchase(VatCode code, int deductible) => _invoice(
        direction: InvoiceDirection.incoming,
        net: 100000,
        code: code,
        deductible: deductible,
      );
      final summary = VatSummary(
        [
          purchase(VatCode.vat27, 100),
          purchase(VatCode.vat27, 50),
          purchase(VatCode.vat5, 0),
          purchase(VatCode.euServices, 70),
        ],
        const Profile(vatStatus: VatStatus.registered),
        q1,
      );
      expect(summary.deductible, {27: (base: 150000, vat: 40500)});
      expect(summary.reverseCharge, (base: 100000, vat: 27000));
      expect(summary.reverseChargeDeductible, 18900);
      expect(summary.notDeductible, 13500 + 5000 + 8100);
      expect(summary.totalPayable, 27000);
      expect(summary.totalDeductible, 41000 + 19000);
    });

    test('an exempt one pays the self-assessed VAT without deduction', () {
      final summary = VatSummary(
        invoices.where((i) => i.vatCode == VatCode.euServices).toList(),
        const Profile(vatStatus: VatStatus.exempt, euReporting: true),
        q1,
      );
      expect(summary.totalPayable, 14000);
      expect(summary.totalDeductible, 0);
    });
  });

  test('KATA revenue is the paid net of the year', () {
    expect(
      kataRevenue([
        _invoice(net: 100000, paid: DateTime(2026, 5)),
        _invoice(net: 100000),
        _invoice(net: 100000, paid: DateTime(2025, 5)),
      ], 2026),
      100000,
    );
  });
}
