import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/ledger/valobj/account_amount_allocation.dart';

void main() {
  group('sumAllocations', () {
    test('rejects empty allocations with and without an expected currency', () {
      expect(() => sumAllocations(const []), throwsArgumentError);
      expect(
        () => sumAllocations(const [], currency: Currency.usd),
        throwsArgumentError,
      );
    });

    test('infers the currency and supports a nonempty zero total', () {
      final allocations = [
        _allocation(125, Currency.usd),
        _allocation(-125, Currency.usd),
      ];
      expect(sumAllocations(allocations), Money.zero(Currency.usd));
    });

    test('enforces the expected currency including on the first amount', () {
      final allocations = [_allocation(125, Currency.usd)];
      expect(
        sumAllocations(allocations, currency: Currency.usd),
        const Money(minorUnits: 125, currency: Currency.usd),
      );
      expect(
        () => sumAllocations(allocations, currency: Currency.cny),
        throwsArgumentError,
      );
    });

    test('rejects mixed currencies with and without an expected currency', () {
      final allocations = [
        _allocation(125, Currency.usd),
        _allocation(25, Currency.cny),
      ];
      expect(() => sumAllocations(allocations), throwsArgumentError);
      expect(
        () => sumAllocations(allocations, currency: Currency.usd),
        throwsArgumentError,
      );
    });

    test('consumes a lazy iterable once', () {
      var reads = 0;
      final allocations = [_allocation(125, Currency.jpy)].map((allocation) {
        reads++;
        return allocation;
      });
      expect(
        sumAllocations(allocations),
        const Money(minorUnits: 125, currency: Currency.jpy),
      );
      expect(reads, 1);
    });

    test('preserves money overflow protection', () {
      expect(
        () => sumAllocations([
          _allocation(0x7fffffffffffffff, Currency.usd),
          _allocation(1, Currency.usd),
        ]),
        throwsRangeError,
      );
    });
  });
}

AccountAmountAllocation _allocation(int minorUnits, Currency currency) =>
    AccountAmountAllocation(
      accountId: 'account',
      amount: Money(minorUnits: minorUnits, currency: currency),
    );
