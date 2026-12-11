import 'package:smartflow/core/id/id_generator.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/money/currency.dart';
import '../../entity/account.dart';
import '../../entity/entry.dart';
import '../../entity/transaction.dart';
import '../../entity/transaction_line.dart';
import '../../valobj/account_amount_allocation.dart';
import '../../valobj/ledger_enum.dart';
import '../../valobj/ledger_violation_reason.dart';
import '../../valobj/posting_instruction.dart';
import 'posting_rule.dart';
import 'single_currency_booking.dart';

/// 过账引擎,分两阶段:
///
/// 1. 指令 → 交易分项。需要组上下文(父交易、待核销额)的量由调用方算好后传入。
/// 2. (交易头 + 分项) → 分录。纯查表,只依赖分项、账户类型与已解析的系统科目。
///
/// 引擎自身不解析 `system_key`;规则账户由调用方解析后按 [SystemKey] 传入。
class PostingEngine {
  const PostingEngine({required IdGenerator idGenerator})
    : _idGenerator = idGenerator;

  final IdGenerator _idGenerator;

  /// 阶段二:按过账规则把分项翻译成分录。
  ///
  /// 同一账户的多条腿在此合并净额,零额腿不产生分录——转账手续费由转出账户
  /// 承担,因此转出账户的贷方是转账金额与手续费之和。
  List<Entry> postEntries({
    required String transactionId,
    required BusinessPurpose businessPurpose,
    required Iterable<TransactionLine> lines,
    Map<SystemKey, String> systemAccountIds = const {},
    Map<String, AccountType> accountTypes = const {},
  }) {
    final legs = <({String accountId, int signedMinor, int signedBase})>[];
    final units = <String, Currency>{};
    for (final line in lines) {
      final leg = _legFor(
        businessPurpose: businessPurpose,
        line: line,
        systemAccountIds: systemAccountIds,
        accountTypes: accountTypes,
      );
      if (leg != null) {
        final existing = units.putIfAbsent(
          leg.accountId,
          () => line.amount.currency,
        );
        if (existing != line.amount.currency) {
          throw ArgumentError('One account cannot settle two currencies.');
        }
        legs.add((
          accountId: leg.accountId,
          signedMinor: leg.signedMinor,
          signedBase: leg.signedMinor.sign * line.baseAmount.minorUnits.abs(),
        ));
        if (businessPurpose == BusinessPurpose.transfer &&
            (line.role == TransactionRole.fee ||
                line.role == TransactionRole.discount)) {
          final payer = lines
              .singleWhere((l) => l.role == TransactionRole.settlementOut)
              .accountId!;
          legs.add((
            accountId: payer,
            signedMinor: -leg.signedMinor,
            signedBase: -leg.signedMinor.sign * line.baseAmount.minorUnits,
          ));
        }
      }
    }

    final imbalance = businessPurpose == BusinessPurpose.transfer
        ? 0
        : legs.fold<int>(0, (sum, leg) => sum + leg.signedMinor);
    final baseImbalance = legs.fold(0, (sum, leg) => sum + leg.signedBase);
    if (imbalance != 0) {
      legs.add((
        accountId: _balancingAccountId(
          businessPurpose: businessPurpose,
          lines: lines,
          systemAccountIds: systemAccountIds,
        ),
        signedMinor: -imbalance,
        signedBase: -baseImbalance,
      ));
    }

    final netByAccount = <String, int>{};
    final baseByAccount = <String, int>{};
    final accountOrder = <String>[];
    for (final leg in legs) {
      if (!netByAccount.containsKey(leg.accountId)) {
        accountOrder.add(leg.accountId);
      }
      netByAccount[leg.accountId] =
          (netByAccount[leg.accountId] ?? 0) + leg.signedMinor;
      baseByAccount[leg.accountId] =
          (baseByAccount[leg.accountId] ?? 0) + leg.signedBase;
    }

    return [
      for (final accountId in accountOrder)
        if (netByAccount[accountId] != 0)
          _entry(
            transactionId: transactionId,
            accountId: accountId,
            direction: netByAccount[accountId]! > 0
                ? EntryDirection.debit
                : EntryDirection.credit,
            amount: Money(
              currency: units[accountId] ?? lines.first.amount.currency,
              minorUnits: netByAccount[accountId]!.abs(),
            ),
            baseAmount: Money(
              currency: lines.first.baseAmount.currency,
              minorUnits: baseByAccount[accountId]!.abs(),
            ),
          ),
    ];
  }

  Transaction create(
    PostingInstruction instruction, {
    Map<SystemKey, String> systemAccountIds = const {},
  }) {
    return switch (instruction) {
      ExpenseInstruction i => createExpense(i),
      IncomeInstruction i => createIncome(i),
      AdvanceInstruction i => createAdvance(i),
      TransferInstruction i => createTransfer(
        i,
        systemAccountIds: systemAccountIds,
      ),
      RepaymentInstruction i => createRepayment(
        i,
        systemAccountIds: systemAccountIds,
      ),
      BorrowingInstruction i => createBorrowing(i),
      LendingInstruction i => createLending(i),
      ReceivableCollectionInstruction i => createReceivableCollection(
        i,
        systemAccountIds: systemAccountIds,
      ),
      BadDebtInstruction i => createBadDebt(
        i,
        systemAccountIds: systemAccountIds,
      ),
      DebtReliefInstruction i => createDebtRelief(
        i,
        systemAccountIds: systemAccountIds,
      ),
    };
  }

