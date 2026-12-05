import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/money/currency.dart';

void main() {
  test(
    'stored currency codes round-trip and retain their minor-unit scale',
    () {
      for (final currency in Currency.values) {
        expect(Currency.parse(currency.code), currency);
        final wholeUnits = currency == Currency.jpy || currency == Currency.krw;
        expect(currency.digits, wholeUnits ? 0 : 2);
        expect(currency.scale, wholeUnits ? 1 : 100);
      }
      expect(() => Currency.parse('UNKNOWN'), throwsFormatException);
    },
  );

  test('display prefixes distinguish currencies sharing a symbol', () {
    expect((Currency.cny.label, Currency.cny.prefix), ('人民币', '¥'));
    expect(Currency.jpy.prefix, 'JP¥');
    expect(Currency.usd.prefix, r'$');
    expect(Currency.hkd.prefix, r'HK$');
    expect(Currency.sgd.prefix, r'S$');
    expect(Currency.aud.prefix, r'A$');
  });
}
