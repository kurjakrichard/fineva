import 'dart:math' show pow;

import 'money.dart';

/// What is typed into the calculator of an amount: numbers with + - * /
/// between them (the last two first), as the keys are pressed.
class Calculation {
  /// Starts from [amount] of [currency], to change or go on with.
  Calculation(this.currency, [int? amount])
    : _text = amount == null || amount == 0 ? '' : currency.toInput(amount),
      _done = amount != null;

  final Currency currency;
  String _text;

  /// [_text] is a result: a digit starts a new number instead of it.
  bool _done;

  static const int _maxDigits = 12;
  static final _operator = RegExp(r'[+\-*/]');

  /// "12.5*3+", with a '-' before the first number if it is negative.
  String get text => _text;

  bool get isEmpty => _text.isEmpty;

  /// Whether there is something to calculate, not only a number.
  bool get hasOperator => _text.length > 1 && _text.contains(_operator, 1);

  /// The number being typed; empty after an operator.
  String get _number => _text.substring(_text.lastIndexOf(_operator) + 1);

  /// [digits]: "0" to "9", or "000".
  void digit(String digits) {
    if (_done) _text = '';
    _done = false;
    final number = _number;
    if (number.isEmpty || number == '0') {
      _text = _text.substring(0, _text.length - number.length);
      _text += digits.startsWith('0') ? '0' : digits;
    } else if (number.length + digits.length <= _maxDigits) {
      _text += digits;
    }
  }

  void point() {
    if (_done) _text = '';
    _done = false;
    final number = _number;
    if (number.contains('.')) return;
    _text += number.isEmpty ? '0.' : '.';
  }

  /// '+', '-', '*' or '/'; in place of the one just typed.
  void operator(String operator) {
    if (_text.isEmpty || _text == '-') return;
    _done = false;
    if (_number.isEmpty || _text.endsWith('.')) {
      _text = _text.substring(0, _text.length - 1);
    }
    _text += operator;
  }

  void back() {
    _done = false;
    if (_text.isNotEmpty) _text = _text.substring(0, _text.length - 1);
    if (_text == '-') _text = '';
  }

  void clear() {
    _done = false;
    _text = '';
  }

  /// The result in place of what was typed, if there is one.
  void equals() {
    final result = value;
    if (result == null) return;
    _text = currency.toInput(result);
    _done = true;
  }

  /// The result with the other sign.
  void negate() {
    if (hasOperator) equals();
    if (_text.isEmpty || hasOperator) return;
    _text = _text.startsWith('-') ? _text.substring(1) : '-$_text';
  }

  /// The result in the smallest unit of [currency]; null without a number,
  /// divided by zero or too big. An operator at the end doesn't count.
  int? get value {
    var sum = 0.0;
    double? product;
    var operator = '+';
    for (final match in RegExp(r'(^-|[+\-*/])?([\d.]+)').allMatches(_text)) {
      final number = double.tryParse(match[2]!);
      if (number == null) return null;
      operator = match[1] ?? '+';
      switch (operator) {
        case '*':
          product = product! * number;
        case '/':
          product = product! / number;
        case _:
          sum += product ?? 0;
          product = operator == '-' ? -number : number;
      }
    }
    if (product == null) return null;
    final result = (sum + product) * pow(10, currency.decimals);
    return result.isFinite && result.abs() < 1e15 ? result.round() : null;
  }
}
