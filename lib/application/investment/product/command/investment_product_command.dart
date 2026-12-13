import '../../../../core/money/currency.dart';
import '../../../../domain/investment/valobj/investment_enum.dart';

class InvestmentProductDraft {
  const InvestmentProductDraft({
    required this.id,
    required this.code,
    required this.name,
    required this.currency,
    required this.kind,
    this.exchange,
  });
  final String id;
  final String code;
  final String name;
  final Currency currency;
  final InvestmentProductKind kind;
  final SecurityExchange? exchange;
}

class ReviseInvestmentProductCommand {
  const ReviseInvestmentProductCommand({
    required this.id,
    required this.code,
    required this.name,
    this.exchange,
  });
  final String id;
  final String code;
  final String name;
  final SecurityExchange? exchange;
}
