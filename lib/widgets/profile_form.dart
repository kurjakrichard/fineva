import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../data/data_export.dart';
import '../l10n/l10n.dart';
import '../utils/utils.dart';
import 'choice_card.dart';
import 'date_field.dart';
import 'main_currency_field.dart';
import 'tax_number_field.dart';

/// Personal or sole proprietor finances. A sole proprietor needs a valid
/// Hungarian tax number, asked for right under the choice: put it in a
/// [Form], which doesn't validate without one.
///
/// The kind is chosen only for a new user (without id): a user's kind
/// doesn't change, their data and categories are of that kind.
class UserTypeChoice extends StatelessWidget {
  const UserTypeChoice({
    super.key,
    required this.profile,
    required this.onChanged,
  });

  final Profile profile;
  final ValueChanged<Profile> onChanged;

  bool get _canChoose => profile.id == null;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceCard(
          icon: Icons.person,
          title: l10n.userTypePersonal,
          subtitle: l10n.userTypePersonalText,
          selected: !profile.isSoleProprietor,
          onTap: _canChoose
              ? () => onChanged(profile.copyWith(userType: UserType.personal))
              : null,
        ),
        ChoiceCard(
          icon: Icons.storefront,
          title: l10n.userTypeSoleProprietor,
          subtitle: l10n.userTypeSoleProprietorText,
          selected: profile.isSoleProprietor,
          onTap: _canChoose
              ? () => onChanged(
                  profile.copyWith(userType: UserType.soleProprietor),
                )
              : null,
        ),
        if (!_canChoose)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Text(
              l10n.userTypeFixed,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        if (profile.isSoleProprietor) ...[
          const SizedBox(height: 12),
          TaxNumberField(
            initialValue: profile.taxNumber,
            required: true,
            requiredText: l10n.taxNumberRequired,
            helperText: l10n.taxNumberHelper,
            onChanged: (taxNumber) =>
                onChanged(profile.withTaxNumber(taxNumber)),
          ),
        ],
      ],
    );
  }
}

/// The user's name, address and tax identification number. Put it in a
/// [Form]: the name is required, the tax identification number is checked
/// when given, and passed to [onChanged] in its stored form once it is
/// valid (see [parseTaxId]). (A sole proprietor's tax number is asked by
/// [UserTypeChoice].)
class UserDataForm extends StatelessWidget {
  const UserDataForm({
    super.key,
    required this.profile,
    required this.onChanged,
  });

  final Profile profile;
  final ValueChanged<Profile> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // The fields validate while typed only once they were wrong.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        TextFormField(
          initialValue: profile.name,
          decoration: InputDecoration(labelText: l10n.name),
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.name],
          autovalidateMode: AutovalidateMode.onUserInteractionIfError,
          validator: (text) =>
              (text ?? '').trim().isEmpty ? l10n.nameRequired : null,
          onChanged: (text) => onChanged(profile.copyWith(name: text.trim())),
        ),
        TextFormField(
          initialValue: profile.address,
          decoration: InputDecoration(
            labelText: l10n.address,
            hintText: l10n.addressHint,
          ),
          keyboardType: TextInputType.streetAddress,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.fullStreetAddress],
          onChanged: (text) =>
              onChanged(profile.copyWith(address: text.trim())),
        ),
        TextFormField(
          initialValue: profile.taxId,
          decoration: InputDecoration(
            labelText: l10n.taxId,
            helperText: l10n.taxIdHelper,
          ),
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          textInputAction: TextInputAction.done,
          autovalidateMode: AutovalidateMode.onUserInteractionIfError,
          validator: (text) => _validate(text, parseTaxId, l10n.taxIdInvalid),
          onChanged: (text) => onChanged(
            profile.copyWith(taxId: parseTaxId(text) ?? text.trim()),
          ),
        ),
        // Chosen once, by a new personal user; a sole proprietor's is HUF.
        if (!profile.isSoleProprietor && profile.id == null)
          MainCurrencyField(
            value: profile.mainCurrency,
            onChanged: (currency) => onChanged(
              profile.copyWith(
                mainCurrency: currency,
                // The usual source of the currency.
                rateSource: RateSource.defaultFor(currency),
              ),
            ),
          ),
      ],
    );
  }

  // Empty is fine; otherwise [parse] must accept it.
  static String? _validate(
    String? text,
    String? Function(String) parse,
    String error,
  ) {
    if (text == null || text.trim().isEmpty) return null;
    return parse(text) == null ? error : null;
  }
}

