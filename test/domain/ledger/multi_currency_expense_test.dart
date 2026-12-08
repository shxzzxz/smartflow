import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/ledger/entity/account.dart';
import 'package:smartflow/domain/ledger/service/posting/posting_engine.dart';
import 'package:smartflow/domain/ledger/valobj/account_amount_allocation.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_enum.dart';
import 'package:smartflow/domain/ledger/valobj/posting_instruction.dart';
import '../../helper/sequential_id_generator.dart';

void main() {
  test(
    'a nonzero original entry with zero base impacts only the original balance',
    () {
      final yen = Money.parse('1', currency: Currency.jpy);
      final rates = BookingRates(Currency.usd, {
        Currency.jpy: BookingRates.decodeRate('1/300'),
      });
      final engine = PostingEngine(idGenerator: SequentialIdGenerator());
      final tx = engine.createExpense(
        ExpenseInstruction(
          amount: yen + yen,
          categoryAllocations: singleAllocation(
            accountId: 'food',
            amount: yen + yen,
          ),
          settlementAllocations: [
            for (final id in ['first', 'second'])
              AccountAmountAllocation(accountId: id, amount: yen),
          ],
          bookingRates: rates,
          occurredAt: DateTime(2026),
        ),
      );
      expect(tx.baseAmount, Money.parse('0.01', currency: Currency.usd));
      final zero = tx.entries.singleWhere((e) => e.accountId == 'second');
      expect(zero.baseAmount, Money.zero(Currency.usd));
      final account = Account(
        id: 'second',
        name: 'JPY',
        type: AccountType.asset,
        balance: yen,
      );
      account.applyEntryImpact(zero);
      expect(account.balance, Money.zero(Currency.jpy));
      account.removeEntryImpact(zero);
      expect(account.balance, yen);
      final wrong = Account(
        id: 'second',
        name: 'CNY',
        type: AccountType.asset,
        balance: Money.zero(Currency.cny),
      );
      expect(() => wrong.applyEntryImpact(zero), throwsArgumentError);
      expect(wrong.balance, Money.zero(Currency.cny));
    },
  );
}
