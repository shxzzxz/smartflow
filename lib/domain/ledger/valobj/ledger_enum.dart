enum AccountType { asset, liability, equity, income, expense }

enum AccountSubtype {
  investment,
  fund,
  receivable,
  prepaidExpense,
  payable,
  loan,
  deferredIncome,
}

enum EntryDirection { debit, credit }

enum BusinessPurpose {
  dailyExpense,
  dailyIncome,
  transfer,
  refund,
  advance,
  advanceCollection,
  advanceSettlement,
  debtRepayment,
  borrowing,

  /// 稳定持久化标识；业务与展示语义为“应收增加”，覆盖借出和押金。
  lending,
  receivableCollection,
  badDebt,
  debtRelief,
  openingBalance,
  balanceAdjustment,
}

/// 交易分项在业务语言中的身份。
///
/// 角色按语义收敛，不按 [BusinessPurpose] 划分——用途已在交易行上。
/// 合法的用途 × 角色组合、过账方向与账户来源由 `posting_rule.dart` 约束。
enum TransactionRole {
  exchangeGain,
  exchangeLoss,
  category,
  settlementIn,
  settlementOut,
  receivable,
  liability,
  interest,
  fee,
  discount,
  refundOffset,
  advanceExpenseCategory,
  advanceSelfBorne,
  advanceCompensationIncome,
  advanceBadDebtExpense,
  openingBalance,
  balanceAdjustment,
}

enum SourceKind { manual, import, auto }

/// 逐笔垫付结清时，少收部分采用的账务处理。
enum AdvanceShortfallKind { selfBorne, badDebt }

enum SystemKey {
  capitalGain,
  capitalLoss,
  investmentDividend,
  investmentExpense,
  exchangeGain,
  exchangeLoss,
  openingBalance,
  advanceCompensationIncome,
  interestExpense,
  feeExpense,
  discountIncome,
  interestIncome,
  badDebtExpense,
  debtReliefIncome,
  ghostAccount,
}

enum AccountSource { builtin, user, import }

extension AccountTypeBehavior on AccountType {
  /// 用户可手动创建 / 编辑的账户类型;income / expense / equity 由系统管理。
  bool get isUserAccount =>
      this == AccountType.asset || this == AccountType.liability;

  /// 收入 / 支出分类账户的统称(CategoryService 操作对象)。
  bool get isCategory =>
      this == AccountType.income || this == AccountType.expense;

  /// 是否支持手动调整余额。
  bool supportsManualBalance(AccountSubtype? subtype) => isUserAccount;
}
