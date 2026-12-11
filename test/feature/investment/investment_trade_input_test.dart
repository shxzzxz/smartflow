import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/feature/investment/presentation/investment_trade_input.dart';

void main() {
  test(
    'statement total remains exact when quantity and displayed unit price are rounded',
    () {
      final result = resolveInvestmentTrade(
        quantity: '3',
        total: '100',
        price: '',
        currency: Currency.usd,
        opening: false,
      );
      expect(result.quantity, 3000000);
      expect(result.amount.minorUnits, 10000);
      final inferred = resolveInvestmentTrade(
        quantity: '',
        total: '100',
        price: '33.333333',
        currency: Currency.usd,
        opening: false,
      );
      expect(inferred.quantity, 3000000);
      expect(inferred.amount.minorUnits, 10000);
    },
  );
  test(
    'invalid text, three-field mismatch and excessive quantity precision are rejected',
    () {
      for (final values in [
        ('bad', '100', '2'),
        ('2', '100', '3'),
        ('1.0000001', '100', ''),
      ]) {
        expect(
          () => resolveInvestmentTrade(
            quantity: values.$1,
            total: values.$2,
            price: values.$3,
            currency: Currency.cny,
            opening: false,
          ),
          throwsA(isA<AppException>()),
        );
      }
      final zero = resolveInvestmentTrade(
        quantity: '0',
        total: '',
        price: '',
        currency: Currency.cny,
        opening: true,
      );
      expect((zero.quantity, zero.amount.minorUnits), (0, 0));
      final free = resolveInvestmentTrade(
        quantity: '12',
        total: '0',
        price: '',
        currency: Currency.cny,
        opening: true,
      );
      expect((free.quantity, free.amount.minorUnits), (12000000, 0));
    },
  );
}
