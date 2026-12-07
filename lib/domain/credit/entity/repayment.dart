import '../../../core/error/app_exception.dart';
import '../valobj/credit_error_code.dart';
import '../valobj/repayment_amount_breakdown.dart';
import '../valobj/repayment_enums.dart';

class Repayment {
  Repayment({
    required this.id,
    required this.repaymentType,
    required this.targetType,
    required this.targetId,
    required List<RepaymentItem> items,
    required DateTime repaymentDate,
    this.transactionId,
    this.generatedContractId,
    this.createdAt,
  }) : _items = List.unmodifiable(items),
       _repaymentDate = repaymentDate {
    _ensureValid();
  }

  final String id;
  final RepaymentType repaymentType;
  final RepaymentTargetType targetType;
  final String targetId;
  final DateTime? createdAt;
  String? transactionId;
  final String? generatedContractId;
  DateTime _repaymentDate;
  List<RepaymentItem> _items;

  List<RepaymentItem> get items => _items;

  /// 还款发生的业务时间；关联交易的交易时间由信贷用例同步维护。
  DateTime get repaymentDate => _repaymentDate;

  void validateTarget() {
    final valid = switch (repaymentType) {
      RepaymentType.bill ||
      RepaymentType.installment => targetType == RepaymentTargetType.bill,
      RepaymentType.prepayment => targetType == RepaymentTargetType.contract,
      RepaymentType.unattributed => targetType == RepaymentTargetType.account,
    };
    if (!valid) {
      throw BusinessException(
        CreditErrorCode.repaymentInvalidCommand,
        message: 'Repayment type does not match target type.',
      );
    }
  }

  RepaymentAmountBreakdown totalAllocated() {
    final currency = _items.isEmpty
        ? RepaymentAmountBreakdown.zero.principal.currency
        : _items.first.allocated.principal.currency;
    return _items.fold(
      RepaymentAmountBreakdown.zeroFor(currency),
      (sum, item) => sum + item.allocated,
    );
  }

  void validateAgainstLedgerTransaction(
    RepaymentAmountBreakdown transactionParts,
  ) {
    if (transactionId == null) return;
    if (totalAllocated() != transactionParts) {
      throw BusinessException(
        CreditErrorCode.repaymentInvalidCommand,
        message: 'Repayment allocations do not match ledger transaction.',
      );
    }
  }

  void replaceItems(List<RepaymentItem> nextItems) {
    _items = List.unmodifiable(nextItems);
    _ensureItemsValid();
    ensureBillItemReferences();
  }

  /// 用户提交须纠正历史上因账单刷新而解除的明细关联。
  void ensureBillItemReferences() {
    if (targetType == RepaymentTargetType.bill &&
        _items.any((item) => item.billItemId == null)) {
      throw BusinessException(
        CreditErrorCode.repaymentInvalidCommand,
        message: '存在无明细分项，请先纠正还款分摊',
      );
    }
  }

  /// 来源明细消失时只解除关联，保留分项身份、金额与还款事实。
  bool detachBillItems(Set<String> removedIds) {
    if (!_items.any((item) => removedIds.contains(item.billItemId))) {
      return false;
    }
    _items = List.unmodifiable([
      for (final item in _items)
        if (!removedIds.contains(item.billItemId))
          item
        else
          RepaymentItem(
            id: item.id,
            repaymentId: item.repaymentId,
            allocated: item.allocated,
            createdAt: item.createdAt,
          ),
    ]);
    return true;
  }

  void reviseRepaymentDate(DateTime value) {
    _repaymentDate = value;
  }

  void _ensureValid() {
    validateTarget();
    if (repaymentType == RepaymentType.installment &&
        (generatedContractId == null || generatedContractId!.trim().isEmpty)) {
      throw BusinessException(
        CreditErrorCode.repaymentInvalidCommand,
        message: 'Bill conversion repayment must reference its contract.',
      );
    }
    if (repaymentType != RepaymentType.installment &&
        generatedContractId != null) {
      throw BusinessException(
        CreditErrorCode.repaymentInvalidCommand,
        message: 'Only bill conversion repayment can generate a contract.',
      );
    }
    if (repaymentType == RepaymentType.installment && transactionId != null) {
      throw BusinessException(
        CreditErrorCode.repaymentInvalidCommand,
        message:
            'Bill conversion installment repayment must not have ledger transaction.',
      );
    }
    if (repaymentType == RepaymentType.unattributed && transactionId == null) {
      throw BusinessException(
        CreditErrorCode.repaymentInvalidCommand,
        message: 'Unattributed repayment must have ledger transaction.',
      );
    }
    _ensureItemsValid();
  }

  void _ensureItemsValid() {
    if (_items.isEmpty) {
      throw BusinessException(
        CreditErrorCode.repaymentInvalidCommand,
        message: 'Repayment must have at least one item.',
      );
    }

    for (final item in _items) {
      if (item.repaymentId != id) {
        throw BusinessException(
          CreditErrorCode.repaymentInvalidCommand,
          message: 'Repayment item belongs to another repayment.',
        );
      }
      if (item.allocated.hasNegativePart) {
        throw BusinessException(
          CreditErrorCode.repaymentInvalidCommand,
          message: 'Repayment allocation cannot be negative.',
        );
      }

      final isBillLevel =
          repaymentType == RepaymentType.bill ||
          repaymentType == RepaymentType.installment;
      if (!isBillLevel && item.billItemId != null) {
        throw BusinessException(
          CreditErrorCode.repaymentInvalidCommand,
          message: 'Repayment item bill target does not match repayment type.',
        );
      }
    }
  }
}

class RepaymentItem {
  const RepaymentItem({
    required this.id,
    required this.repaymentId,
    required this.allocated,
    this.billItemId,
    this.createdAt,
  });

  final String id;
  final String repaymentId;
  final String? billItemId;
  final RepaymentAmountBreakdown allocated;
  final DateTime? createdAt;
}
