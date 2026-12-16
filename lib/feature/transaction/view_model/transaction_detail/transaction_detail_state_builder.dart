import '../../../../application/ledger/ledger_query_api.dart';
import '../../../../application/transaction_view/transaction_view_query_api.dart';
import '../../../../core/money/money.dart';
import '../../../../shared/account_profile/account_selection_purpose.dart';
import 'package:smartflow/domain/credit/valobj/repayment_enums.dart';
import 'package:smartflow/domain/credit/valobj/installment_enums.dart';
import 'package:smartflow/domain/orchestration/valobj/advance_enums.dart';
import 'package:smartflow/domain/orchestration/valobj/amortization_enums.dart';
import 'package:smartflow/feature/shared/presentation/account_lookup.dart';
import 'package:smartflow/feature/shared/presentation/business_scene/business_activity_item_presentation.dart';
import 'package:smartflow/feature/shared/presentation/business_scene/business_scene_detail_presentation.dart';
import 'package:smartflow/feature/shared/presentation/account_endpoint.dart';

import '../../presentation/transaction_detail_presentation.dart';
import 'transaction_detail_state.dart';

part 'transaction_detail_behavior_builder.dart';
part 'transaction_detail_ledger_builder.dart';
part 'transaction_detail_shell_builder.dart';

TransactionDetailUiState buildTransactionDetailLoadedState({
  required TransactionDetailReadModel detail,
  required AccountLookup accountLookup,
  List<Book> bookOptions = const [],
  String bookName = Book.dailyName,
}) {
  final context = detail.context;
  final shell = _buildTransactionDetailShell(context);
  final behavior = _buildTransactionDetailBehavior(
    context,
  ).copyWith(deleteMessage: _transactionDetailDeleteMessage(context));
  final ledger = _buildTransactionDetailLedger(
    context,
    accountLookup,
    behavior,
  );
  final business = presentBusinessSceneDetailContent(detail);

  return TransactionDetailUiState.loaded(
    bookOptions: bookOptions,
    bookName: bookName,
    transactionId: context.transaction.id,
    context: context,
    detail: context.transaction,
    behavior: behavior,
    hero: ledger.hero,
    allocationBreakdowns: ledger.allocationBreakdowns,
    occurredAtText: shell.occurredAtText,
    postedAtText: shell.postedAtText,
    createdAtText: shell.createdAtText,
    noteText: shell.noteText,
    accountRows: ledger.accountRows,
    refund: ledger.refund,
    advance: business.advance,
    businessModules: business.modules,
    canEditReportingFlags:
        shell.canEditReportingFlags &&
        context.transaction.ownership?.ownerType != 'investment',
    showExcludeStats: shell.showExcludeStats,
    showExcludeBudget: shell.showExcludeBudget,
    excludeStats: shell.excludeStats,
    excludeBudget: shell.excludeBudget,
    actionButtons: _buildTransactionDetailActionButtons(
      context,
      behavior,
      detail.businessActivity,
    ),
    submitting: false,
  );
}
