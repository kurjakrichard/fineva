import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../l10n/l10n.dart';
import '../providers/providers.dart';
import '../utils/utils.dart';
import '../widgets/widgets.dart';
import 'rates_page.dart' show rateText;

/// The downloaded rates of a currency (the [Currency] passed as `extra`, or
/// the user's first other currency) in the user's main currency: of the
/// MNB or the ECB, for a day chosen (the one published on or before it, as
/// the taxes take it: [RateBook.official]) and every day of a month, the
/// newest first. A year not downloaded yet can be downloaded. Opened from
/// [RatesPage].
class RateHistoryPage extends ConsumerStatefulWidget {
  static RateHistoryPage builder(BuildContext context, GoRouterState state) =>
      RateHistoryPage(currency: state.extra as Currency?);

  const RateHistoryPage({super.key, this.currency});

  final Currency? currency;

  @override
  ConsumerState<RateHistoryPage> createState() => _RateHistoryPageState();
}

class _RateHistoryPageState extends ConsumerState<RateHistoryPage> {
  late RateSource _source;
  late Currency _currency;
  DateTime _day = currentDay();
  late DateTime _month = DateTime(_day.year, _day.month);

  @override
  void initState() {
    super.initState();
    final state = ref.read(financeProvider);
    final main = state.mainCurrency;
    final source = state.rateSource;
    _source = source == RateSource.manual
        ? RateSource.defaultFor(main)
        : source;
    final used = [
      for (final account in state.accounts) account.currency,
      for (final invoice in state.invoices) invoice.currency,
    ].where((c) => c != main);
    _currency =
        widget.currency ??
        used.firstOrNull ??
        (main == Currency.eur ? Currency.usd : Currency.eur);
  }

  /// Downloads the [year]'s rates of the currency (and of the main one if
  /// the source gives it in its pivot).
  Future<void> _download(int year, Currency main) async {
    final l10n = context.l10n;
    final rates = ref.read(ratesProvider.notifier);
    var ok = await rates.downloadYear(_source, _currency, year);
    if (ok && main != _source.pivot && main != _currency) {
      ok = await rates.downloadYear(_source, main, year);
    }
    if (!ok && mounted) {
      showMessage(
        context,
        l10n.ratesDownloadFailed(ref.read(ratesProvider).error ?? ''),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.localeName;
    final state = ref.watch(financeProvider);
    final running = ref.watch(ratesProvider.select((u) => u.running));
    final main = state.mainCurrency;
    final rates = state.rates;
    final today = currentDay();
    final thisMonth = DateTime(today.year, today.month);
    // The days of the month published (the main currency's if the chosen
    // one is the source's pivot), the newest first, with their rates.
    final series = _currency == _source.pivot ? main : _currency;
    final days = [
      for (final day in rates.publishedDays(_source, series).reversed)
        if (day.year == _month.year && day.month == _month.month)
          (day, rates.official(_currency, main, day, _source)),
    ];
    final quote = rates.official(_currency, main, _day, _source);
    String rate(double value) =>
        '1 ${_currency.code} = '
        '${rateText(value, main, locale)}';
    Widget downloadButton(int year) => TextButton.icon(
      onPressed: running ? null : () => _download(year, main),
      icon: const Icon(Icons.download),
      label: Text(l10n.downloadYearRates(year)),
    );
    return Scaffold(
      drawer: mainDrawer(context, MainDestination.settings),
      appBar: AppBar(
        leading: backButton(context),
        title: Text(l10n.rateHistory),
        actions: [
          if (running)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
        ],
      ),
      body: MaxWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Which rates: the source and the currency.
            SegmentedButton<RateSource>(
              showSelectedIcon: false,
              segments: [
                for (final source in [RateSource.mnb, RateSource.ecb])
                  ButtonSegment(
                    value: source,
                    label: Text(l10n.rateSourceName(source)),
                  ),
              ],
              selected: {_source},
              onSelectionChanged: (value) =>
                  setState(() => _source = value.first),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<Currency>(
              initialValue: _currency,
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.currency),
              items: [
                for (final currency in Currency.values)
                  if (currency != main)
                    DropdownMenuItem(
                      value: currency,
                      child: Text(
                        l10n.currencyLabel(currency),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
              ],
              onChanged: (currency) => setState(() => _currency = currency!),
            ),
            const SizedBox(height: 16),
            // A day's rate, as the taxes take it.
            BusinessCard(
              title: l10n.rateOfDay,
              children: [
                DateField(
                  label: l10n.date,
                  value: _day,
                  onChanged: (day) => setState(() {
                    _day = day!;
                    _month = DateTime(day.year, day.month);
                  }),
                ),
                const SizedBox(height: 12),
                if (quote != null) ...[
                  Text(
                    rate(quote.rate),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    l10n.ratePublished(
                      DateFormat.yMMMEd(locale).format(quote.date),
                      l10n.rateSourceName(quote.source),
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ] else ...[
                  Text(l10n.noRateForDay),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: downloadButton(_day.year),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            // A month's rates, day by day.
            Row(
              children: [
                IconButton(
                  tooltip: l10n.previousPeriod,
                  onPressed: () => setState(
                    () => _month = DateTime(_month.year, _month.month - 1),
                  ),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    DateFormat.yMMMM(locale).format(_month),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: l10n.nextPeriod,
                  onPressed: _month.isBefore(thisMonth)
                      ? () => setState(
                          () =>
                              _month = DateTime(_month.year, _month.month + 1),
                        )
                      : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            Card(
              margin: EdgeInsets.zero,
              child: days.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.noRatesInMonth),
                          downloadButton(_month.year),
                        ],
                      ),
                    )
                  : Column(
                      children: [
                        for (final (day, quote) in days)
                          ListTile(
                            dense: true,
                            title: Text(DateFormat.yMMMEd(locale).format(day)),
                            trailing: Text(
                              quote == null
                                  ? '–'
                                  : rateText(quote.rate, main, locale),
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
