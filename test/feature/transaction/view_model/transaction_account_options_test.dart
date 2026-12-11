import 'package:smartflow/core/money/currency.dart';
import '../../../helper/book_selection_override.dart';
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/ledger/entity/account.dart';
import 'package:smartflow/domain/ledger/valobj/account_usage.dart';
import 'package:smartflow/feature/shared/provider/ledger_query_providers.dart';
import 'package:smartflow/feature/transaction/view_model/transaction_form/transaction_account_options.dart';
import 'package:smartflow/feature/transaction/view_model/transaction_form/transaction_form_state.dart';
import 'package:smartflow/feature/transaction/presentation/transaction_form_presentation.dart';
import 'package:smartflow/shared/account_profile/account_profile_kind.dart';
import '../../../helper/booking_context_fixtures.dart';

void main() {
  test(
    'ledger accepts investment settlements while ordinary forms exclude their profile',
    () {
      final account = _account('investment', AccountProfileKind.investment);
      expect(accountMatchesUsage(account, AccountUsage.settlement), isTrue);
      expect(
        accountMatchesUsage(account, AccountUsage.expenseSettlement),
        isTrue,
      );
      expect(accountMatchesUsage(account, AccountUsage.transfer), isTrue);
      final options = TransactionAccountOptions.fromAccounts([account]);
      expect(options.settlementAccounts, isEmpty);
      expect(options.expenseSettlementAccounts, isEmpty);
      expect(_ids(options.transferAccounts), ['investment']);
      final form = TransactionFormState.initial(
        bookingRates: testBookingRates(),
        mode: TransactionFormMode.transfer,
        accountOptions: options,
        expenseTree: const [],
        incomeTree: const [],
        tags: const [],
        counterparties: const [],
      );
      expect(_ids(form.settlementAccounts), ['investment']);
      expect(
        form.copyWith(mode: TransactionFormMode.income).settlementAccounts,
        isEmpty,
      );
    },
  );
  test('derives every transaction account option from one account list', () {
    final options = TransactionAccountOptions.fromAccounts([
      _account('fund', AccountProfileKind.fund),
      _account('reimbursement', AccountProfileKind.reimbursement),
      _account('receivable', AccountProfileKind.receivable),
      _account('payable', AccountProfileKind.payable),
      _account('credit', AccountProfileKind.credit),
      _account('loan', AccountProfileKind.loan),
    ]);

    expect(_ids(options.settlementAccounts), ['fund', 'payable', 'credit']);
    expect(_ids(options.fundAccounts), ['fund']);
    expect(_ids(options.liabilityAccounts), ['payable', 'credit', 'loan']);
    expect(_ids(options.advanceReceivableAccounts), [
      'reimbursement',
      'receivable',
    ]);
    expect(_ids(options.ordinaryReceivableAccounts), [
      'reimbursement',
      'receivable',
    ]);
    expect(_ids(options.expenseSettlementAccounts), [
      'fund',
      'receivable',
      'payable',
      'credit',
    ]);
  });

  test('derives options reactively from the shared account list', () async {
    final accounts = StreamController<List<Account>>();
    addTearDown(accounts.close);
    final container = ProviderContainer(
      overrides: [
        bookSelectionTestOverride,
        bookListTestOverride,
        accountListProvider.overrideWith((ref) => accounts.stream),
      ],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      transactionAccountOptionsProvider,
      (previous, next) {},
    );
    addTearDown(subscription.close);

    expect(
      container.read(transactionAccountOptionsProvider),
      isA<AsyncLoading<TransactionAccountOptions>>(),
    );

    accounts.add([_account('fund', AccountProfileKind.fund)]);
    await pumpEventQueue();
    expect(
      _ids(
        container
            .read(transactionAccountOptionsProvider)
            .requireValue
            .fundAccounts,
      ),
      ['fund'],
    );

    accounts.add([
      _account('fund', AccountProfileKind.fund),
      _account('receivable', AccountProfileKind.receivable),
    ]);
    await pumpEventQueue();
    expect(
      _ids(
        container
            .read(transactionAccountOptionsProvider)
            .requireValue
            .expenseSettlementAccounts,
      ),
      ['fund', 'receivable'],
    );
  });
}

Account _account(String id, AccountProfileKind profile) {
  return Account(
    id: id,
    name: id,
    type: profile.accountType,
    subtype: profile.accountSubtype,
    profileKey: profile.key,
    balance: Money.zero(Currency.cny),
  );
}

List<String> _ids(Iterable<Account> accounts) {
  return [for (final account in accounts) account.id];
}
