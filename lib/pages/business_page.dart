import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/data_export.dart';
import '../l10n/l10n.dart';
import '../providers/providers.dart';
import '../utils/utils.dart';
import '../widgets/widgets.dart';
import 'business_itemized.dart';
import 'business_tabs.dart';

/// A sole proprietor's invoices of a year; of a flat-rate or KATA user only
/// the incoming ones, for the VAT (their outgoing ones are the revenue record,
/// `RevenueRecordPage`). The taxes made from them are on the [TaxationPage].
class BusinessPage extends ConsumerStatefulWidget {
  static BusinessPage builder(BuildContext context, GoRouterState state) =>
      const BusinessPage();

  const BusinessPage({super.key});

  @override
  ConsumerState<BusinessPage> createState() => _BusinessPageState();
}

class _BusinessPageState extends ConsumerState<BusinessPage> {
  InvoiceDirection _direction = InvoiceDirection.outgoing;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(financeProvider);
    final year = ref.watch(businessYearProvider);
    final incomingOnly = state.profile?.recordsRevenueOnly ?? false;
    final direction = incomingOnly ? InvoiceDirection.incoming : _direction;
    return _RecordsPage(
      title: MainDestination.business.label(l10n, state.profile),
      destination: MainDestination.business,
      tabs: (profile) => [
        (
          l10n.invoices,
          InvoicesTab(
            invoices: state.invoices,
            profile: profile,
            year: year,
            direction: direction,
            onDirectionChanged: incomingOnly
                ? null
                : (d) => setState(() => _direction = d),
          ),
        ),
      ],
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            context.pushNamed(Routes.invoice.name, extra: direction),
        icon: const Icon(Icons.add),
        label: Text(l10n.addInvoice),
      ),
    );
  }
}

/// A sole proprietor's taxes of a year (`Profile.hasTaxation`), on tabs: the
/// flat-rate tax, or the itemized one and the assets; with VAT the summary of
/// each return period.
class TaxationPage extends ConsumerWidget {
  static TaxationPage builder(BuildContext context, GoRouterState state) =>
      const TaxationPage();

  const TaxationPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(financeProvider);
    final year = ref.watch(businessYearProvider);
    return _RecordsPage(
      title: l10n.taxRegime,
      destination: MainDestination.taxation,
      tabs: (profile) => [
        if (profile.taxRegime == TaxRegime.flatRate)
          (
            l10n.taxRegimeFlatRate,
            FlatRateTaxView(
              profile: profile,
              invoices: state.invoices,
              year: year,
              months: state.taxMonthsOf(year),
            ),
          ),
        if (profile.taxRegime == TaxRegime.itemized) ...[
          (l10n.itemizedTab, ItemizedTaxTab(state: state, year: year)),
          (l10n.assets, AssetsTab(assets: state.assets, year: year)),
        ],
        if (profile.hasVat)
          (
            l10n.vat,
            VatTab(invoices: state.invoices, profile: profile, year: year),
          ),
        // Not in the menu; the profile may change while the page is open.
        if (profile.taxRegime == TaxRegime.kata && !profile.hasVat)
          (l10n.taxRegime, _Message(text: l10n.noTaxationText)),
      ],
    );
  }
}

/// Frame of the pages of a sole proprietor's year: the [tabs] of their
/// profile (a single one without a tab bar), or what is missing for them.
class _RecordsPage extends ConsumerWidget {
  const _RecordsPage({
    required this.title,
    required this.destination,
    required this.tabs,
    this.floatingActionButton,
  });

  final String title;
  final MainDestination destination;
  final List<(String, Widget)> Function(Profile profile) tabs;

  /// Only shown with the tabs.
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final profile = ref.watch(financeProvider.select((s) => s.profile));
    final compact = ScreenSize.of(context).isCompact;

    final Widget body;
    var tabs = <(String, Widget)>[];
    if (profile == null || !profile.isSoleProprietor) {
      body = _Message(text: l10n.businessOnlyText);
    } else if (!profile.isComplete) {
      body = _Message(
        text: l10n.businessIncompleteText,
        action: FilledButton(
          onPressed: () => context.pushNamed(Routes.profile.name),
          child: Text(l10n.profile),
        ),
      );
    } else {
      tabs = this.tabs(profile);
      body = tabs.length == 1
          ? tabs.single.$2
          : TabBarView(children: [for (final tab in tabs) tab.$2]);
    }

    return DefaultTabController(
      // New tabs when the profile changes them.
      key: ValueKey(tabs.length),
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: PageTitle(title),
          actions: const [YearBar()],
          bottom: tabs.length < 2
              ? null
              : TabBar(
                  isScrollable: compact,
                  tabAlignment: compact
                      ? TabAlignment.start
                      : TabAlignment.center,
                  labelColor: scheme.onPrimary,
                  unselectedLabelColor: scheme.onPrimary.withValues(alpha: 0.7),
                  indicatorColor: scheme.onPrimary,
                  dividerColor: Colors.transparent,
                  tabs: [for (final tab in tabs) Tab(text: tab.$1)],
                ),
        ),
        drawer: mainDrawer(context, destination),
        floatingActionButton: tabs.isEmpty ? null : floatingActionButton,
        body: body,
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final action = this.action;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 16), action],
          ],
        ),
      ),
    );
  }
}
