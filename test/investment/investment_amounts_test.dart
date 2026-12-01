import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/feature/investment/investment_amounts.dart';

void main() {
  InvestmentAmounts resolve(
    String quantity,
    String total,
    String price, {
    bool opening = false,
  }) => resolveInvestmentAmounts(
    quantity: quantity,
    total: total,
    unitPrice: price,
    opening: opening,
  );

  test(
    'any two values resolve the trade without changing the statement total',
    () {
      for (final terms in [
        resolve('2.5', '3.00', ''),
        resolve('2.5', '', '1.2'),
        resolve('', '3.00', '1.2'),
        resolve('2.5', '3.00', '1.2'),
      ]) {
        expect(terms.quantity, 2500000);
        expect(terms.total.minorUnits, 300);
        expect(terms.unitPrice.toString(), '1.2');
      }
      expect(resolve('3', '10', '').unitPrice.toString(), '3.33333333');
      expect(resolve('2.5', '', '1.234').total.minorUnits, 309);
      expect(resolve('2.5', '3.09', '1.234').total.minorUnits, 309);
      expect(resolve('', '1', '6').quantity, 166667);
    },
  );

  test('invalid input cannot be ignored as a missing third value', () {
    for (final (quantity, total, price) in [
      ('2', '', ''),
      ('', '1', ''),
      ('', '', '1'),
      ('2', '5', '2'),
      ('2', '1', 'abc'),
      ('2', '0', ''),
      ('0', '1', ''),
      ('', '1', '0'),
      ('2', '', '-3'),
      ('0.0000001', '', '3'),
      ('', '1.333', '1'),
      ('', '0.01', '1000000000'),
      ('1', '', '0.0001'),
    ]) {
      expect(
        () => resolve(quantity, total, price),
        throwsFormatException,
        reason: '$quantity, $total, $price',
      );
    }
  });

  test(
    'opening balances may have zero cost but zero unit cost cannot imply a quantity',
    () {
      expect(resolve('3', '0', '', opening: true).unitPrice.toString(), '0');
      expect(resolve('3', '', '0', opening: true).total.minorUnits, 0);
      expect(() => resolve('', '0', '0', opening: true), throwsFormatException);
    },
  );

  test('零期初只需显式填写数量，不接受非零成本，也不放宽成交校验', () {
    for (final (total, price) in [('', ''), ('0', ''), ('', '0'), ('0', '0')]) {
      final terms = resolve('0', total, price, opening: true);
      expect(terms.quantity, 0);
      expect(terms.total.minorUnits, 0);
      expect(terms.unitPrice, isNull);
    }
    expect(() => resolve('0', '1', '', opening: true), throwsFormatException);
    expect(() => resolve('0', '', '1', opening: true), throwsFormatException);
    expect(() => resolve('0', '0', ''), throwsFormatException);
  });
}