/// A sole proprietor's taxation, VAT and EU reporting. Put it in a [Form]:
/// with EU reporting the EU VAT number is required (offered from the tax
/// number), and must match the tax number if there is one.
class BusinessProfileForm extends StatelessWidget {
  const BusinessProfileForm({
    super.key,
    required this.profile,
    required this.onChanged,
  });

  final Profile profile;
  final ValueChanged<Profile> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.taxRegime, style: titleStyle),
        const SizedBox(height: 8),
        for (final regime in TaxRegime.values)
          ChoiceCard(
            title: l10n.taxRegimeName(regime),
            subtitle: switch (regime) {
              TaxRegime.itemized => l10n.taxRegimeItemizedText,
              TaxRegime.flatRate => l10n.taxRegimeFlatRateText,
              TaxRegime.kata => l10n.taxRegimeKataText,
            },
            selected: profile.taxRegime == regime,
            onTap: () => onChanged(profile.copyWith(taxRegime: regime)),
          ),
        if (profile.taxRegime == TaxRegime.flatRate) ...[
          const SizedBox(height: 16),
          Text(l10n.costRatio, style: titleStyle),
          const SizedBox(height: 8),
          for (final ratio in Profile.costRatios)
            ChoiceCard(
              title: '$ratio%',
              subtitle: l10n.costRatioText(ratio),
              selected: profile.costRatio == ratio,
              onTap: () => onChanged(profile.copyWith(costRatio: ratio)),
            ),
          // The minimum contribution base (in the months of main
          // occupation, given with the year's details on the flat-rate
          // tax): the garantált bérminimum or the minimálbér.
          const SizedBox(height: 8),
          _SwitchCard(
            title: l10n.qualifiedActivity,
            subtitle: l10n.qualifiedActivityText,
            value: profile.qualifiedActivity,
            onChanged: (value) =>
                onChanged(profile.copyWith(qualifiedActivity: value)),
          ),
          const SizedBox(height: 12),
          DateField(
            label: l10n.businessStart,
            value: profile.businessStart,
            optional: true,
            onChanged: (day) =>
                onChanged(profile.copyWith(businessStart: () => day)),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              l10n.businessStartText,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          // The local business tax: its way and the municipality's rate.
          const SizedBox(height: 16),
          Text(l10n.localTax, style: titleStyle),
          const SizedBox(height: 8),
          for (final method in LocalTaxMethod.values)
            ChoiceCard(
              title: switch (method) {
                LocalTaxMethod.banded => l10n.localTaxBanded,
                LocalTaxMethod.general => l10n.localTaxGeneral,
              },
              subtitle: switch (method) {
                LocalTaxMethod.banded => l10n.localTaxBandedText,
                LocalTaxMethod.general => l10n.localTaxGeneralText,
              },
              selected: profile.localTaxMethod == method,
              onTap: () => onChanged(profile.copyWith(localTaxMethod: method)),
            ),
          const SizedBox(height: 8),
          TextFormField(
            initialValue: NumberFormat.decimalPattern(context.localeName)
                .format(profile.localTaxRate / 100),
            decoration: InputDecoration(
              labelText: l10n.localTaxRate,
              helperText: l10n.localTaxRateHelper,
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            autovalidateMode: AutovalidateMode.onUserInteractionIfError,
            validator: (text) =>
                _localTaxRate(text) == null ? l10n.localTaxRateError : null,
            onChanged: (text) {
              final rate = _localTaxRate(text);
              if (rate != null) {
                onChanged(profile.copyWith(localTaxRate: rate));
              }
            },
          ),
        ],
        const SizedBox(height: 16),
        Text(l10n.vat, style: titleStyle),
        const SizedBox(height: 8),
        for (final status in VatStatus.values)
          ChoiceCard(
            title: l10n.vatStatusName(status),
            subtitle: switch (status) {
              VatStatus.exempt => l10n.vatExemptText,
              VatStatus.registered => l10n.vatRegisteredText,
            },
            selected: profile.vatStatus == status,
            onTap: () => onChanged(profile.copyWith(vatStatus: status)),
          ),
        if (profile.vatStatus == VatStatus.registered) ...[
          const SizedBox(height: 16),
          Text(l10n.vatPeriod, style: titleStyle),
          const SizedBox(height: 8),
          SegmentedButton<VatPeriod>(
            segments: [
              for (final period in VatPeriod.values)
                ButtonSegment(
                  value: period,
                  label: Text(l10n.vatPeriodName(period)),
                ),
            ],
            selected: {profile.vatPeriod},
            onSelectionChanged: (value) =>
                onChanged(profile.copyWith(vatPeriod: value.first)),
          ),
        ],
        const SizedBox(height: 16),
        _SwitchCard(
          title: l10n.euReporting,
          subtitle: l10n.euReportingText,
          value: profile.euReporting,
          onChanged: (value) => onChanged(
            profile.copyWith(
              euReporting: value,
              // Offered from the tax number if there is none yet.
              euVatNumber: value && profile.euVatNumber.isEmpty
                  ? euVatNumberOf(profile.taxNumber)
                  : null,
            ),
          ),
        ),
        if (profile.euReporting) ...[
          const SizedBox(height: 12),
          _EuVatNumberField(profile: profile, onChanged: onChanged),
        ],
      ],
    );
  }
}