  Transaction createExpense(ExpenseInstruction instruction) {
    if (instruction.amount.minorUnits <= 0) {
      return LedgerViolationReason.expenseAmountNotPositive.throwException(
        message: 'Expense amount must be positive.',
      );
    }
    _validateAllocations(
      total: instruction.amount,
      allocations: instruction.categoryAllocations,
    );
    _validateAllocations(
      total: instruction.amount,
      allocations: instruction.settlementAllocations,
    );
    final transactionId = _idGenerator.newId();
    var lineNo = 1;
    return _posted(
      Transaction(
        bookId: instruction.bookId,
        id: transactionId,
        businessPurpose: BusinessPurpose.dailyExpense,
        bookingRates: instruction.bookingRates,
        occurredAt: instruction.occurredAt,
        postedAt: instruction.postedAt,
        primaryAmount: instruction.amount,
        counterpartyId: instruction.counterpartyId,
        note: instruction.note,
        isExcludedFromStats: instruction.isExcludedFromStats,
        isExcludedFromBudget: instruction.isExcludedFromBudget,
        sourceKind: instruction.sourceKind,
        ownership: instruction.ownership,
        lines: [
          for (final allocation in instruction.categoryAllocations)
            _line(
              transactionId: transactionId,
              lineNo: lineNo++,
              role: TransactionRole.category,
              accountId: allocation.accountId,
              amount: allocation.amount,
            ),
          for (final allocation in instruction.settlementAllocations)
            _line(
              transactionId: transactionId,
              lineNo: lineNo++,
              role: TransactionRole.settlementOut,
              accountId: allocation.accountId,
              amount: allocation.amount,
            ),
        ],
      ),
    );
  }

  Transaction createIncome(IncomeInstruction instruction) {
    if (instruction.amount.minorUnits <= 0) {
      return LedgerViolationReason.incomeAmountNotPositive.throwException(
        message: 'Income amount must be positive.',
      );
    }
    _validateAllocations(
      total: instruction.amount,
      allocations: instruction.categoryAllocations,
    );
    _validateAllocations(
      total: instruction.amount,
      allocations: instruction.settlementAllocations,
    );
    final transactionId = _idGenerator.newId();
    var lineNo = 1;
    return _posted(
      Transaction(
        bookId: instruction.bookId,
        id: transactionId,
        businessPurpose: BusinessPurpose.dailyIncome,
        bookingRates: instruction.bookingRates,
        occurredAt: instruction.occurredAt,
        postedAt: instruction.postedAt,
        primaryAmount: instruction.amount,
        counterpartyId: instruction.counterpartyId,
        note: instruction.note,
        isExcludedFromStats: instruction.isExcludedFromStats,
        isExcludedFromBudget: instruction.isExcludedFromBudget,
        sourceKind: instruction.sourceKind,
        ownership: instruction.ownership,
        lines: [
          for (final allocation in instruction.categoryAllocations)
            _line(
              transactionId: transactionId,
              lineNo: lineNo++,
              role: TransactionRole.category,
              accountId: allocation.accountId,
              amount: allocation.amount,
            ),
          for (final allocation in instruction.settlementAllocations)
            _line(
              transactionId: transactionId,
              lineNo: lineNo++,
              role: TransactionRole.settlementIn,
              accountId: allocation.accountId,
              amount: allocation.amount,
            ),
        ],
      ),
    );
  }

  Transaction createAdvance(AdvanceInstruction instruction) {
    if (instruction.amount.minorUnits <= 0 ||
        instruction.advanceAmount.minorUnits <= 0 ||
        instruction.advanceAmount.minorUnits > instruction.amount.minorUnits) {
      return LedgerViolationReason.advanceAmountNotPositive.throwException(
        message:
            'Advance amount must be positive and no greater than the '
            'transaction amount.',
      );
    }
    final selfBorneAmount = instruction.amount - instruction.advanceAmount;
    _validateAllocations(
      total: instruction.amount,
      allocations: instruction.categoryAllocations,
    );
    if (selfBorneAmount.minorUnits == 0) {
      if (instruction.selfBorneAllocations.isNotEmpty) {
        return LedgerViolationReason.allocationTotalMismatch.throwException(
          message: 'Self-borne allocations require an expense amount.',
        );
      }
    } else {
      _validateAllocations(
        total: selfBorneAmount,
        allocations: instruction.selfBorneAllocations,
      );
    }
    _validateAllocations(
      total: instruction.amount,
      allocations: instruction.settlementAllocations,
    );
    final transactionId = _idGenerator.newId();
    var lineNo = 1;
    return _posted(
      Transaction(
        bookId: instruction.bookId,
        id: transactionId,
        businessPurpose: BusinessPurpose.advance,
        bookingRates: instruction.bookingRates,
        occurredAt: instruction.occurredAt,
        postedAt: instruction.postedAt,
        primaryAmount: instruction.amount,
        counterpartyId: instruction.counterpartyId,
        note: instruction.note,
        isExcludedFromStats: instruction.isExcludedFromStats,
        isExcludedFromBudget: instruction.isExcludedFromBudget,
        sourceKind: instruction.sourceKind,
        ownership: instruction.ownership,
        lines: [
          // 分类分项保存整笔交易分类事实，不直接产生分录。
          for (final allocation in instruction.categoryAllocations)
            _line(
              transactionId: transactionId,
              lineNo: lineNo++,
              role: TransactionRole.advanceExpenseCategory,
              accountId: allocation.accountId,
              amount: allocation.amount,
            ),
          // 自承担部分才形成实际支出分录；其余支付金额形成垫付应收。
          for (final allocation in instruction.selfBorneAllocations)
            _line(
              transactionId: transactionId,
              lineNo: lineNo++,
              role: TransactionRole.advanceSelfBorne,
              accountId: allocation.accountId,
              amount: allocation.amount,
            ),
          _line(
            transactionId: transactionId,
            lineNo: lineNo++,
            role: TransactionRole.receivable,
            accountId: instruction.receivableAccountId,
            amount: instruction.advanceAmount,
          ),
          for (final allocation in instruction.settlementAllocations)
            _line(
              transactionId: transactionId,
              lineNo: lineNo++,
              role: TransactionRole.settlementOut,
              accountId: allocation.accountId,
              amount: allocation.amount,
            ),
        ],
      ),
    );
  }

