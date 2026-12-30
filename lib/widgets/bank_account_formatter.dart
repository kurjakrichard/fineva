import 'package:flutter/services.dart';

/// Formats a Hungarian bank account number as it is typed:
/// 12345678-12345678-12345678. Other characters are dropped, the dashes come
/// by themselves, the cursor stays after the same digit. Too many digits
/// stay: cut off, a wrong number could look right. What starts with a letter
/// (an IBAN) is left as it is typed.
class BankAccountInputFormatter extends TextInputFormatter {
  const BankAccountInputFormatter();

  static String _format(String text) {
    final digits = text.replaceAll(RegExp(r'\D'), '');
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && i % 8 == 0) buffer.write('-');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.trimLeft().startsWith(RegExp('[A-Za-z]'))) return newValue;
    // The cursor is after as many digits as before it was formatted.
    final cursor = newValue.selection.end.clamp(0, text.length);
    return TextEditingValue(
      text: _format(text),
      selection: TextSelection.collapsed(
        offset: _format(text.substring(0, cursor)).length,
      ),
    );
  }
}
