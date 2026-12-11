import '../../../core/money/money.dart';
import '../entity/investment_activity.dart';
import '../valobj/investment_enum.dart';
import '../valobj/investment_posting.dart';

/// Maps investment facts to accounting intent; it never writes transactions.
class InvestmentPostingPolicy {
  const InvestmentPostingPolicy();

  Map<String, InvestmentPosting> targets(
    InvestmentActivity activity,
    String accountId,
  ) {
    final targets = <String, InvestmentPosting>{};
    void add(String role, InvestmentPostingKind kind, int amount) {
      if (amount == 0) return;
      targets[role] = InvestmentPosting(
        kind: kind,
        activity: activity,
        accountId: accountId,
        amount: Money(minorUnits: amount, currency: activity.amount.currency),
      );
    }

    switch (activity.kind) {
      case InvestmentActivityKind.opening:
        add(
          'opening',
          InvestmentPostingKind.opening,
          activity.amount.minorUnits,
        );
      case InvestmentActivityKind.sell:
        final profit = activity.amount.minorUnits - activity.carriedCost;
        add(
          'profit',
          profit > 0 ? InvestmentPostingKind.gain : InvestmentPostingKind.loss,
          profit.abs(),
        );
      case InvestmentActivityKind.dividend:
        add(
          'dividend',
          InvestmentPostingKind.dividend,
          activity.amount.minorUnits,
        );
      case InvestmentActivityKind.buy:
      case InvestmentActivityKind.fee:
      case InvestmentActivityKind.rights:
      case InvestmentActivityKind.bonus:
        break;
    }
    add(
      'expense',
      InvestmentPostingKind.expense,
      activity.kind == InvestmentActivityKind.fee
          ? activity.amount.minorUnits
          : activity.fee.minorUnits,
    );
    if (activity.settlement case final settlement?) {
      add(
        'settlement',
        activity.kind == InvestmentActivityKind.buy
            ? InvestmentPostingKind.transferIn
            : InvestmentPostingKind.transferOut,
        settlement.platformAmount.minorUnits,
      );
    }
    return Map.unmodifiable(targets);
  }
}