  Transaction createRefund({
    required RefundInstruction instruction,
    required Transaction parent,
  }) {
    if (parent.primaryAmount.currency != instruction.amount.currency) {
      throw ArgumentError('Refund currency must match parent.');
    }
    if (instruction.amount.minorUnits <= 0) {
      return LedgerViolationReason.refundAmountNotPositive.throwException(
        message: 'Refund amount must be positive.',
      );
    }
    final categoryAllocations = instruction.categoryAllocations.isNotEmpty
        ? instruction.categoryAllocations
        : _singleRefundCategoryAllocation(parent, instruction.amount);
    final reimbursable = parent.businessPurpose == BusinessPurpose.advance;
    if (!reimbursable || categoryAllocations.isNotEmpty) {
      _validateAllocations(
        total: instruction.amount,
        allocations: categoryAllocations,
      );
    }
    _validateAllocations(
      total: instruction.amount,
      allocations: instruction.settlementAllocations,
    );
    final receivableAccountId = reimbursable
        ? parent.accountOf(TransactionRole.receivable)
        : null;
    if (reimbursable && receivableAccountId == null) {
      return LedgerViolationReason.advanceInstructionUnresolvable
          .throwException(message: 'Refund receivable account is missing.');
    }
    final selfBorneAllocations = reimbursable
        ? instruction.selfBorneAllocations
        : const <AccountAmountAllocation>[];
    if (selfBorneAllocations.isNotEmpty) {
      for (final allocation in selfBorneAllocations) {
        if (allocation.amount.minorUnits <= 0) {
          return LedgerViolationReason.allocationAmountNotPositive
              .throwException();
        }
      }
      if (!allocationsFitAvailable(
        requested: selfBorneAllocations,
        available: categoryAllocations,
      )) {
        return LedgerViolationReason.allocationExceedsAvailable
            .throwException();
      }
    }
    final selfBorneRefundAmount = selfBorneAllocations.isEmpty
        ? Money.zero(instruction.amount.currency)
        : sumAllocations(selfBorneAllocations);
    if (selfBorneRefundAmount.minorUnits > instruction.amount.minorUnits) {
      return LedgerViolationReason.allocationTotalMismatch.throwException();
    }
    final advanceRefundAmount = instruction.amount - selfBorneRefundAmount;
    final transactionId = _idGenerator.newId();
    var lineNo = 1;
    return _posted(
      Transaction(
        bookId: instruction.bookId,
        id: transactionId,
        parentTransactionId: parent.id,
        businessPurpose: BusinessPurpose.refund,
        bookingRates: instruction.bookingRates,
        occurredAt: instruction.occurredAt,
        postedAt: instruction.postedAt,
        primaryAmount: instruction.amount,
        counterpartyId: instruction.counterpartyId,
        note: instruction.note,
        isExcludedFromStats: parent.isExcludedFromStats,
        isExcludedFromBudget: parent.isExcludedFromBudget,
        sourceKind: parent.sourceKind,
        ownership: parent.ownership,
        lines: [
          for (final allocation in instruction.settlementAllocations)
            _line(
              transactionId: transactionId,
              lineNo: lineNo++,
              role: TransactionRole.settlementIn,
              accountId: allocation.accountId,
              amount: allocation.amount,
            ),
          for (final allocation in categoryAllocations)
            _line(
              transactionId: transactionId,
              lineNo: lineNo++,
              role: reimbursable
                  ? TransactionRole.advanceExpenseCategory
                  : TransactionRole.refundOffset,
              accountId: allocation.accountId,
              amount: allocation.amount,
            ),
          for (final allocation in selfBorneAllocations)
            _line(
              transactionId: transactionId,
              lineNo: lineNo++,
              role: TransactionRole.advanceSelfBorne,
              accountId: allocation.accountId,
              amount: allocation.amount,
            ),
          if (reimbursable && advanceRefundAmount.minorUnits > 0)
            _line(
              transactionId: transactionId,
              lineNo: lineNo++,
              role: TransactionRole.receivable,
              accountId: receivableAccountId,
              amount: advanceRefundAmount,
            ),
        ],
      ),
    );
  }

