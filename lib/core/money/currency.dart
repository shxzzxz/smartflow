enum Currency {
  cny('CNY', '人民币', '¥'),
  usd('USD', '美元', r'$'),
  hkd('HKD', '港元', r'HK$'),
  jpy('JPY', '日元', 'JP¥', 0),
  eur('EUR', '欧元', '€'),
  gbp('GBP', '英镑', '£'),
  sgd('SGD', '新加坡元', r'S$'),
  krw('KRW', '韩元', '₩', 0),
  thb('THB', '泰铢', '฿'),
  aud('AUD', '澳元', r'A$');

  const Currency(this.code, this.label, this.prefix, [this.digits = 2]);

  final String code;
  final String label;
  final String prefix;
  final int digits;

  int get scale => digits == 0 ? 1 : 100;

  static Currency parse(String code) => values.firstWhere(
    (c) => c.code == code,
    orElse: () => throw FormatException('Unknown currency: $code'),
  );
}

/// Shared by all books. This is not a user preference.
const ledgerBaseCurrency = Currency.cny;

/// Default for intake without a source currency, independent of the ledger.
const defaultInputCurrency = Currency.cny;
