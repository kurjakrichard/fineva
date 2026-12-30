import 'package:fineva/utils/utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Calculation press(
    String keys, {
    Currency currency = Currency.huf,
    int? from,
  }) {
    final calculation = Calculation(currency, from);
    for (final key in keys.split('')) {
      switch (key) {
        case '.':
          calculation.point();
        case '<':
          calculation.back();
        case '=':
          calculation.equals();
        case '~':
          calculation.negate();
        case 'k':
          calculation.digit('000');
        case '+' || '-' || '*' || '/':
          calculation.operator(key);
        case _:
          calculation.digit(key);
      }
    }
    return calculation;
  }

  test('× and ÷ before + and −', () {
    expect(press('1250*3+500').value, 4250);
    expect(press('100-20/4*2').value, 90);
    expect(press('100-20-30').value, 50);
    expect(press('1.5*300').value, 450);
    expect(press('10/3').value, 3);
    expect(press('0.1+0.2', currency: Currency.eur).value, 30);
  });

  test('what is not finished yet, or can not be calculated', () {
    expect(press('').value, isNull);
    expect(press('5+').value, 5);
    expect(press('5/0').value, isNull);
    expect(press('5.').value, 5);
    expect(press('999999999999*999999999999').value, isNull);
  });

  test('the keys: no two operators or points, no leading zeros', () {
    expect(press('5+*3').text, '5*3');
    expect(press('*5').text, '5');
    expect(press('1.2.3').text, '1.23');
    expect(press('.5').text, '0.5');
    expect(press('007').text, '7');
    expect(press('k5k').text, '5000');
    expect(press('5+k').text, '5+0');
    expect(press('12<').text, '1');
  });

  test('after a result a digit starts again, an operator goes on', () {
    expect(press('2*3=').text, '6');
    expect(press('2*3=4').text, '4');
    expect(press('2*3=+4').value, 10);
    // The amount there was.
    expect(press('7', from: 500).text, '7');
    expect(press('*2', from: 500).value, 1000);
    expect(press('+1', from: 1250, currency: Currency.eur).value, 1350);
  });

  test('the other sign, of a result too', () {
    expect(press('5~').value, -5);
    expect(press('5~~').value, 5);
    expect(press('5~+2').value, -3);
    expect(press('5~-2').value, -7);
    expect(press('5~*2').value, -10);
    expect(press('2-5~').value, 3);
    expect(press('5~<').text, '');
  });
}