  Transaction createTransfer(
    TransferInstruction instruction, {
    Map<SystemKey, String> systemAccountIds = const {},
  }) {
    final fee = instruction.feeAmount;
    final discount = instruction.discountAmount;
    final outgoing = instruction.amount, incoming = instruction.incomingAmount;
    final rates = instruction.bookingRates;
    if (outgoing.currency == incoming.currency && outgoing != incoming) {
      LedgerViolationReason.allocationTotalMismatch.throwException();
    }
    if ((fee != null && fee.currency != outgoing.currency) ||
        (discount != null && discount.currency != outgoing.currency)) {
      throw ArgumentError('Fee and discount must use the outgoing currency.');
    }
    final hasFee = fee != null && fee.minorUnits > 0;
    final hasDiscount = discount != null && discount.minorUnits > 0;
    if (instruction.amount.minorUnits <= 0) {
      return LedgerViolationReason.transferAmountNotPositive.throwException(
        message: 'Transfer amount must be positive.',
      );
    }
    _validateAllocations(
      total: instruction.amount,
      allocations: instruction.outgoingAllocations,
    );
    _validateAllocations(
      total: incoming,
      allocations: instruction.incomingAllocations,
    );
    final outgoingAccountIds = {
      for (final allocation in instruction.outgoingAllocations)
        allocation.accountId,
    };
    final incomingAccountIds = {
      for (final allocation in instruction.incomingAllocations)
        allocation.accountId,
    };
    if (outgoingAccountIds.intersection(incomingAccountIds).isNotEmpty) {
      return LedgerViolationReason.transferAccountsMustDiffer.throwException(
        message: 'Transfer source and target accounts must not overlap.',
      );
    }
    if (fee != null && fee.minorUnits < 0) {
      return LedgerViolationReason.transferFeeNegative.throwException(
        message: 'Transfer fee cannot be negative.',
      );
    }
    if (discount != null && discount.minorUnits < 0) {
      return LedgerViolationReason.transferDiscountNegative.throwException(
        message: 'Transfer discount cannot be negative.',
      );
    }
    if (hasDiscount && discount.minorUnits > instruction.amount.minorUnits) {
      return LedgerViolationReason.transferDiscountExceedsAmount.throwException(
        message: 'Transfer discount cannot exceed the transfer amount.',
      );
    }
    if (hasFee && instruction.outgoingAllocations.length != 1) {
      return LedgerViolationReason.transferFeeRequiresSingleOutgoingAccount
          .throwException();
    }
    if (hasDiscount && instruction.outgoingAllocations.length != 1) {
      return LedgerViolationReason.transferDiscountRequiresSingleOutgoingAccount
          .throwException();
    }
    if (hasFee && systemAccountIds[SystemKey.feeExpense] == null) {
      return LedgerViolationReason.transferFeeAccountRequired.throwException(
        message: 'Transfer fee account is required.',
      );
    }
    if (hasDiscount && systemAccountIds[SystemKey.discountIncome] == null) {
      return LedgerViolationReason.transferDiscountAccountRequired
          .throwException(message: 'Transfer discount account is required.');
    }
    final actualOutflow =
        instruction.amount +
        (fee ?? Money.zero(outgoing.currency)) -
        (discount ?? Money.zero(outgoing.currency));
    if (actualOutflow.minorUnits <= 0) {
      return LedgerViolationReason.transferActualOutflowNotPositive
          .throwException(message: 'Transfer actual outflow must be positive.');
    }

    final transactionId = _idGenerator.newId();
    var lineNo = 1;
    final bookedOut = rates.book(outgoing).baseAmount,
        bookedIn = rates.book(incoming).baseAmount;
    final difference = bookedIn - bookedOut;
    Iterable<TransactionLine> principal(
      List<AccountAmountAllocation> allocations,
      Money total,
      TransactionRole role,
    ) sync* {
      final parts = rates.allocate(total, [
        for (final a in allocations) a.amount,
      ]);
      for (var i = 0; i < parts.length; i++) {
        yield _line(
          transactionId: transactionId,
          lineNo: lineNo++,
          role: role,
          accountId: allocations[i].accountId,
          amount: parts[i].amount,
          baseAmount: parts[i].baseAmount,
        );
      }
    }

    return _posted(
      Transaction(
        bookId: instruction.bookId,
        id: transactionId,
        businessPurpose: BusinessPurpose.transfer,
        bookingRates: rates,
        baseAmount: bookedOut,
        occurredAt: instruction.occurredAt,
        postedAt: instruction.postedAt,
        primaryAmount: instruction.amount,
        counterpartyId: instruction.counterpartyId,
        note: instruction.note,
        isExcludedFromStats: instruction.isExcludedFromStats,
        isExcludedFromBudget: instruction.isExcludedFromBudget,
        ownership: instruction.ownership,
        sourceKind: instruction.sourceKind,
        lines: [
          ...principal(
            instruction.outgoingAllocations,
            bookedOut,
            TransactionRole.settlementOut,
          ),
          ...principal(
            instruction.incomingAllocations,
            bookedIn,
            TransactionRole.settlementIn,
          ),
          if (difference.minorUnits != 0)
            _line(
              transactionId: transactionId,
              lineNo: lineNo++,
              role: difference.minorUnits > 0
                  ? TransactionRole.exchangeGain
                  : TransactionRole.exchangeLoss,
              amount: difference.abs(),
            ),
          if (hasFee)
            _line(
              transactionId: transactionId,
              lineNo: lineNo++,
              role: TransactionRole.fee,
              amount: fee,
              baseAmount: rates.book(fee).baseAmount,
            ),
          if (hasDiscount)
            _line(
              transactionId: transactionId,
              lineNo: lineNo,
              role: TransactionRole.discount,
              amount: discount,
              baseAmount: rates.book(discount).baseAmount,
            ),
        ],
      ),
      systemAccountIds: systemAccountIds,
    );
  }

  Transaction createAdvanceCollection({
    required AdvanceCollectionInstruction instruction,
    required Transaction advance,
  }) {
    if (instruction.amount.minorUnits <= 0) {
      return LedgerViolationReason.advanceAmountNotPositive.throwException(
        message: 'Receipt amount must be positive.',
      );
    }
    _validateAllocations(
      total: instruction.amount,
      allocations: instruction.settlementAllocations,
    );
    final ownership = advance.ownership ?? instruction.ownership;
    final transactionId = _idGenerator.newId();
    var lineNo = 1;
    return _posted(
      Transaction(
        bookId: instruction.bookId,
        id: transactionId,
        parentTransactionId: advance.id,
        businessPurpose: BusinessPurpose.advanceCollection,
        bookingRates: instruction.bookingRates,
        occurredAt: instruction.occurredAt,
        postedAt: instruction.postedAt,
        primaryAmount: instruction.amount,
        counterpartyId: instruction.counterpartyId,
        note: instruction.note,
        isExcludedFromStats: advance.isExcludedFromStats,
        isExcludedFromBudget: advance.isExcludedFromBudget,
        sourceKind: advance.sourceKind,
        ownership: ownership,
        lines: [
          for (final allocation in instruction.settlementAllocations)
            _line(
              transactionId: transactionId,
              lineNo: lineNo++,
              role: TransactionRole.settlementIn,
              accountId: allocation.accountId,
              amount: allocation.amount,
            ),
          _line(
            transactionId: transactionId,
            lineNo: lineNo++,
            role: TransactionRole.receivable,
            accountId: instruction.receivableAccountId,
            amount: instruction.amount,
          ),
        ],
      ),
    );
  }

