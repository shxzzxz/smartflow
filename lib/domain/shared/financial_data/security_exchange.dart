/// Stable exchange identifiers shared by product facts and market queries.
enum SecurityExchange {
  sse('SSE', '上海证券交易所'),
  szse('SZSE', '深圳证券交易所'),
  bse('BSE', '北京证券交易所'),
  hkex('HKEX', '香港交易所'),
  nasdaq('NASDAQ', '纳斯达克'),
  nyse('NYSE', '纽约证券交易所'),
  amex('AMEX', '美国证券交易所');

  const SecurityExchange(this.code, this.label);
  final String code;
  final String label;

  static SecurityExchange parse(String code) => values.firstWhere(
    (exchange) => exchange.code == code,
    orElse: () => throw FormatException('Unknown security exchange: $code'),
  );
}
