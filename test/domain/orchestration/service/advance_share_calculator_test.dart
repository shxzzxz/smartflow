import '../../../helper/booking_context_fixtures.dart';
import 'package:test/test.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/domain/ledger/entity/transaction.dart';
import 'package:smartflow/domain/ledger/entity/transaction_group.dart';
import 'package:smartflow/domain/ledger/service/posting/posting_engine.dart';
import 'package:smartflow/domain/ledger/valobj/account_amount_allocation.dart';
import 'package:smartflow/domain/ledger/valobj/posting_instruction.dart';
import 'package:smartflow/domain/orchestration/service/advance_share_calculator.dart';
import 'package:smartflow/domain/orchestration/valobj/advance_enums.dart';

import '../../../helper/sequential_id_generator.dart';

void main() {
  const policy = AdvanceShareCalculator();
  final occurredAt = DateTime(2026, 10, 23);
  final engine = PostingEngine(
    idGenerator: SequentialIdGenerator(prefix: 'share'),
  );

  test('AA full USD refund closes original shares at a different rate', () {
    const total = Money(minorUnits: 10000, currency: Currency.usd);
    final zero = Money.zero(total.currency);
    final categories = singleAllocation(accountId: 'food', amount: total);
    final payments = singleAllocation(accountId: 'cash', amount: total);
    final entry = policy.splitForEntry(
      scenario: AdvanceScenario.aa,
      total: total,
      aaPeopleCount: 2,
      categoryAllocations: categories,
    );
    final parent = engine.createAdvance(
      AdvanceInstruction(
        amount: total,
        advanceAmount: entry.advanceAmount,
        receivableAccountId: 'receivable',
        categoryAllocations: categories,
        selfBorneAllocations: entry.selfBorneAllocations,
        settlementAllocations: payments,
        occurredAt: occurredAt,
        bookingRates: BookingRates(Currency.cny, {
          Currency.usd: BookingRates.decodeRate('7'),
        }),
      ),
    );
    final part = policy.splitForRefund(
      scenario: AdvanceScenario.aa,
      group: TransactionGroup(
        parentTransaction: parent,
        childTransactions: const [],
      ),
      refundAmount: total,
      refundCategoryAllocations: categories,
      aaPeopleCount: 2,
    );
    final refund = engine.createRefund(
      parent: parent,
      instruction: RefundInstruction(
        parentTransactionId: parent.id,
        amount: total,
        categoryAllocations: categories,
        selfBorneAllocations: part.selfBorneAllocations,
        settlementAllocations: payments,
        occurredAt: occurredAt,
        bookingRates: BookingRates(Currency.cny, {
          Currency.usd: BookingRates.decodeRate('36/5'),
        }),
      ),
    );
    expect(parent.baseAmount, _money(70000));
    expect(refund.baseAmount, _money(72000));
    final summary = TransactionGroup(
      parentTransaction: parent,
      childTransactions: [refund],
    ).advanceSummary!;
    expect(summary.outstanding, zero);
    expect(summary.refundableAmount, zero);
    expect(summary.gapAmount, zero);
  });

  test(
    'AA entry derives participant shares and allocates self-borne by category',
    () {
      final share = policy.splitForEntry(
        scenario: AdvanceScenario.aa,
        total: _money(7000),
        aaPeopleCount: 3,
        categoryAllocations: [
          _allocation('food', 4000),
          _allocation('travel', 3000),
        ],
      );

      expect(share.aaPeopleCount, 3);
      expect(share.selfBorneAmount, _money(2332));
      expect(share.advanceAmount, _money(4668));
      expect(_shape(share.selfBorneAllocations), ['food:1332', 'travel:1000']);
    },
  );

  test('AA participant count is recovered from total and advance amount', () {
    expect(
      policy.inferAaPeopleCount(
        total: _money(7000),
        advanceAmount: _money(4668),
      ),
      3,
    );
  });

  test(
    'AA refund recomputes self-borne and advance against remaining total',
    () {
      final group = TransactionGroup(
        parentTransaction: _aaAdvance(engine, occurredAt),
        childTransactions: const [],
      );

      final share = policy.splitForRefund(
        scenario: AdvanceScenario.aa,
        group: group,
        refundAmount: _money(2000),
        aaPeopleCount: 3,
        refundCategoryAllocations: [
          _allocation('food', 1000),
          _allocation('travel', 1000),
        ],
      );

      expect(share.aaPeopleCount, 3);
      expect(share.selfBorneAmount, _money(666));
      expect(share.advanceAmount, _money(1334));
      expect(_shape(share.selfBorneAllocations), ['food:333', 'travel:333']);

      final refund = engine.createRefund(
        instruction: RefundInstruction(
          bookingRates: testBookingRates(),
          parentTransactionId: group.parentTransaction.id,
          amount: _money(2000),
          categoryAllocations: [
            _allocation('food', 1000),
            _allocation('travel', 1000),
          ],
          selfBorneAllocations: share.selfBorneAllocations,
          settlementAllocations: [_allocation('cash', 2000)],
          occurredAt: occurredAt,
        ),
        parent: group.parentTransaction,
      );
      final summary = TransactionGroup(
        parentTransaction: group.parentTransaction,
        childTransactions: [refund],
      ).advanceSummary!;
      expect(summary.refundedAmount, _money(2000));
      expect(summary.advanceRefundedAmount, _money(1334));
      expect(summary.refundableAmount, _money(5000));
      expect(summary.outstanding, _money(3334));
      expect(summary.gapAmount, Money.zero(Currency.cny));
    },
  );

  test('ordinary advance refund keeps the current self-borne ratio', () {
    final parent = engine.createAdvance(
      AdvanceInstruction(
        bookingRates: testBookingRates(),
        amount: _money(7000),
        advanceAmount: _money(5000),
        receivableAccountId: 'receivable',
        categoryAllocations: [
          _allocation('food', 4000),
          _allocation('travel', 3000),
        ],
        selfBorneAllocations: [
          _allocation('food', 1142),
          _allocation('travel', 858),
        ],
        settlementAllocations: [_allocation('cash', 7000)],
        occurredAt: occurredAt,
      ),
    );
    final group = TransactionGroup(
      parentTransaction: parent,
      childTransactions: const [],
    );

    final share = policy.splitForRefund(
      scenario: AdvanceScenario.reimbursement,
      group: group,
      refundAmount: _money(700),
      refundCategoryAllocations: [
        _allocation('food', 400),
        _allocation('travel', 300),
      ],
    );

    expect(share.selfBorneAmount, _money(200));
    expect(share.advanceAmount, _money(500));
    expect(_shape(share.selfBorneAllocations), ['food:114', 'travel:86']);
  });

  test('AA refund uses facts excluding the refund being edited', () {
    final parent = _aaAdvance(engine, occurredAt);
    final refund = engine.createRefund(
      instruction: RefundInstruction(
        bookingRates: testBookingRates(),
        parentTransactionId: parent.id,
        amount: _money(2000),
        categoryAllocations: [
          _allocation('food', 1000),
          _allocation('travel', 1000),
        ],
        selfBorneAllocations: [
          _allocation('food', 333),
          _allocation('travel', 333),
        ],
        settlementAllocations: [_allocation('cash', 2000)],
        occurredAt: occurredAt,
      ),
      parent: parent,
    );
    final group = TransactionGroup(
      parentTransaction: parent,
      childTransactions: [refund],
    );

    final share = policy.splitForRefund(
      scenario: AdvanceScenario.aa,
      group: group,
      refundAmount: _money(1000),
      refundCategoryAllocations: [_allocation('food', 1000)],
      aaPeopleCount: 3,
      excludingRefundTransactionId: refund.id,
    );

    expect(share.selfBorneAmount, _money(332));
    expect(share.advanceAmount, _money(668));
  });
}

Transaction _aaAdvance(PostingEngine engine, DateTime occurredAt) {
  return engine.createAdvance(
    AdvanceInstruction(
      bookingRates: testBookingRates(),
      amount: _money(7000),
      advanceAmount: _money(4668),
      receivableAccountId: 'receivable',
      categoryAllocations: [
        _allocation('food', 4000),
        _allocation('travel', 3000),
      ],
      selfBorneAllocations: [
        _allocation('food', 1332),
        _allocation('travel', 1000),
      ],
      settlementAllocations: [_allocation('cash', 7000)],
      occurredAt: occurredAt,
    ),
  );
}

AccountAmountAllocation _allocation(String accountId, int minorUnits) {
  return AccountAmountAllocation(
    accountId: accountId,
    amount: _money(minorUnits),
  );
}

Money _money(int minorUnits) =>
    Money(minorUnits: minorUnits, currency: Currency.cny);

List<String> _shape(Iterable<AccountAmountAllocation> allocations) {
  return [
    for (final allocation in allocations)
      '${allocation.accountId}:${allocation.amount.minorUnits}',
  ];
}
