import '../../../application/investment/investment_query_api.dart';

String investmentActivityLabel(
  InvestmentActivityKind kind,
  HoldingVenue venue,
) => switch (kind) {
  InvestmentActivityKind.opening => '期初持仓',
  InvestmentActivityKind.buy => venue == HoldingVenue.offExchange ? '申购' : '买入',
  InvestmentActivityKind.sell =>
    venue == HoldingVenue.offExchange ? '赎回' : '卖出',
  InvestmentActivityKind.dividend => '现金分红',
  InvestmentActivityKind.fee => '记录税费',
  InvestmentActivityKind.rights => '配股认购',
  InvestmentActivityKind.bonus => '送转股',
};
String investmentQuantity(int quantity) {
  final whole = quantity ~/ 1000000;
  final fraction = (quantity % 1000000)
      .toString()
      .padLeft(6, '0')
      .replaceFirst(RegExp(r'0+$'), '');
  return fraction.isEmpty ? '$whole' : '$whole.$fraction';
}

String holdingRoute(HoldingKey key) =>
    '/investment/holding/${key.platformId}/${key.productId}/${key.venue.name}';
