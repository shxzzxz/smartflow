import '../valobj/ledger_enum.dart';

abstract interface class SystemAccountResolver {
  Future<String> resolveOpeningBalance();

  Future<String> resolveAdvanceCompensationIncome();

  Future<String> resolveInterestExpense();

  Future<String> resolveFeeExpense();

  Future<String> resolveDiscountIncome();

  /// 幽灵账户:用于导入 / 修复等场景下"暂时挂在某个语义账户"的占位入口。
  Future<String> resolveGhostAccount();
}

abstract interface class ReceivableSystemAccountResolver
    implements SystemAccountResolver {
  Future<String> resolveInterestIncome();
  Future<String> resolveBadDebtExpense();
  Future<String> resolveDebtReliefIncome();
}

abstract interface class ExchangeSystemAccountResolver
    implements SystemAccountResolver {
  Future<String> resolveExchangeDifference({required bool gain});
}

/// 过账规则以 [SystemKey] 表达规则账户;这里把它翻译成具体解析调用。
extension SystemAccountResolution on SystemAccountResolver {
  Future<Map<SystemKey, String>> resolveAll(Set<SystemKey> keys) async {
    final resolved = <SystemKey, String>{};
    for (final key in keys) {
      resolved[key] = await resolveByKey(key);
    }
    return resolved;
  }

  Future<String> resolveByKey(SystemKey key) {
    return switch (key) {
      SystemKey.exchangeGain || SystemKey.exchangeLoss =>
        (this as ExchangeSystemAccountResolver).resolveExchangeDifference(
          gain: key == SystemKey.exchangeGain,
        ),
      SystemKey.openingBalance => resolveOpeningBalance(),
      SystemKey.advanceCompensationIncome => resolveAdvanceCompensationIncome(),
      SystemKey.interestExpense => resolveInterestExpense(),
      SystemKey.feeExpense => resolveFeeExpense(),
      SystemKey.discountIncome => resolveDiscountIncome(),
      SystemKey.ghostAccount => resolveGhostAccount(),
      SystemKey.interestIncome => _receivable.resolveInterestIncome(),
      SystemKey.badDebtExpense => _receivable.resolveBadDebtExpense(),
      SystemKey.debtReliefIncome => _receivable.resolveDebtReliefIncome(),
      SystemKey.capitalGain || SystemKey.capitalLoss ||
      SystemKey.investmentDividend || SystemKey.investmentExpense =>
        throw StateError('Investment categories are resolved by their application adapter.'),
    };
  }

  ReceivableSystemAccountResolver get _receivable {
    final resolver = this;
    if (resolver is ReceivableSystemAccountResolver) return resolver;
    throw StateError('System account resolver does not support receivables.');
  }
}