  Transaction createRepayment(
    RepaymentInstruction instruction, {
    Map<SystemKey, String> systemAccountIds = const {},
  }) {
    if (instruction.principal.minorUnits < 0) {
      return LedgerViolationReason.repaymentPrincipalNotPositive.throwException(
        message: 'Repayment principal cannot be negative.',
      );
    }
    final interest = instruction.interest;
    final fee = instruction.fee;
    final discount = instruction.discount;
    final hasInterest = interest != null && interest.minorUnits > 0;
    final hasFee = fee != null && fee.minorUnits > 0;
    final hasDiscount = discount != null && discount.minorUnits > 0;
    if (hasInterest && systemAccountIds[SystemKey.interestExpense] == null) {
      return LedgerViolationReason.repaymentInterestAccountMissing
          .throwException(
            message: 'Interest expense system account is required.',
          );
    }
    if (hasFee && systemAccountIds[SystemKey.feeExpense] == null) {
      return LedgerViolationReason.repaymentFeeAccountMissing.throwException(
        message: 'Fee expense system account is required.',
      );
    }
    if (hasDiscount && systemAccountIds[SystemKey.discountIncome] == null) {
      return LedgerViolationReason.repaymentDiscountAccountMissing
          .throwException(
            message: 'Discount income system account is required.',
          );
    }
    final totalPaid =
        instruction.principal +
        (hasInterest ? interest : Money.zero(instruction.principal.currency)) +
        (hasFee ? fee : Money.zero(instruction.principal.currency)) -
        (hasDiscount ? discount : Money.zero(instruction.principal.currency));
    if (totalPaid.minorUnits <= 0) {
      return LedgerViolationReason.repaymentTotalPaidNotPositive.throwException(
        message: 'Repayment total paid must be positive.',
      );
    }

    var lineNo = 1;
    final transactionId = _idGenerator.newId();
    return _posted(
      Transaction(
        bookId: instruction.bookId,
        id: transactionId,
        businessPurpose: BusinessPurpose.debtRepayment,
        bookingRates: instruction.bookingRates,
        occurredAt: instruction.occurredAt,
        postedAt: instruction.postedAt,
        primaryAmount: totalPaid,
        counterpartyId: instruction.counterpartyId,
        note: instruction.note,
        isExcludedFromStats: false,
        isExcludedFromBudget: false,
        sourceKind: instruction.sourceKind,
        ownership: instruction.ownership,
        lines: [
          _line(
            transactionId: transactionId,
            lineNo: lineNo++,
            role: TransactionRole.liability,
            accountId: instruction.liabilityAccountId,
            amount: instruction.principal,
          ),
          if (hasInterest)
            _line(
              transactionId: transactionId,
              lineNo: lineNo++,
              role: TransactionRole.interest,
              amount: interest,
            ),
          if (hasFee)
            _line(
              transactionId: transactionId,
              lineNo: lineNo++,
              role: TransactionRole.fee,
              amount: fee,
            ),
          if (hasDiscount)
            _line(
              transactionId: transactionId,
              lineNo: lineNo++,
              role: TransactionRole.discount,
              amount: discount,
            ),
          _line(
            transactionId: transactionId,
            lineNo: lineNo++,
            role: TransactionRole.settlementOut,
            accountId: instruction.paidFromAccountId,
            amount: totalPaid,
          ),
        ],
      ),
      systemAccountIds: systemAccountIds,
    );
  }

  Transaction createBorrowing(BorrowingInstruction instruction) {
    if (instruction.amount.minorUnits <= 0) {
      return LedgerViolationReason.borrowingAmountNotPositive.throwException(
        message: 'Borrowing amount must be positive.',
      );
    }
    final transactionId = _idGenerator.newId();
    return _posted(
      Transaction(
        bookId: instruction.bookId,
        id: transactionId,
        businessPurpose: BusinessPurpose.borrowing,
        bookingRates: instruction.bookingRates,
        occurredAt: instruction.occurredAt,
        postedAt: instruction.postedAt,
        primaryAmount: instruction.amount,
        counterpartyId: instruction.counterpartyId,
        note: instruction.note,
        isExcludedFromStats: false,
        isExcludedFromBudget: false,
        sourceKind: instruction.sourceKind,
        ownership: instruction.ownership,
        lines: [
          _line(
            transactionId: transactionId,
            lineNo: 1,
            role: TransactionRole.liability,
            accountId: instruction.liabilityAccountId,
            amount: instruction.amount,
          ),
          _line(
            transactionId: transactionId,
            lineNo: 2,
            role: TransactionRole.settlementIn,
            accountId: instruction.receiveAccountId,
            amount: instruction.amount,
          ),
        ],
      ),
    );
  }

  Transaction createLending(LendingInstruction instruction) {
    if (instruction.amount.minorUnits <= 0) {
      return LedgerViolationReason.lendingAmountNotPositive.throwException();
    }
    final transactionId = _idGenerator.newId();
    return _posted(
      Transaction(
        bookId: instruction.bookId,
        id: transactionId,
        businessPurpose: BusinessPurpose.lending,
        bookingRates: instruction.bookingRates,
        occurredAt: instruction.occurredAt,
        postedAt: instruction.postedAt,
        primaryAmount: instruction.amount,
        counterpartyId: instruction.counterpartyId,
        note: instruction.note,
        isExcludedFromStats: false,
        isExcludedFromBudget: false,
        sourceKind: instruction.sourceKind,
        lines: [
          _line(
            transactionId: transactionId,
            lineNo: 1,
            role: TransactionRole.receivable,
            accountId: instruction.receivableAccountId,
            amount: instruction.amount,
          ),
          _line(
            transactionId: transactionId,
            lineNo: 2,
            role: TransactionRole.settlementOut,
            accountId: instruction.paidFromAccountId,
            amount: instruction.amount,
          ),
        ],
      ),
    );
  }