/// The EU VAT number, stored. Offered from the tax number (see
/// [Profile.withTaxNumber] and the EU reporting switch), so it needn't be
/// typed in: shown here as it changes; it can be typed over.
class _EuVatNumberField extends StatefulWidget {
  const _EuVatNumberField({required this.profile, required this.onChanged});

  final Profile profile;
  final ValueChanged<Profile> onChanged;

  @override
  State<_EuVatNumberField> createState() => _EuVatNumberFieldState();
}

class _EuVatNumberFieldState extends State<_EuVatNumberField> {
  /// The text of the field.
  late String _text = widget.profile.euVatNumber;

  /// Raised when the offer changes it: the field is made again with it.
  /// (Setting a controller's text while building would rebuild the [Form]
  /// in the middle of it.)
  int _version = 0;

  // What is typed is stored as this gives it.
  static String _stored(String text) => parseEuVatNumber(text) ?? text.trim();

  @override
  void didUpdateWidget(_EuVatNumberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Changed by the offer, not by typing: shown.
    final value = widget.profile.euVatNumber;
    if (value != _stored(_text)) {
      _text = value;
      _version++;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Another than the tax number's: red with its message at once, not
    // only when saved (and it can't be saved so).
    final differs = _differs;
    return TextFormField(
      key: ValueKey(_version),
      initialValue: _text,
      decoration: InputDecoration(
        labelText: l10n.euVatNumber,
        helperText: l10n.euVatNumberHelper,
      ),
      style: differs
          ? TextStyle(color: Theme.of(context).colorScheme.error)
          : null,
      forceErrorText: differs ? l10n.euVatNumberMismatch : null,
      textCapitalization: TextCapitalization.characters,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[HUhu\d ]')),
        LengthLimitingTextInputFormatter(12),
      ],
      textInputAction: TextInputAction.done,
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      validator: (text) => _validate(text ?? '', l10n),
      onChanged: (text) {
        _text = text;
        widget.onChanged(widget.profile.copyWith(euVatNumber: _stored(text)));
      },
    );
  }

  /// A valid EU VAT number, but not HU and the base number of the (valid)
  /// tax number.
  bool get _differs {
    final euVatNumber = parseEuVatNumber(widget.profile.euVatNumber);
    final offered = euVatNumberOf(widget.profile.taxNumber);
    return euVatNumber != null && offered != null && euVatNumber != offered;
  }

  // Its difference from the tax number is shown by [_differs].
  String? _validate(String text, AppLocalizations l10n) {
    if (text.trim().isEmpty) return l10n.euVatNumberRequired;
    if (parseEuVatNumber(text) == null) return l10n.euVatNumberInvalid;
    return null;
  }
}

/// A switch with a title and an explanation in an outlined card, like a
/// [ChoiceCard].
/// A local business tax rate typed in percent ("2", "1,6") in basis
/// points; null unless from 0 to 2%.
int? _localTaxRate(String? text) {
  final value = double.tryParse((text ?? '').trim().replaceAll(',', '.'));
  if (value == null || value < 0 || value > 2) return null;
  return (value * 100).round();
}

class _SwitchCard extends StatelessWidget {
  const _SwitchCard({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.symmetric(vertical: 4),
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: SwitchListTile(
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      onChanged: onChanged,
    ),
  );
}
