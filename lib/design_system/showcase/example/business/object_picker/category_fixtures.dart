import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/core/money/money.dart';

Account sampleCategory(String id, String name, String iconKey) {
  return Account(
    id: id,
    name: name,
    type: AccountType.expense,
    balance: Money.zero(Currency.cny),
    iconKey: iconKey,
  );
}
