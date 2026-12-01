import 'package:decimal/decimal.dart';

import '../../core/money/money.dart';
import '../../domain/investment/portfolio.dart';

typedef InvestmentAmounts = ({int quantity, Money total, Decimal? unitPrice});

/// Resolve the two statement values the user supplied; the calculated unit
/// price is for display only and is never used to reconstruct a stored total.
InvestmentAmounts resolveInvestmentAmounts({
  required String quantity,
  required String total,
  required String unitPrice,
  required bool opening,
}) {
  final totalLabel = opening ? '持仓总成本' : '成交总额';
  final priceLabel = opening ? '成本单价' : '成交单价';
  Decimal? read(String text, String label) {
    text = text.trim();
    if (text.isEmpty) return null;
    final value = _decimalInput.hasMatch(text) ? Decimal.tryParse(text) : null;
    if (value == null || (!opening && value == Decimal.zero)) {
      throw FormatException('请输入有效的$label');
    }
    return value;
  }

  final q = read(quantity, '数量');
  final a = read(total, totalLabel);
  final p = read(unitPrice, priceLabel);
  if (opening && q == Decimal.zero) {
    if ((a != null && a != Decimal.zero) || (p != null && p != Decimal.zero)) {
      throw const FormatException('期初数量为零时，成本须留空或填零');
    }
    return (quantity: 0, total: Money.zero(), unitPrice: null);
  }
  if ([q, a, p].whereType<Decimal>().length < 2) {
    throw FormatException('数量、$totalLabel、$priceLabel至少填写两项');
  }
  if (a != null && !a.shift(2).isInteger) {
    throw FormatException('$totalLabel最多保留两位小数');
  }
  if (q == null && p == Decimal.zero) {
    throw const FormatException('单价为零时请填写数量');
  }
  final micros = q == null
      ? (a!.shift(6) / p!).round()
      : BigInt.from(investmentQuantity(q.toString()));
  if (micros <= BigInt.zero || !micros.isValidInt) {
    throw const FormatException('数量超出可记录范围');
  }
  final units = Decimal.fromBigInt(micros).shift(-6);
  final computed = p == null ? null : (units * p).round(scale: 2);
  if (q != null && a != null && p != null && computed != a) {
    throw FormatException('$totalLabel与数量 × $priceLabel不一致');
  }
  final major = a ?? computed!;
  if ((!opening && major == Decimal.zero) ||
      !major.shift(2).toBigInt().isValidInt) {
    throw FormatException('$totalLabel超出可记录范围');
  }
  final quantityMicros = micros.toInt();
  final money = Money.fromMajor(major);
  return (
    quantity: quantityMicros,
    total: money,
    unitPrice: p ?? (quantity: quantityMicros, cost: money.minorUnits).unitCost,
  );
}

final _decimalInput = RegExp(r'^(?:\d+(?:\.\d*)?|\.\d+)$');
