import '../../../../core/money/currency.dart';
import '../../../../domain/investment/valobj/investment_enum.dart';

class InvestmentProductDraft {
  const InvestmentProductDraft({
    required this.id,
    required this.code,
    required this.name,
    required this.currency,
    required this.kind,
  });
  final String id;
  final String code;
  final String name;
  final Currency currency;
  final InvestmentProductKind kind;
}

class ReviseInvestmentProductCommand {
  const ReviseInvestmentProductCommand({
    required this.id,
    required this.code,
    required this.name,
  });
  final String id;
  final String code;
  final String name;
}
