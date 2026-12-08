import 'package:smartflow/core/money/currency.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/money/money.dart';

void main() {
  group('Money', () {
    test('stores values in minor units', () {
      final money = Money.parse('12.34', currency: Currency.cny);

      expect(money.minorUnits, 1234);
      expect(money.major.toString(), '12.34');
    });

    test('supports arithmetic', () {
      final first = Money.parse('10.00', currency: Currency.cny);
      final second = Money.parse('2.35', currency: Currency.cny);

      expect((first + second).format(), '12.35');
      expect((first - second).format(), '7.65');
      expect((-second).format(), '-2.35');
    });

    test('rejects values smaller than cent precision', () {
      expect(
        () => Money.parse('1.234', currency: Currency.cny),
        throwsFormatException,
      );
    });

    test('tryParse returns null for invalid input', () {
      expect(
        Money.tryParse('12.34', currency: Currency.cny),
        const Money(minorUnits: 1234, currency: Currency.cny),
      );
      expect(Money.tryParse(null, currency: Currency.cny), isNull);
      expect(Money.tryParse('', currency: Currency.cny), isNull);
      expect(Money.tryParse('1.234', currency: Currency.cny), isNull);
      expect(Money.tryParse('abc', currency: Currency.cny), isNull);
    });

    test('compares by minor units', () {
      final first = Money.parse('1.00', currency: Currency.cny);
      final second = Money.parse('2.00', currency: Currency.cny);

      expect(first.compareTo(second), lessThan(0));
    });
  });
}
