import 'money.dart';

enum MoneyFormatStyle { exact, plain, compact, tenThousand }

String formatMoney(
  Money money, {
  MoneyFormatStyle style = MoneyFormatStyle.exact,
}) {
  return switch (style) {
    MoneyFormatStyle.exact => money.format(),
    MoneyFormatStyle.plain => _trimTrailingZeros(money.format()),
    MoneyFormatStyle.compact => _formatCompactMoney(money),
    MoneyFormatStyle.tenThousand => _formatTenThousandMoney(money),
  };
}

String _formatTenThousandMoney(Money money) {
  final minorUnitsPerTenThousand = money.currency.scale * 10000;
  final absolute = money.minorUnits.abs();
  if (absolute < minorUnitsPerTenThousand) {
    return _trimTrailingZeros(money.format());
  }
  final whole = absolute ~/ minorUnitsPerTenThousand;
  final remainder = absolute % minorUnitsPerTenThousand;
  final fraction = remainder == 0
      ? ''
      : '.${remainder.toString().padLeft(4 + money.currency.digits, '0').replaceFirst(RegExp(r'0+$'), '')}';
  return '${money.minorUnits < 0 ? '-' : ''}$whole$fraction 万';
}

String _formatCompactMoney(Money money) {
  final minorUnitsPerTenThousand = money.currency.scale * 10000;
  final minorUnitsPerHundredMillion = money.currency.scale * 100000000;
  final minorUnitsPerTrillion = money.currency.scale * 1000000000000;
  final absoluteMinorUnits = money.minorUnits.abs();
  final sign = money.minorUnits < 0 ? '-' : '';

  if (absoluteMinorUnits >= minorUnitsPerTrillion) {
    return '$sign${_formatScaled(absoluteMinorUnits, minorUnitsPerTrillion)}万亿';
  }
  if (absoluteMinorUnits >= minorUnitsPerHundredMillion) {
    final scaled = _roundedHundredths(
      absoluteMinorUnits,
      minorUnitsPerHundredMillion,
    );
    if (scaled >= 10000 * 100) {
      return '$sign${_formatScaled(absoluteMinorUnits, minorUnitsPerTrillion)}万亿';
    }
    return '$sign${_formatRoundedHundredths(scaled)}亿';
  }
  if (absoluteMinorUnits >= minorUnitsPerTenThousand) {
    final scaled = _roundedHundredths(
      absoluteMinorUnits,
      minorUnitsPerTenThousand,
    );
    if (scaled >= 10000 * 100) {
      return '$sign${_formatScaled(absoluteMinorUnits, minorUnitsPerHundredMillion)}亿';
    }
    return '$sign${_formatRoundedHundredths(scaled)}万';
  }

  return _trimTrailingZeros(money.format());
}

String _formatScaled(int minorUnits, int unitMinorUnits) {
  return _formatRoundedHundredths(
    _roundedHundredths(minorUnits, unitMinorUnits),
  );
}

int _roundedHundredths(int minorUnits, int unitMinorUnits) {
  return (minorUnits * 100 + unitMinorUnits ~/ 2) ~/ unitMinorUnits;
}

String _formatRoundedHundredths(int roundedHundredths) {
  final whole = roundedHundredths ~/ 100;
  final fraction = roundedHundredths % 100;
  if (fraction == 0) return '$whole';
  if (fraction % 10 == 0) return '$whole.${fraction ~/ 10}';
  return '$whole.${fraction.toString().padLeft(2, '0')}';
}

String _trimTrailingZeros(String value) {
  return value.replaceFirst(RegExp(r'\.0+$|(?<=\.[0-9])0$'), '');
}
