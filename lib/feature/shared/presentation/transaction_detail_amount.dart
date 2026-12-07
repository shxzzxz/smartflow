import '../../../application/ledger/ledger_query_api.dart';
import '../../../core/money/money.dart';

Money sumTransactionLineAmount(
  TransactionReadModel detail,
  TransactionRole role,
) {
  return detail.amountOf(role);
}
