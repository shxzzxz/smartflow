enum DataProvider {
  eastmoney('eastmoney', '东方财富'),
  xueqiu('xueqiu', '雪球'),
  sina('sina', '新浪财经'),
  eastmoneyFund('eastmoney_fund', '天天基金'),
  tencent('tencent', '腾讯财经'),
  yahoo('yahoo', 'Yahoo Finance'),
  chinamoney('chinamoney', '中国货币网'),
  safe('safe', '国家外汇管理局');

  const DataProvider(this.code, this.label);
  final String code;
  final String label;
}