  Transaction createReceivableCollection(
    ReceivableCollectionInstruction instruction, {
    Map<SystemKey, String> systemAccountIds = const {},
  }) {
    if (instruction.principal.minorUnits <= 0 ||
        instruction.interest.minorUnits < 0) {
      return LedgerViolationReason.receivableCollectionAmountInvalid
          .throwException();
    }
    final hasInterest = instruction.interest.minorUnits > 0;
    if (hasInterest && systemAccountIds[SystemKey.interestIncome] == null) {
      return LedgerViolationReason.interestIncomeAccountMissing
          .throwException();
    }
    final total = instruction.principal + instruction.interest;
    final transactionId = _idGenerator.newId();
    return _posted(
      Transaction(
        bookId: instruction.bookId,
        id: transactionId,
        businessPurpose: BusinessPurpose.receivableCollection,
        bookingRates: instruction.bookingRates,
        occurredAt: instruction.occurredAt,
        postedAt: instruction.postedAt,
        primaryAmount: total,
        counterpartyId: instruction.counterpartyId,
        note: instruction.note,
        isExcludedFromStats: false,
        isExcludedFromBudget: false,
        sourceKind: instruction.sourceKind,
        lines: [
          _line(
            transactionId: transactionId,
            lineNo: 1,
            role: TransactionRole.receivable,
            accountId: instruction.receivableAccountId,
            amount: instruction.principal,
          ),
          if (hasInterest)
            _line(
              transactionId: transactionId,
              lineNo: 2,
              role: TransactionRole.interest,
              amount: instruction.interest,
            ),
          _line(
            transactionId: transactionId,
            lineNo: hasInterest ? 3 : 2,
            role: TransactionRole.settlementIn,
            accountId: instruction.receiveAccountId,
            amount: total,
          ),
        ],
      ),
      systemAccountIds: systemAccountIds,
    );
  }

  Transaction createBadDebt(
    BadDebtInstruction instruction, {
    Map<SystemKey, String> systemAccountIds = const {},
  }) {
    if (instruction.amount.minorUnits <= 0) {
      return LedgerViolationReason.badDebtAmountNotPositive.throwException();
    }
    final transactionId = _idGenerator.newId();
    return _posted(
      Transaction(
        bookId: instruction.bookId,
        id: transactionId,
        businessPurpose: BusinessPurpose.badDebt,
        bookingRates: instruction.bookingRates,
        occurredAt: instruction.occurredAt,
        postedAt: instruction.postedAt,
        primaryAmount: instruction.amount,
        counterpartyId: instruction.counterpartyId,
        note: instruction.note,
        isExcludedFromStats: instruction.isExcludedFromStats,
        isExcludedFromBudget: instruction.isExcludedFromBudget,
        sourceKind: instruction.sourceKind,
        lines: [
          _line(
            transactionId: transactionId,
            lineNo: 1,
            role: TransactionRole.receivable,
            accountId: instruction.receivableAccountId,
            amount: instruction.amount,
          ),
        ],
      ),
      systemAccountIds: systemAccountIds,
    );
  }

  Transaction createDebtRelief(
    DebtReliefInstruction instruction, {
    Map<SystemKey, String> systemAccountIds = const {},
  }) {
    if (instruction.amount.minorUnits <= 0) {
      return LedgerViolationReason.debtReliefAmountNotPositive.throwException();
    }
    final transactionId = _idGenerator.newId();
    return _posted(
      Transaction(
        bookId: instruction.bookId,
        id: transactionId,
        businessPurpose: BusinessPurpose.debtRelief,
        bookingRates: instruction.bookingRates,
        occurredAt: instruction.occurredAt,
        postedAt: instruction.postedAt,
        primaryAmount: instruction.amount,
        counterpartyId: instruction.counterpartyId,
        note: instruction.note,
        isExcludedFromStats: instruction.isExcludedFromStats,
        isExcludedFromBudget: false,
        sourceKind: instruction.sourceKind,
        lines: [
          _line(
            transactionId: transactionId,
            lineNo: 1,
            role: TransactionRole.liability,
            accountId: instruction.liabilityAccountId,
            amount: instruction.amount,
          ),
        ],
      ),
      systemAccountIds: systemAccountIds,
    );
  }

  Transaction createOpeningBalance({
    required OpeningBalanceInstruction instruction,
    required Account account,
    required String equityAccountId,
  }) {
    if (account.archivedAt != null) {
      return LedgerViolationReason.accountArchived.throwException(
        message: 'Cannot initialize archived account.',
      );
    }
    if (instruction.amount.minorUnits == 0) {
      return LedgerViolationReason.openingBalanceZero.throwException(
        message: 'Opening balance amount cannot be zero.',
      );
    }
    final transactionId = _idGenerator.newId();
    return _posted(
      Transaction(
        bookId: instruction.bookId,
        id: transactionId,
        businessPurpose: BusinessPurpose.openingBalance,
        bookingRates: instruction.bookingRates,
        occurredAt: instruction.occurredAt,
        postedAt: instruction.postedAt,
        primaryAmount: instruction.amount.abs(),
        counterpartyId: instruction.counterpartyId,
        note: instruction.note,
        isExcludedFromStats: false,
        isExcludedFromBudget: false,
        sourceKind: instruction.sourceKind,
        lines: [
          // 带符号:方向由符号与账户类型共同决定,符号单独不足以判断。
          _line(
            transactionId: transactionId,
            lineNo: 1,
            role: TransactionRole.openingBalance,
            accountId: account.id,
            amount: instruction.amount,
          ),
        ],
      ),
      systemAccountIds: {SystemKey.openingBalance: equityAccountId},
      accountTypes: {account.id: account.type},
    );
  }

