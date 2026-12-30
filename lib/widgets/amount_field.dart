import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../utils/utils.dart';
import 'responsive.dart';

/// The amount of an entry. On a phone it is given on a calculator
/// ([showCalculator]) instead of the keyboard: tapping the field opens it,
/// with [autofocus] it opens by itself.
class AmountField extends StatefulWidget {
  const AmountField({
    super.key,
    required this.controller,
    required this.currency,
    required this.label,
    required this.validator,
    this.onChanged,
    this.autofocus = false,
    this.signed = false,
  });

  final TextEditingController controller;
  final Currency currency;
  final String label;
  final FormFieldValidator<String> validator;
  final ValueChanged<String>? onChanged;
  final bool autofocus;

  /// May be negative.
  final bool signed;

  @override
  State<AmountField> createState() => _AmountFieldState();
}

class _AmountFieldState extends State<AmountField> {
  /// Not in a narrow window of a computer: it has a keyboard.
  bool get _onPhone =>
      ScreenSize.of(context).isCompact &&
      switch (defaultTargetPlatform) {
        TargetPlatform.android || TargetPlatform.iOS => true,
        _ => false,
      };

  @override
  void initState() {
    super.initState();
    if (!widget.autofocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _onPhone) _calculate();
    });
  }

  Future<void> _calculate() async {
    final currency = widget.currency;
    final amount = await showCalculator(
      context,
      title: widget.label,
      currency: currency,
      amount: currency.parse(widget.controller.text),
      signed: widget.signed,
    );
    if (amount == null || !mounted) return;
    final text = currency.toInput(amount);
    widget.controller.text = text;
    widget.onChanged?.call(text);
  }

  @override
  Widget build(BuildContext context) {
    final onPhone = _onPhone;
    return TextFormField(
      controller: widget.controller,
      autofocus: widget.autofocus && !onPhone,
      readOnly: onPhone,
      onTap: onPhone ? _calculate : null,
      keyboardType: TextInputType.numberWithOptions(
        decimal: true,
        signed: widget.signed,
      ),
      decoration: InputDecoration(
        labelText: widget.label,
        suffixText: widget.currency.symbol,
        suffixIcon: onPhone ? const Icon(Icons.calculate_outlined) : null,
      ),
      onChanged: widget.onChanged,
      validator: widget.validator,
    );
  }
}

/// A calculator from the bottom for an amount of [currency], from [amount]
/// on; the result, or null if it was closed without it. Negative only if
/// [signed].
Future<int?> showCalculator(
  BuildContext context, {
  required String title,
  required Currency currency,
  int? amount,
  bool signed = false,
}) => showModalBottomSheet<int>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => _CalculatorSheet(
    title: title,
    calculation: Calculation(currency, amount),
    signed: signed,
  ),
);

class _CalculatorSheet extends StatefulWidget {
  const _CalculatorSheet({
    required this.title,
    required this.calculation,
    required this.signed,
  });

  final String title;
  final Calculation calculation;
  final bool signed;

  @override
  State<_CalculatorSheet> createState() => _CalculatorSheetState();
}

class _CalculatorSheetState extends State<_CalculatorSheet> {
  Calculation get _calculation => widget.calculation;

  void _press(VoidCallback key) {
    HapticFeedback.selectionClick();
    setState(key);
  }

  /// The calculation as it is read: "1 250 × 3 + 12,5".
  String _shown(NumberFormat format) =>
      _calculation.text.replaceAllMapped(RegExp(r'^-|[+\-*/]|\d+|\.'), (m) {
        final part = m[0]!;
        return switch (part) {
          '.' => format.symbols.DECIMAL_SEP,
          '-' when m.start == 0 => '−',
          '+' => ' + ',
          '-' => ' − ',
          '*' => ' × ',
          '/' => ' ÷ ',
          // The digits after the point aren't grouped.
          _ when m.start > 0 && _calculation.text[m.start - 1] == '.' => part,
          _ => format.format(int.parse(part)),
        };
      });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final format = NumberFormat.decimalPattern(context.localeName);
    final value = _calculation.value;
    final fits = value != null && (widget.signed ? value != 0 : value > 0);

    Widget key(
      Widget child,
      VoidCallback? onPressed, {
      Color? background,
      Color? foreground,
      String? tooltip,
    }) {
      final button = FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: background ?? scheme.surfaceContainerHighest,
          foregroundColor: foreground ?? scheme.onSurface,
          minimumSize: const Size.fromHeight(56),
          padding: EdgeInsets.zero,
          textStyle: theme.textTheme.headlineSmall,
        ),
        onPressed: onPressed,
        child: child,
      );
      return Expanded(
        child: tooltip == null
            ? button
            : Tooltip(message: tooltip, child: button),
      );
    }

    Widget digit(String digits) =>
        key(Text(digits), () => _press(() => _calculation.digit(digits)));
    Widget operator(String sign, String operator) => key(
      Text(sign),
      () => _press(() => _calculation.operator(operator)),
      background: scheme.secondaryContainer,
      foreground: scheme.onSecondaryContainer,
    );

    final rows = [
      [
        key(
          const Text('C'),
          () => _press(_calculation.clear),
          foreground: scheme.error,
          tooltip: l10n.calculatorClear,
        ),
        operator('÷', '/'),
        operator('×', '*'),
        key(
          const Icon(Icons.backspace_outlined),
          () => _press(_calculation.back),
          tooltip: l10n.calculatorBack,
        ),
      ],
      [digit('7'), digit('8'), digit('9'), operator('−', '-')],
      [digit('4'), digit('5'), digit('6'), operator('+', '+')],
      [
        digit('1'),
        digit('2'),
        digit('3'),
        key(
          const Text('='),
          () => _press(_calculation.equals),
          background: scheme.secondaryContainer,
          foreground: scheme.onSecondaryContainer,
        ),
      ],
      [
        if (widget.signed)
          key(const Text('±'), () => _press(_calculation.negate))
        else
          digit('000'),
        digit('0'),
        key(Text(format.symbols.DECIMAL_SEP), () => _press(_calculation.point)),
        key(
          const Icon(Icons.check),
          fits ? () => Navigator.of(context).pop(value) : null,
          background: scheme.primary,
          foreground: scheme.onPrimary,
          tooltip: l10n.calculatorDone,
        ),
      ],
    ];

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            // The end is what is being typed: a long one shrinks.
            SizedBox(
              height: 48,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  '${_calculation.isEmpty ? '0' : _shown(format)}'
                  '${_calculation.hasOperator ? '' : ' ${_calculation.currency.symbol}'}',
                  style: theme.textTheme.displaySmall,
                ),
              ),
            ),
            SizedBox(
              height: 28,
              child: Text(
                !_calculation.hasOperator
                    ? ''
                    : value == null
                    ? l10n.calculatorError
                    : '= ${_calculation.currency.format(value, context.localeName)}',
                textAlign: TextAlign.end,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: value == null ? scheme.error : scheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 8),
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(spacing: 8, children: row),
              ),
          ],
        ),
      ),
    );
  }
}
