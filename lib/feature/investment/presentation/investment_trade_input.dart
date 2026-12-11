import 'package:decimal/decimal.dart';
import 'package:rational/rational.dart';
import '../../../application/investment/investment_command_api.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';

({int quantity, Money amount}) resolveInvestmentTrade({
  required String quantity,
  required String total,
  required String price,
  required Currency currency,
  required bool opening,
}) {
  Rational? parse(String text) {
    if (text.trim().isEmpty) return null;
    final d = Decimal.tryParse(text.trim());
    if (d == null || d < Decimal.zero) invalidInvestment('数量、总额和单价必须是有效的非负数字。');
    return d.toRational();
  }

  var q = parse(quantity);
  final t = parse(total);
  final p = parse(price);
  Money money(Rational amount) => Money.fromExactMinor(
    (amount * Rational.fromInt(currency.scale)).round(),
    currency,
  );
  if (q != null && !(q * Rational.fromInt(1000000)).isInteger) {
    invalidInvestment('数量最多保留六位小数。');
  }
  if (t != null && Money.tryParse(total.trim(), currency: currency) == null) {
    invalidInvestment('总额超出币种最小单位精度。');
  }
  if (opening &&
      q != null &&
      (q == Rational.zero || t == Rational.zero || (t == null && p == null))) {
    if ((q == Rational.zero && t != null && t != Rational.zero) ||
        (p != null && p != Rational.zero)) {
      invalidInvestment();
    }
    return (
      quantity: (q * Rational.fromInt(1000000)).round().toInt(),
      amount: Money.zero(currency),
    );
  }
  if ([q, t, p].where((v) => v != null).length < 2) {
    invalidInvestment('数量、总额、单价请至少填写两项。');
  }
  if (q == null) {
    if (p == Rational.zero) invalidInvestment('单价必须大于零。');
    q = Rational(
      (t! / p! * Rational.fromInt(1000000)).round(),
      BigInt.from(1000000),
    );
  }
  final amount = t == null ? money(q * p!) : money(t);
  if (t != null && p != null && money(q * p) != amount) {
    invalidInvestment('数量、单价与总额不一致，请核对对账单。');
  }
  final units = (q * Rational.fromInt(1000000)).round();
  if (BigInt.from(units.toInt()) != units) invalidInvestment('数量超出范围。');
  return (quantity: units.toInt(), amount: amount);
}