  Transaction createBalanceAdjustment({
    required BalanceAdjustmentInstruction instruction,
    required Account account,
    required Money signedDelta,
    required String equityAccountId,
  }) {
    final transactionId = _idGenerator.newId();
    return _posted(
      Transaction(
        bookId: instruction.bookId,
        id: transactionId,
        businessPurpose: BusinessPurpose.balanceAdjustment,
        ownership: instruction.ownership,
        bookingRates: instruction.bookingRates,
        occurredAt: instruction.occurredAt,
        primaryAmount: signedDelta.abs(),
        counterpartyId: instruction.counterpartyId,
        note: instruction.note,
        isExcludedFromStats: false,
        isExcludedFromBudget: false,
        sourceKind: SourceKind.manual,
        lines: [
          _line(
            transactionId: transactionId,
            lineNo: 1,
            role: TransactionRole.balanceAdjustment,
            accountId: account.id,
            amount: signedDelta,
          ),
        ],
      ),
      systemAccountIds: {SystemKey.openingBalance: equityAccountId},
      accountTypes: {account.id: account.type},
    );
  }

  Transaction createAdvanceSettlement({
    required AdvanceSettlementInstruction instruction,
    required Transaction advance,
    required Money outstanding,
    required String? gapIncomeAccountId,
    String? badDebtExpenseAccountId,
  }) {
    final actual = instruction.actualReceivedAmount;
    if (actual.minorUnits < 0) {
      return LedgerViolationReason.advanceSettlementAmountNegative
          .throwException(message: 'Received amount cannot be negative.');
    }
    final gap = actual - outstanding;
    if (gap.minorUnits > 0 && gapIncomeAccountId == null) {
      return LedgerViolationReason.advanceCompensationIncomeRequired
          .throwException(message: 'Gap income account is required.');
    }
    _validateAllocations(
      total: actual,
      allocations: instruction.settlementAllocations,
      allowZeroTotal: true,
    );
    final gapExpenseAllocations = instruction.gapExpenseAllocations;
    if (gap.minorUnits < 0) {
      if (instruction.shortfallKind == AdvanceShortfallKind.badDebt) {
        if (gapExpenseAllocations.isNotEmpty) {
          return LedgerViolationReason.allocationTotalMismatch.throwException(
            message: 'Bad-debt shortfalls use the system bad-debt account.',
          );
        }
        if (badDebtExpenseAccountId == null) {
          return LedgerViolationReason.badDebtExpenseAccountMissing
              .throwException(message: 'Bad debt expense account is required.');
        }
      } else {
        _validateAllocations(total: -gap, allocations: gapExpenseAllocations);
      }
    } else if (gapExpenseAllocations.isNotEmpty) {
      return LedgerViolationReason.allocationTotalMismatch.throwException(
        message: 'Shortfall allocations require an advance shortfall.',
      );
    }
    final ownership = advance.ownership ?? instruction.ownership;
    if (ownership == null) {
      return LedgerViolationReason.advanceInstructionUnresolvable
          .throwException(message: 'Advance ownership is required.');
    }

    final transactionId = _idGenerator.newId();
    var lineNo = 1;
    return _posted(
      Transaction(
        bookId: instruction.bookId,
        id: transactionId,
        parentTransactionId: advance.id,
        businessPurpose: BusinessPurpose.advanceSettlement,
        bookingRates: instruction.bookingRates,
        occurredAt: instruction.occurredAt,
        postedAt: instruction.postedAt,
        // 主金额表达垫付结清的实际到账,未收到现金时就是 0。
        primaryAmount: actual,
        counterpartyId: instruction.counterpartyId,
        note: instruction.note,
        isExcludedFromStats: advance.isExcludedFromStats,
        isExcludedFromBudget: advance.isExcludedFromBudget,
        sourceKind: advance.sourceKind,
        ownership: ownership,
        lines: [
          // 一分未收时金额为零,但收款账户仍是用户给出的事实,必须留痕。
          for (final allocation in instruction.settlementAllocations)
            _line(
              transactionId: transactionId,
              lineNo: lineNo++,
              role: TransactionRole.settlementIn,
              accountId: allocation.accountId,
              amount: allocation.amount,
            ),
          if (outstanding.minorUnits > 0)
            _line(
              transactionId: transactionId,
              lineNo: lineNo++,
              role: TransactionRole.receivable,
              accountId: instruction.receivableAccountId,
              amount: outstanding,
            ),
          if (gap.minorUnits > 0)
            _line(
              transactionId: transactionId,
              lineNo: lineNo++,
              role: TransactionRole.advanceCompensationIncome,
              amount: gap,
            ),
          if (gap.minorUnits < 0 &&
              instruction.shortfallKind == AdvanceShortfallKind.badDebt)
            _line(
              transactionId: transactionId,
              lineNo: lineNo++,
              role: TransactionRole.advanceBadDebtExpense,
              amount: -gap,
            ),
          if (gap.minorUnits < 0 &&
              instruction.shortfallKind == AdvanceShortfallKind.selfBorne)
            for (final allocation in gapExpenseAllocations)
              _line(
                transactionId: transactionId,
                lineNo: lineNo++,
                role: TransactionRole.advanceSelfBorne,
                accountId: allocation.accountId,
                amount: allocation.amount,
              ),
        ],
      ),
      systemAccountIds: {
        SystemKey.advanceCompensationIncome: ?gapIncomeAccountId,
        SystemKey.badDebtExpense: ?badDebtExpenseAccountId,
      },
    );
  }

