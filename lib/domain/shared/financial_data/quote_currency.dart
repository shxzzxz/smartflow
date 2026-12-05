/// Currency in which a public quote is expressed, independent of ledger amounts.
enum QuoteCurrency {
  cny('CNY'),
  usd('USD'),
  hkd('HKD'),
  jpy('JPY'),
  eur('EUR'),
  gbp('GBP'),
  sgd('SGD'),
  krw('KRW'),
  thb('THB'),
  aud('AUD');

  const QuoteCurrency(this.code);
  final String code;
  static QuoteCurrency parse(String code) => values.firstWhere(
    (c) => c.code == code,
    orElse: () => throw FormatException('Unknown quote currency: $code'),
  );
}
