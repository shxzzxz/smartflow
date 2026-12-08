import 'package:smartflow/domain/credit/port/credit_ledger_port.dart';
import 'package:smartflow/domain/ledger/entity/account.dart';

/// Keeps account lookups backed by the fixture's real account repository.
class CreditLedgerAccountLookup implements CreditLedgerPort {
  CreditLedgerAccountLookup(this.loadAccount);

  final Future<Account?> Function(String id) loadAccount;

  @override
  Future<CreditLedgerAccountSnapshot?> findAccount(String accountId) async {
    final account = await loadAccount(accountId);
    return account == null
        ? null
        : CreditLedgerAccountSnapshot(
            id: account.id,
            balance: account.balance,
            isArchived: account.isArchived,
          );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
