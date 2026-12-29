import 'package:equatable/equatable.dart';

import 'db_model.dart';
import 'profile.dart';

/// A sole proprietor's situation in a month of a tax year (since schema
/// 19), for the flat-rate tax: main or secondary occupation (jogviszony)
/// and the allowances (kedvezmények). A year's twelve are saved together;
/// [ofYear] makes them when none are saved.
class TaxMonth extends Equatable implements DbModel {
  const TaxMonth({
    this.id,
    this.userId,
    required this.year,
    required this.month,
    this.mainOccupation = true,
    this.children = 0,
    this.under25 = false,
    this.mother = false,
    this.firstMarriage = false,
    this.severelyDisabled = false,
    this.reducedCapacity = false,
  });

  static const String table = 'tax_months';

  /// The most children told apart: this many or more (each of them counts).
  static const int maxChildren = 4;

  @override
  final String? id;

  /// The user it belongs to. FinanceNotifier sets it when saving.
  final String? userId;
  final int year;

  /// 1-12.
  final int month;

  /// Főállás: no employment of at least 36 hours a week beside the
  /// business, so the minimum contribution bases apply; mellékállás if
  /// false.
  final bool mainOccupation;

  /// Kedvezményezett eltartottak (családi kedvezmény), at most
  /// [maxChildren].
  final int children;

  /// 25 év alattiak kedvezménye.
  final bool under25;

  /// Anyák szja-mentessége (under 30, or two, three, four or more
  /// children).
  final bool mother;

  /// Első házasok kedvezménye.
  final bool firstMarriage;

  /// Személyi kedvezmény (súlyos fogyatékosság).
  final bool severelyDisabled;

  /// Megváltozott munkaképesség: the SZOCHO allowance.
  final bool reducedCapacity;

  /// The twelve months of [year] from [saved] (a user's saved months): the
  /// year's own; if it has none, the last month saved before it all year
  /// round (the situation goes on); without any, [profile]'s occupation
  /// without allowances.
  static List<TaxMonth> ofYear(
    List<TaxMonth> saved,
    int year,
    Profile profile,
  ) {
    final own = {
      for (final month in saved)
        if (month.year == year) month.month: month,
    };
    if (own.length == 12) {
      return [for (var m = 1; m <= 12; m++) own[m]!];
    }
    TaxMonth? last;
    for (final month in saved) {
      if (month.year >= year) continue;
      if (last == null ||
          month.year * 12 + month.month > last.year * 12 + last.month) {
        last = month;
      }
    }
    return [
      for (var m = 1; m <= 12; m++)
        own[m] ??
            last?.copyWith(year: year, month: m) ??
            TaxMonth(
              userId: profile.id,
              year: year,
              month: m,
              mainOccupation: profile.mainOccupation,
            ),
    ];
  }

  /// No allowance at all.
  bool get withoutAllowances =>
      children == 0 &&
      !under25 &&
      !mother &&
      !firstMarriage &&
      !severelyDisabled &&
      !reducedCapacity;

  factory TaxMonth.fromMap(Map<String, Object?> map) => TaxMonth(
    id: map['id'] as String,
    userId: map['user_id'] as String,
    year: map['year'] as int,
    month: map['month'] as int,
    mainOccupation: map['main_occupation'] == 1,
    children: map['children'] as int,
    under25: map['under25'] == 1,
    mother: map['mother'] == 1,
    firstMarriage: map['first_marriage'] == 1,
    severelyDisabled: map['severely_disabled'] == 1,
    reducedCapacity: map['reduced_capacity'] == 1,
  );

  @override
  Map<String, Object?> toMap() => {
    'user_id': userId,
    'year': year,
    'month': month,
    'main_occupation': mainOccupation ? 1 : 0,
    'children': children,
    'under25': under25 ? 1 : 0,
    'mother': mother ? 1 : 0,
    'first_marriage': firstMarriage ? 1 : 0,
    'severely_disabled': severelyDisabled ? 1 : 0,
    'reduced_capacity': reducedCapacity ? 1 : 0,
  };

  /// A copy; with [year] or [month] it is another month, without the id.
  TaxMonth copyWith({
    String? userId,
    int? year,
    int? month,
    bool? mainOccupation,
    int? children,
    bool? under25,
    bool? mother,
    bool? firstMarriage,
    bool? severelyDisabled,
    bool? reducedCapacity,
  }) => TaxMonth(
    id: year == null && month == null ? id : null,
    userId: userId ?? this.userId,
    year: year ?? this.year,
    month: month ?? this.month,
    mainOccupation: mainOccupation ?? this.mainOccupation,
    children: children ?? this.children,
    under25: under25 ?? this.under25,
    mother: mother ?? this.mother,
    firstMarriage: firstMarriage ?? this.firstMarriage,
    severelyDisabled: severelyDisabled ?? this.severelyDisabled,
    reducedCapacity: reducedCapacity ?? this.reducedCapacity,
  );

  @override
  List<Object?> get props => [
    id,
    userId,
    year,
    month,
    mainOccupation,
    children,
    under25,
    mother,
    firstMarriage,
    severelyDisabled,
    reducedCapacity,
  ];
}
