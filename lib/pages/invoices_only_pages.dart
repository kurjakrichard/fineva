import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/data_export.dart';
import '../l10n/l10n.dart';
import '../providers/providers.dart';
import '../utils/utils.dart';
import '../widgets/widgets.dart';
import 'business_tabs.dart';

// An invoices only user's (Profile.invoicesOnly: a flat-rate, VAT exempt sole
// proprietor) own page; the revenue record is everyone's (RevenueRecordPage).

/// The flat-rate tax of the year ([FlatRateTaxView]: a quarter or the
/// year's summary, chosen at the top, sent or saved from there); the
/// current quarter first, or [quarter] (`?quarter=` of the route, from the
/// dashboard's next payment). With EU reporting the VAT (reverse charge, EU
/// sales) on a tab beside it.
class FlatRateTaxPage extends ConsumerWidget {
  const FlatRateTaxPage({super.key, this.quarter});

  /// 1-4: the quarter shown first.
  final int? quarter;

  /// The page with [quarter] shown first.
  static String location(int quarter) =>
      '${Routes.flatRate.path}?quarter=$quarter';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final state = ref.watch(financeProvider);
    final year = ref.watch(businessYearProvider);
    final withVat = state.profile?.euReporting ?? false;
    Widget flatRate(Profile profile) => FlatRateTaxView(
      profile: profile,
      invoices: state.invoices,
      year: year,
      months: state.taxMonthsOf(year),
      quarter: quarter,
    );
    return DefaultTabController(
      key: ValueKey(withVat),
      length: withVat ? 2 : 1,
      child: Scaffold(
        appBar: AppBar(
          title: PageTitle(l10n.taxRegimeFlatRate),
          actions: const [YearBar()],
          bottom: !withVat
              ? null
              : TabBar(
                  labelColor: scheme.onPrimary,
                  unselectedLabelColor: scheme.onPrimary.withValues(alpha: 0.7),
                  indicatorColor: scheme.onPrimary,
                  dividerColor: Colors.transparent,
                  tabs: [
                    Tab(text: l10n.taxRegimeFlatRate),
                    Tab(text: l10n.vat),
                  ],
                ),
        ),
        drawer: mainDrawer(context, MainDestination.flatRate),
        body: SoleProprietorContent(
          state: state,
          builder: (profile) => !withVat
              ? flatRate(profile)
              : TabBarView(
                  children: [
                    flatRate(profile),
                    VatTab(
                      invoices: state.invoices,
                      profile: profile,
                      year: year,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
