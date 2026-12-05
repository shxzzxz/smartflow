/// Currency in which a public quote is expressed, independent of ledger amounts.
enum QuoteCurrency {
  cny('CNY'),
  usd('USD'),
  hkd('HKD');

  const QuoteCurrency(this.code);
  final String code;
}