  void _validateAllocations({
    required Money total,
    required List<AccountAmountAllocation> allocations,
    bool allowZeroTotal = false,
  }) {
    if (allocations.isEmpty) {
      LedgerViolationReason.allocationRequired.throwException();
    }
    final zeroTotal = total.minorUnits == 0;
    for (final allocation in allocations) {
      final valid = zeroTotal && allowZeroTotal
          ? allocation.amount.minorUnits == 0 && allocations.length == 1
          : allocation.amount.minorUnits > 0;
      if (!valid) {
        LedgerViolationReason.allocationAmountNotPositive.throwException();
      }
    }
    if (sumAllocations(allocations) != total) {
      LedgerViolationReason.allocationTotalMismatch.throwException();
    }
  }

  List<AccountAmountAllocation> _singleRefundCategoryAllocation(
    Transaction parent,
    Money amount,
  ) {
    final role = parent.businessPurpose == BusinessPurpose.advance
        ? TransactionRole.advanceExpenseCategory
        : TransactionRole.category;
    final categories = parent.linesOf(role).toList();
    if (categories.length != 1) return const [];
    return singleAllocation(
      accountId: categories.single.accountId!,
      amount: amount,
    );
  }

  Transaction _posted(
    Transaction draft, {
    Map<SystemKey, String> systemAccountIds = const {},
    Map<String, AccountType> accountTypes = const {},
  }) {
    if (draft.businessPurpose == BusinessPurpose.openingBalance ||
        draft.businessPurpose == BusinessPurpose.balanceAdjustment) {
      final line = draft.lines.single;
      final booked = draft.bookingRates.book(line.amount);
      draft = draft.copyWith(
        baseAmount: booked.baseAmount.abs(),
        lines: [
          TransactionLine(
            id: line.id,
            transactionId: line.transactionId,
            lineNo: line.lineNo,
            role: line.role,
            accountId: line.accountId,
            amount: line.amount,
            baseAmount: booked.baseAmount,
          ),
        ],
      );
    } else if (draft.businessPurpose != BusinessPurpose.transfer) {
      draft = bookSingleCurrency(draft);
    }
    final transaction = draft.copyWith(
      entries: postEntries(
        transactionId: draft.id,
        businessPurpose: draft.businessPurpose,
        lines: draft.lines,
        systemAccountIds: systemAccountIds,
        accountTypes: accountTypes,
      ),
    );
    transaction.validateSelf();
    return transaction;
  }

  ({String accountId, int signedMinor})? _legFor({
    required BusinessPurpose businessPurpose,
    required TransactionLine line,
    required Map<SystemKey, String> systemAccountIds,
    required Map<String, AccountType> accountTypes,
  }) {
    if (line.amount.minorUnits == 0) return null;

    final accountId = roleCarriesAccount(line.role)
        ? line.accountId
        : systemAccountIds[systemKeyForRole(
            businessPurpose: businessPurpose,
            role: line.role,
          )];
    if (accountId == null) {
      return LedgerViolationReason.postingSystemAccountMissing.throwException(
        message: 'No account resolved for role ${line.role.name}.',
      );
    }

    if (roleAmountIsSigned(line.role)) {
      final accountType = accountTypes[accountId];
      if (accountType == null) {
        return LedgerViolationReason.postingAccountTypeMissing.throwException(
          message:
              'Account type of $accountId is required for ${line.role.name}.',
        );
      }
      return (
        accountId: accountId,
        signedMinor: _signed(
          directionForBalanceDelta(
            accountType: accountType,
            deltaMinor: line.amount.minorUnits,
          ),
          line.amount.minorUnits.abs(),
        ),
      );
    }

    final direction = entryDirectionFor(
      businessPurpose: businessPurpose,
      role: line.role,
    );
    if (direction == null) return null;
    return (
      accountId: accountId,
      signedMinor: _signed(direction, line.amount.minorUnits),
    );
  }

  String _balancingAccountId({
    required BusinessPurpose businessPurpose,
    required Iterable<TransactionLine> lines,
    required Map<SystemKey, String> systemAccountIds,
  }) {
    final accountId = switch (balancingAccountFor(businessPurpose)) {
      SystemBalancingAccount(:final systemKey) => systemAccountIds[systemKey],
      LineBalancingAccount(:final role) =>
        lines.where((line) => line.role == role).firstOrNull?.accountId,
      null => null,
    };
    if (accountId == null) {
      return LedgerViolationReason.entriesNotBalanced.throwException(
        message:
            'No balancing account for ${businessPurpose.name}; '
            'debit and credit do not match.',
      );
    }
    return accountId;
  }

  int _signed(EntryDirection direction, int amountMinor) =>
      direction == EntryDirection.debit ? amountMinor : -amountMinor;

  TransactionLine _line({
    required String transactionId,
    required int lineNo,
    required TransactionRole role,
    required Money amount,
    Money? baseAmount,
    String? accountId,
  }) {
    return TransactionLine(
      id: _idGenerator.newId(),
      transactionId: transactionId,
      lineNo: lineNo,
      role: role,
      accountId: accountId,
      amount: amount,
      baseAmount: baseAmount,
    );
  }

  Entry _entry({
    required String transactionId,
    required String accountId,
    required EntryDirection direction,
    required Money amount,
    required Money baseAmount,
  }) {
    return Entry(
      id: _idGenerator.newId(),
      transactionId: transactionId,
      accountId: accountId,
      direction: direction,
      amount: amount,
      baseAmount: baseAmount,
    );
  }
}
