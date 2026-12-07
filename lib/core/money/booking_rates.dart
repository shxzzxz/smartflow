import 'package:rational/rational.dart';

import 'currency.dart';
import 'money.dart';

class LedgerAmount {
  const LedgerAmount(this.amount, this.baseAmount);
  final Money amount;
  final Money baseAmount;
}

class BookingRates {
  BookingRates(this.baseCurrency, [Map<Currency, Rational> rates = const {}])
    : rates = Map.unmodifiable({baseCurrency: Rational.one, ...rates}) {
    if (this.rates[baseCurrency] != Rational.one ||
        this.rates.values.any((r) => r.signum <= 0)) {
      throw ArgumentError(
        'Booking rates must be positive, with base rate one.',
      );
    }
  }

  final Currency baseCurrency;
  final Map<Currency, Rational> rates;

  bool isBase(Currency currency) => currency == baseCurrency;

  factory BookingRates.baseOnly(Currency baseCurrency) =>
      BookingRates(baseCurrency);

  static Rational decodeRate(String text) {
    final match = RegExp(
      r'^([1-9][0-9]*)(?:/([1-9][0-9]*))?$',
    ).firstMatch(text);
    if (match == null) throw FormatException('Invalid booking rate: $text');
    final value = Rational(
      BigInt.parse(match[1]!),
      BigInt.parse(match[2] ?? '1'),
    );
    if (value.toString() != text) {
      throw FormatException('Non-canonical booking rate: $text');
    }
    return value;
  }

  Rational rateFor(Currency currency) =>
      rates[currency] ??
      (throw ArgumentError(
        'Missing rate: ${currency.code} -> ${baseCurrency.code}',
      ));

  static Rational confirmedRate(Money original, Money base) {
    if (original.minorUnits <= 0 || base.minorUnits <= 0) {
      throw ArgumentError('Confirmed amounts must be positive.');
    }
    return base.major.toRational() / original.major.toRational();
  }

  LedgerAmount book(Money original) {
    final exact =
        original.major.toRational() *
        rateFor(original.currency) *
        Rational.fromInt(baseCurrency.scale);
    return LedgerAmount(
      original,
      Money.fromExactMinor(exact.round(), baseCurrency),
    );
  }

  /// Allocate a previously rounded total, retaining original order on ties.
  List<LedgerAmount> allocate(Money baseTotal, List<Money> parts) {
    if (baseTotal.currency != baseCurrency ||
        baseTotal.minorUnits < 0 ||
        parts.any(
          (p) => p.currency != parts.first.currency || p.minorUnits < 0,
        )) {
      throw ArgumentError('Invalid allocation units or sign.');
    }
    if (parts.isNotEmpty) rateFor(parts.first.currency);
    final total = parts.fold(
      BigInt.zero,
      (n, p) => n + BigInt.from(p.minorUnits),
    );
    if (total == BigInt.zero) {
      if (baseTotal.minorUnits != 0) {
        throw ArgumentError('Missing allocation weights.');
      }
      return [for (final p in parts) LedgerAmount(p, baseTotal)];
    }
    final numerators = [
      for (final p in parts)
        BigInt.from(p.minorUnits) * BigInt.from(baseTotal.minorUnits),
    ];
    final amounts = [for (final n in numerators) (n ~/ total).toInt()];
    final order = List.generate(parts.length, (i) => i)
      ..sort((a, b) {
        final byRemainder = (numerators[b] % total).compareTo(
          numerators[a] % total,
        );
        return byRemainder == 0 ? a.compareTo(b) : byRemainder;
      });
    final left = baseTotal.minorUnits - amounts.fold<int>(0, (a, b) => a + b);
    for (final i in order.take(left)) {
      amounts[i]++;
    }
    return [
      for (var i = 0; i < parts.length; i++)
        LedgerAmount(
          parts[i],
          Money(minorUnits: amounts[i], currency: baseCurrency),
        ),
    ];
  }
}
