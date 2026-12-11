import '../../../core/money/money.dart';
import '../entity/investment_activity.dart';

enum InvestmentPostingKind {
  opening,
  gain,
  loss,
  dividend,
  expense,
  transferIn,
  transferOut,
}

class InvestmentPosting {
  const InvestmentPosting({
    required this.kind,
    required this.activity,
    required this.accountId,
    required this.amount,
  });
  final InvestmentPostingKind kind;
  final InvestmentActivity activity;
  final String accountId;
  final Money amount;
}
