import 'package:flutter_test/flutter_test.dart';
import 'package:rational/rational.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/money/money_formatter.dart';

void main() {
  test(
    'base-only contexts carry an identity rate and preserve minor units',
    () {
      for (final base in [Currency.cny, Currency.usd, Currency.jpy]) {
        final rates = BookingRates.baseOnly(base);
        final amount = Money(minorUnits: 123, currency: base);
        expect(rates.rates, {base: Rational.one});
        expect(rates.isBase(base), isTrue);
        expect(rates.book(amount).baseAmount, amount);
        expect(rates.book(Money.zero(base)).baseAmount, Money.zero(base));
      }
    },
  );

  test(
    'units are preserved, including zero, and precision is currency-specific',
    () {
      final yen = Money.parse('10001', currency: Currency.jpy);
      expect(yen.format(), '10001');
      expect(formatMoney(yen, style: MoneyFormatStyle.tenThousand), '1.0001 万');
      expect(Money.tryParse('0.01', currency: Currency.jpy), isNull);
      expect(Money.zero(Currency.jpy), isNot(Money.zero(Currency.cny)));
      expect(() => yen + Money.zero(Currency.cny), throwsArgumentError);
      expect(
        () => yen.compareTo(Money.zero(Currency.cny)),
        throwsArgumentError,
      );
      expect((-yen).abs(), yen);
    },
  );

  test('USD base and JPY source round half away from zero', () {
    final rates = BookingRates(Currency.usd, {
      Currency.jpy: BookingRates.decodeRate('1/200'),
    });
    final yen = Money.parse('1', currency: Currency.jpy);
    expect(
      rates.book(yen).baseAmount,
      Money.parse('0.01', currency: Currency.usd),
    );
    expect(
      rates.book(-yen).baseAmount,
      Money.parse('-0.01', currency: Currency.usd),
    );
    expect(Money.parse('1', currency: Currency.cny).currency, Currency.cny);
    expect(
      () => rates.book(Money.parse('1', currency: Currency.cny)),
      throwsArgumentError,
    );
  });

  test(
    'confirmed rate is canonical and never derived from rounded line amounts',
    () {
      final rate = BookingRates.confirmedRate(
        Money.parse('108', currency: Currency.usd),
        Money.parse('722', currency: Currency.cny),
      );
      expect(rate.toString(), '361/54');
      expect(BookingRates.decodeRate(rate.toString()), rate);
      expect(() => BookingRates.decodeRate('722/108'), throwsFormatException);
      expect(
        () => BookingRates(Currency.usd, {Currency.usd: rate}),
        throwsArgumentError,
      );
      expect(
        () => BookingRates(Currency.usd, {Currency.eur: Rational.zero}),
        throwsArgumentError,
      );
    },
  );

  test('stable largest remainders distribute the once-rounded total', () {
    final rates = BookingRates(Currency.usd, {
      Currency.jpy: BookingRates.decodeRate('1/300'),
    });
    final one = Money.parse('1', currency: Currency.jpy);
    final total = rates.book(one + one + one);
    final parts = rates.allocate(total.baseAmount, [one, one, one]);
    expect(parts.map((p) => p.baseAmount.minorUnits), [1, 0, 0]);
    expect(parts.map((p) => p.amount), [one, one, one]);
  });
}
