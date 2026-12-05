import 'package:decimal/decimal.dart';

import 'currency.dart';

class Money implements Comparable<Money> {
  const Money({required this.minorUnits, this.currency = defaultInputCurrency});

  factory Money.zero([Currency currency = defaultInputCurrency]) {
    return Money(minorUnits: 0, currency: currency);
  }

  factory Money.fromMajor(
    Decimal amount, {
    Currency currency = defaultInputCurrency,
  }) {
    final minor = amount.shift(currency.digits);
    if (!minor.isInteger) {
      throw FormatException('Invalid precision for ${currency.code}: $amount');
    }

    return Money.fromExactMinor(minor.toBigInt(), currency);
  }

  factory Money.fromExactMinor(BigInt minor, Currency currency) {
    final value = minor.toInt();
    if (BigInt.from(value) != minor) {
      throw RangeError('Money exceeds integer range: $minor');
    }
    return Money(minorUnits: value, currency: currency);
  }

  factory Money.parse(
    String amount, {
    Currency currency = defaultInputCurrency,
  }) {
    return Money.fromMajor(Decimal.parse(amount.trim()), currency: currency);
  }

  static Money? tryParse(
    String? amount, {
    Currency currency = defaultInputCurrency,
  }) {
    if (amount == null) return null;
    try {
      return Money.parse(amount, currency: currency);
    } on RangeError {
      return null;
    } on FormatException {
      return null;
    }
  }

  final int minorUnits;
  final Currency currency;

  Decimal get major => Decimal.fromInt(minorUnits).shift(-currency.digits);

  void _requireSameCurrency(Money other) {
    if (currency != other.currency) {
      throw ArgumentError(
        'Currency mismatch: ${currency.code} and ${other.currency.code}',
      );
    }
  }

  Money operator +(Money other) {
    _requireSameCurrency(other);
    return Money.fromExactMinor(
      BigInt.from(minorUnits) + BigInt.from(other.minorUnits),
      currency,
    );
  }

  Money operator -(Money other) {
    _requireSameCurrency(other);
    return Money.fromExactMinor(
      BigInt.from(minorUnits) - BigInt.from(other.minorUnits),
      currency,
    );
  }

  Money operator -() {
    return Money.fromExactMinor(-BigInt.from(minorUnits), currency);
  }

  Money abs() {
    return minorUnits < 0 ? -this : this;
  }

  String format() {
    return major.toStringAsFixed(currency.digits);
  }

  @override
  int compareTo(Money other) {
    _requireSameCurrency(other);
    return minorUnits.compareTo(other.minorUnits);
  }

  @override
  bool operator ==(Object other) {
    return other is Money &&
        other.currency == currency &&
        other.minorUnits == minorUnits;
  }

  @override
  int get hashCode => Object.hash(currency, minorUnits);

  @override
  String toString() => format();
}
