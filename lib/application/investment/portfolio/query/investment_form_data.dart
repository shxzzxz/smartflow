import '../../../../domain/investment/entity/investment_activity.dart';
import '../../../../domain/ledger/entity/account.dart';
import 'investment_snapshot.dart';

/// Local editing facts, independent of quotes and reference valuations.
class InvestmentFormData {
  const InvestmentFormData({
    required this.snapshot,
    required this.activity,
    required this.accounts,
    this.readOnly = false,
  });
  final InvestmentSnapshot snapshot;
  final InvestmentActivity? activity;
  final List<Account> accounts;
  final bool readOnly;
}
