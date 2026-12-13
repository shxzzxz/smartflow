import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/investment/investment_api.dart';
import 'package:smartflow/application/investment/portfolio/query/investment_security_ref.dart';
import 'package:smartflow/core/money/currency.dart';

InvestmentProduct product(
  InvestmentProductKind kind,
  SecurityExchange? exchange,
) => InvestmentProduct(
  id: 'p',
  code: '000001',
  name: '产品',
  currency: Currency.cny,
  kind: kind,
  exchange: exchange,
);

void main() {
  test(
    'keys isolate kind and exchange; off-exchange identity ignores exchange',
    () {
      final stock = product(InvestmentProductKind.stock, SecurityExchange.szse);
      final fund = product(InvestmentProductKind.fund, SecurityExchange.szse);
      expect(
        investmentSecurityRef(stock, HoldingVenue.exchange)!.cacheKey,
        'stock:000001:SZSE',
      );
      expect(
        investmentSecurityRef(fund, HoldingVenue.exchange)!.cacheKey,
        'fund:000001:SZSE',
      );
      expect(
        investmentSecurityRef(
          product(InvestmentProductKind.fund, SecurityExchange.sse),
          HoldingVenue.exchange,
        )!.cacheKey,
        'fund:000001:SSE',
      );
      expect(
        investmentSecurityRef(fund, HoldingVenue.offExchange)!.cacheKey,
        'fund:000001:off_exchange',
      );
      expect(
        investmentSecurityRef(
          product(InvestmentProductKind.fund, null),
          HoldingVenue.offExchange,
        )!.cacheKey,
        'fund:000001:off_exchange',
      );
      expect(
        investmentSecurityRef(
          product(InvestmentProductKind.stock, null),
          HoldingVenue.exchange,
        ),
        isNull,
      );
      expect(
        investmentSecurityRef(
          product(InvestmentProductKind.fund, null),
          HoldingVenue.exchange,
        ),
        isNull,
      );
    },
  );
}
