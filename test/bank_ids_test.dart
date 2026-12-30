import 'package:fineva/utils/utils.dart';
import 'package:fineva/widgets/bank_account_formatter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a Hungarian account number: 2 or 3 blocks with right check digits', () {
    expect(parseBankAccount('11773016-11111018'), '11773016-11111018');
    expect(
      parseBankAccount(' 11773016 11111018 00000000 '),
      '11773016-11111018-00000000',
    );
    // The account's 16 digits have one check digit, the last.
    expect(
      parseBankAccount('11773016-12345678-00000008'),
      '11773016-12345678-00000008',
    );
    expect(parseBankAccount('11773016-12345678-00000009'), isNull);
    expect(parseBankAccount('11773017-12345678-00000008'), isNull);
    // Pasted with other dashes.
    expect(parseBankAccount('11773016–11111018'), '11773016-11111018');
    // A digit wrong: its block's check fails.
    expect(parseBankAccount('11773016-11111019'), isNull);
    expect(parseBankAccount('1177301611111'), isNull);
  });

  test('an IBAN: mod 97, in groups of four', () {
    expect(
      parseBankAccount('HU42117730161111101800000000'),
      'HU42 1177 3016 1111 1018 0000 0000',
    );
    expect(
      parseBankAccount('hu42 1177 3016 1111 1018 0000 0000'),
      'HU42 1177 3016 1111 1018 0000 0000',
    );
    expect(parseBankAccount('DE89 3704 0044 0532 0130 00'), isNotNull);
    expect(parseBankAccount('HU43117730161111101800000000'), isNull);
  });

  test('a SWIFT / BIC code: 8 or 11 characters', () {
    expect(parseSwift('otpvhuhb'), 'OTPVHUHB');
    expect(parseSwift('OTPVHUHBXXX'), 'OTPVHUHBXXX');
    expect(parseSwift('OTPV'), isNull);
    expect(parseSwift('OTPVHUHBXX'), isNull);
  });

  group('the separators come while typing', () {
    // | is the cursor.
    String format(String text) {
      final value = const BankAccountInputFormatter().formatEditUpdate(
        TextEditingValue.empty,
        TextEditingValue(
          text: text.replaceFirst('|', ''),
          selection: TextSelection.collapsed(offset: text.indexOf('|')),
        ),
      );
      final at = value.selection.end;
      return '${value.text.substring(0, at)}|${value.text.substring(at)}';
    }

    test('a Hungarian number', () {
      expect(format('11773016|'), '11773016|');
      expect(format('117730161|'), '11773016-1|');
      expect(
        format('117730161234567800000008|'),
        '11773016-12345678-00000008|',
      );
      // Deleted back, and a digit typed inside.
      expect(format('11773016-|'), '11773016|');
      expect(format('1179|73016-1111'), '1179|7301-61111');
      expect(format('11 77x|'), '1177|');
    });

    test('an IBAN is left as it is typed', () {
      expect(format('HU421177|'), 'HU421177|');
      expect(format('HU42 11|77'), 'HU42 11|77');
    });
  });
}
