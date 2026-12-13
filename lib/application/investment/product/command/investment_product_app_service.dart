import '../../../../domain/investment/entity/investment_product.dart';
import '../../../../domain/investment/port/investment_repository.dart';
import '../../../../domain/investment/valobj/investment_error_code.dart';
import '../../../shared/transaction_runner.dart';
import 'investment_product_command.dart';

class InvestmentProductAppService {
  const InvestmentProductAppService({
    required this.repository,
    required this.runner,
  });
  final InvestmentRepository repository;
  final TransactionRunner runner;

  Future<void> reviseProduct(ReviseInvestmentProductCommand command) =>
      runner.run(() async {
        final previous = await repository.product(command.id);
        if (previous == null) invalidInvestment('投资产品不存在。');
        final product = InvestmentProduct(
          id: previous.id,
          code: InvestmentProduct.normalizeCode(
            command.code,
            previous.currency,
          ),
          name: command.name,
          currency: previous.currency,
          kind: previous.kind,
          exchange: command.exchange,
        );
        final match = await repository.findProduct(
          product.code,
          product.currency,
          product.kind,
          exchange: product.exchange,
        );
        product.ensureRevisionOf(previous, match);
        await repository.saveProduct(product);
      });
}
