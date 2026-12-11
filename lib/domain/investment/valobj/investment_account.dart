import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';

class InvestmentAccount {
  const InvestmentAccount({
    required this.id,
    required this.platformId,
    required this.currency,
    required this.balance,
    required this.archived,
  });
  final String id;
  final String platformId;
  final Currency currency;
  final Money balance;
  final bool archived;
}
