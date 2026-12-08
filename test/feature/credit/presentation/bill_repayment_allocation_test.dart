import 'package:smartflow/core/money/currency.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/credit/valobj/bill_enums.dart';
import 'package:smartflow/domain/credit/valobj/repayment_amount_breakdown.dart';
import 'package:smartflow/feature/credit/presentation/bill_repayment_allocation.dart';

void main() {
  test(
    'fifo suggests fee interest principal across installment before consumption',
    () {
      final allocator = BillRepaymentAllocator(
        lines: [
          _line(
            'consumption',
            BillItemType.consumption,
            principal: 100,
            interest: 20,
            fee: 20,
          ),
          _line(
            'installment',
            BillItemType.installment,
            principal: 90,
            interest: 40,
            fee: 20,
          ),
        ],
      );

      final review = allocator.suggest(
        mode: BillRepaymentAllocationMode.fifo,
        amount: _breakdown(principal: 100, interest: 50, fee: 30),
      );

      final byId = _byId(review.allocations);
      expect(
        byId['installment']!.allocated.fee,
        const Money(minorUnits: 20, currency: Currency.cny),
      );
      expect(
        byId['consumption']!.allocated.fee,
        const Money(minorUnits: 10, currency: Currency.cny),
      );
      expect(
        byId['installment']!.allocated.interest,
        const Money(minorUnits: 40, currency: Currency.cny),
      );
      expect(
        byId['consumption']!.allocated.interest,
        const Money(minorUnits: 10, currency: Currency.cny),
      );
      expect(
        byId['installment']!.allocated.principal,
        const Money(minorUnits: 90, currency: Currency.cny),
      );
      expect(
        byId['consumption']!.allocated.principal,
        const Money(minorUnits: 10, currency: Currency.cny),
      );
      expect(review.hasOverAllocation, false);
    },
  );

  test('equal suggestion splits principal and keeps cent remainder stable', () {
    final allocator = BillRepaymentAllocator(
      lines: [
        _line('a', BillItemType.consumption, principal: 100),
        _line('b', BillItemType.consumption, principal: 100),
      ],
    );

    final review = allocator.suggest(
      mode: BillRepaymentAllocationMode.equal,
      amount: _breakdown(principal: 101),
    );

    final byId = _byId(review.allocations);
    expect(
      byId['a']!.allocated.principal,
      const Money(minorUnits: 51, currency: Currency.cny),
    );
    expect(
      byId['b']!.allocated.principal,
      const Money(minorUnits: 50, currency: Currency.cny),
    );
    expect(review.unallocated.principal, Money.zero(Currency.cny));
  });

  test('equal suggestion does not over-distribute tiny amounts', () {
    final allocator = BillRepaymentAllocator(
      lines: [
        _line('a', BillItemType.consumption, principal: 100),
        _line('b', BillItemType.consumption, principal: 100),
        _line('c', BillItemType.consumption, principal: 100),
      ],
    );

    final review = allocator.suggest(
      mode: BillRepaymentAllocationMode.equal,
      amount: _breakdown(principal: 2),
    );

    final byId = _byId(review.allocations);
    expect(
      byId['a']!.allocated.principal,
      const Money(minorUnits: 1, currency: Currency.cny),
    );
    expect(
      byId['b']!.allocated.principal,
      const Money(minorUnits: 1, currency: Currency.cny),
    );
    expect(byId.containsKey('c'), false);
    expect(
      review.totalAllocated.principal,
      const Money(minorUnits: 2, currency: Currency.cny),
    );
  });

  test(
    'suggestions cap at remaining amounts and leave overflow unallocated',
    () {
      final allocator = BillRepaymentAllocator(
        lines: [
          _line('a', BillItemType.consumption, principal: 100),
          _line('b', BillItemType.consumption, principal: 50),
        ],
      );

      final review = allocator.suggest(
        mode: BillRepaymentAllocationMode.fifo,
        amount: _breakdown(principal: 500),
      );

      expect(
        review.totalAllocated.principal,
        const Money(minorUnits: 150, currency: Currency.cny),
      );
      expect(
        review.unallocated.principal,
        const Money(minorUnits: 350, currency: Currency.cny),
      );
      expect(review.hasOverAllocation, false);
    },
  );

  test('manual mode preserves over-allocation and returns warning', () {
    final allocator = BillRepaymentAllocator(
      lines: [_line('a', BillItemType.consumption, principal: 100)],
    );

    final review = allocator.suggest(
      mode: BillRepaymentAllocationMode.manual,
      amount: _breakdown(principal: 120),
      manualAllocations: [
        BillRepaymentAllocationDraft(
          billItemId: 'a',
          allocated: const RepaymentAmountBreakdown(
            principal: Money(minorUnits: 120, currency: Currency.cny),
            interest: Money(minorUnits: 0, currency: Currency.cny),
            fee: Money(minorUnits: 0, currency: Currency.cny),
            discount: Money(minorUnits: 0, currency: Currency.cny),
          ),
        ),
      ],
    );

    expect(
      review.allocations.single.allocated.principal,
      const Money(minorUnits: 120, currency: Currency.cny),
    );
    expect(review.hasOverAllocation, true);
    expect(review.warningMessage, isNotNull);
  });
}

BillRepaymentAllocationLine _line(
  String id,
  BillItemType type, {
  int principal = 0,
  int interest = 0,
  int fee = 0,
  RepaymentAmountBreakdown alreadyAllocated = const RepaymentAmountBreakdown(
    principal: Money(minorUnits: 0, currency: Currency.cny),
    interest: Money(minorUnits: 0, currency: Currency.cny),
    fee: Money(minorUnits: 0, currency: Currency.cny),
    discount: Money(minorUnits: 0, currency: Currency.cny),
  ),
}) {
  return BillRepaymentAllocationLine(
    billItemId: id,
    itemType: type,
    expected: _breakdown(principal: principal, interest: interest, fee: fee),
    alreadyAllocated: alreadyAllocated,
  );
}

Map<String, BillRepaymentAllocationDraft> _byId(
  List<BillRepaymentAllocationDraft> allocations,
) {
  return {
    for (final allocation in allocations) allocation.billItemId: allocation,
  };
}

RepaymentAmountBreakdown _breakdown({
  int principal = 0,
  int interest = 0,
  int fee = 0,
  int discount = 0,
}) {
  return RepaymentAmountBreakdown(
    principal: Money(minorUnits: principal, currency: Currency.cny),
    interest: Money(minorUnits: interest, currency: Currency.cny),
    fee: Money(minorUnits: fee, currency: Currency.cny),
    discount: Money(minorUnits: discount, currency: Currency.cny),
  );
}
