import 'package:smartflow/core/id/id_generator.dart';
import 'package:smartflow/core/patch/patch.dart';
import 'package:smartflow/domain/ledger/port/account_repository.dart';
import 'package:smartflow/domain/ledger/port/transaction_group_repository.dart';
import 'package:smartflow/domain/ledger/port/system_account_resolver.dart';
import 'package:smartflow/domain/ledger/service/account/account_role_policy.dart';
import 'package:smartflow/domain/ledger/service/mutation/transaction_group_rewrite_service.dart';
import 'package:smartflow/domain/ledger/service/posting/account_posting_service.dart';
import 'package:smartflow/domain/ledger/service/posting/posting_engine.dart';
import 'package:smartflow/domain/ledger/service/posting/posting_instruction_resolver.dart';
import 'package:smartflow/domain/ledger/valobj/posting_instruction.dart';

import 'transaction_command.dart';
import 'transaction_ledger_writer.dart';

abstract interface class TransactionEditAppService {
  Future<PostedTransactionResult> editExpense(EditExpenseCommand command);

  Future<PostedTransactionResult> editIncome(EditIncomeCommand command);

  Future<PostedTransactionResult> editTransfer(EditTransferCommand command);

  Future<PostedTransactionResult> editAdvance(EditAdvanceCommand command);

  Future<PostedTransactionResult> editRefund(EditRefundCommand command);

  Future<PostedTransactionResult> editAdvanceCollection(
    EditAdvanceCollectionCommand command,
  );

  Future<PostedTransactionResult> editAdvanceSettlement(
    EditAdvanceSettlementCommand command,
  );

  Future<PostedTransactionResult> editBorrowing(EditBorrowingCommand command);

  Future<PostedTransactionResult> editRepayment(EditRepaymentCommand command);

  Future<PostedTransactionResult> replaceTransactionCategory(
    ReplaceTransactionCategoryCommand command,
  );

  Future<void> deleteTransaction(DeleteTransactionCommand command);
}

abstract interface class ReceivableTransactionEditAppService {
  Future<PostedTransactionResult> editLending(EditLendingCommand command);
  Future<PostedTransactionResult> editReceivableCollection(
    EditReceivableCollectionCommand command,
  );
  Future<PostedTransactionResult> editBadDebt(EditBadDebtCommand command);
  Future<PostedTransactionResult> editDebtRelief(EditDebtReliefCommand command);
}

class TransactionEditAppServiceImpl
    implements TransactionEditAppService, ReceivableTransactionEditAppService {
  TransactionEditAppServiceImpl({
    required AccountRepository accountRepository,
    required TransactionGroupRepository transactionGroupRepository,
    required SystemAccountResolver systemAccountResolver,
    required TransactionLedgerWriter ledgerWriter,
    required IdGenerator idGenerator,
    AccountRolePolicy? accountRolePolicy,
    PostingEngine? postingEngine,
    PostingInstructionResolver? postingInstructionResolver,
    AccountPostingService accountPostingService =
        const DefaultAccountPostingService(),
    TransactionGroupRewriteService? transactionGroupRewriteService,
  }) : _ledgerWriter = ledgerWriter,
       _transactionGroupRewriteService =
           transactionGroupRewriteService ??
           TransactionGroupRewriteService(
             transactionGroupRepository: transactionGroupRepository,
             accountRepository: accountRepository,
             postingInstructionResolver:
                 postingInstructionResolver ??
                 const DefaultPostingInstructionResolver(),
             postingEngine:
                 postingEngine ?? PostingEngine(idGenerator: idGenerator),
             accountPostingService: accountPostingService,
             accountRolePolicy:
                 accountRolePolicy ??
                 AccountRolePolicy(accountRepository: accountRepository),
             systemAccountResolver: systemAccountResolver,
           );

  final TransactionLedgerWriter _ledgerWriter;
  final TransactionGroupRewriteService _transactionGroupRewriteService;

  @override
  Future<PostedTransactionResult> editExpense(EditExpenseCommand cmd) async {
    return _ledgerWriter.planAndPersistRewrite(
      () => _transactionGroupRewriteService.rewriteParentTransaction(
        EditParentTransactionInstruction(
          transactionId: cmd.transactionId,
          refundSelfBorneAllocations: cmd.refundSelfBorneAllocations,
          occurredAt: cmd.occurredAt,
          counterpartyId: cmd.counterpartyId,
          note: cmd.note,
          isExcludedFromStats: cmd.isExcludedFromStats,
          isExcludedFromBudget: cmd.isExcludedFromBudget,
          editPatch: ExpenseEditPatch(
            bookingRates: cmd.bookingRates,
            amount: cmd.amount,
            categoryAllocations: cmd.categoryAllocations,
            settlementAllocations: cmd.settlementAllocations,
          ),
        ),
      ),
      tagIds: cmd.tagIds,
    );
  }

  @override
  Future<PostedTransactionResult> editIncome(EditIncomeCommand cmd) async {
    return _ledgerWriter.planAndPersistRewrite(
      () => _transactionGroupRewriteService.rewriteParentTransaction(
        EditParentTransactionInstruction(
          transactionId: cmd.transactionId,
          occurredAt: cmd.occurredAt,
          counterpartyId: cmd.counterpartyId,
          note: cmd.note,
          isExcludedFromStats: cmd.isExcludedFromStats,
          editPatch: IncomeEditPatch(
            bookingRates: cmd.bookingRates,
            amount: cmd.amount,
            categoryAllocations: cmd.categoryAllocations,
            settlementAllocations: cmd.settlementAllocations,
          ),
        ),
      ),
      tagIds: cmd.tagIds,
    );
  }

  @override
  Future<PostedTransactionResult> editTransfer(EditTransferCommand cmd) async {
    return _ledgerWriter.planAndPersistRewrite(
      () => _transactionGroupRewriteService.rewriteParentTransaction(
        EditParentTransactionInstruction(
          transactionId: cmd.transactionId,
          occurredAt: cmd.occurredAt,
          counterpartyId: cmd.counterpartyId,
          note: cmd.note,
          isExcludedFromStats: cmd.isExcludedFromStats,
          isExcludedFromBudget: cmd.isExcludedFromBudget,
          editPatch: TransferEditPatch(
            incomingAmount: cmd.incomingAmount,
            bookingRates: cmd.bookingRates,
            amount: cmd.amount,
            outgoingAllocations: cmd.outgoingAllocations,
            incomingAllocations: cmd.incomingAllocations,
            feeAmount: cmd.feeAmount,
            discountAmount: cmd.discountAmount,
          ),
        ),
      ),
      tagIds: cmd.tagIds,
    );
  }

  @override
  Future<PostedTransactionResult> editAdvance(EditAdvanceCommand cmd) async {
    return _ledgerWriter.planAndPersistRewrite(
      () => _transactionGroupRewriteService.rewriteParentTransaction(
        EditParentTransactionInstruction(
          transactionId: cmd.transactionId,
          refundSelfBorneAllocations: cmd.refundSelfBorneAllocations,
          occurredAt: cmd.occurredAt,
          counterpartyId: cmd.counterpartyId,
          note: cmd.note,
          isExcludedFromStats: cmd.isExcludedFromStats,
          isExcludedFromBudget: cmd.isExcludedFromBudget,
          editPatch: AdvanceEditPatch(
            bookingRates: cmd.bookingRates,
            amount: cmd.amount,
            advanceAmount: cmd.advanceAmount,
            receivableAccountId: cmd.receivableAccountId,
            ownership: cmd.ownership,
            categoryAllocations: cmd.categoryAllocations,
            selfBorneAllocations: cmd.selfBorneAllocations,
            settlementAllocations: cmd.settlementAllocations,
          ),
        ),
      ),
      tagIds: cmd.tagIds,
    );
  }

  @override
  Future<PostedTransactionResult> replaceTransactionCategory(
    ReplaceTransactionCategoryCommand cmd,
  ) {
    return _ledgerWriter.planAndPersistRewrite(
      () => _transactionGroupRewriteService.rewriteParentTransaction(
        EditParentTransactionInstruction(
          transactionId: cmd.transactionId,
          editPatch: CategoryReplacementEditPatch(
            businessPurpose: cmd.businessPurpose,
            sourceCategoryId: cmd.sourceCategoryId,
            targetCategoryId: cmd.targetCategoryId,
          ),
        ),
      ),
    );
  }

  @override
  Future<PostedTransactionResult> editRefund(EditRefundCommand cmd) async {
    return _ledgerWriter.planAndPersistRewrite(
      () => _transactionGroupRewriteService.rewriteRefundTransaction(
        EditRefundTransactionInstruction(
          transactionId: cmd.transactionId,
          occurredAt: cmd.occurredAt,
          counterpartyId: cmd.counterpartyId,
          note: cmd.note,
          editPatch: RefundEditPatch(
            bookingRates: cmd.bookingRates,
            amount: cmd.amount,
            categoryAllocations: cmd.categoryAllocations,
            selfBorneAllocations: cmd.selfBorneAllocations,
            settlementAllocations: cmd.settlementAllocations,
          ),
        ),
      ),
    );
  }

  @override
  Future<PostedTransactionResult> editAdvanceCollection(
    EditAdvanceCollectionCommand cmd,
  ) async {
    return _ledgerWriter.planAndPersistRewrite(
      () => _transactionGroupRewriteService.rewriteAdvanceCollection(
        EditAdvanceCollectionTransactionInstruction(
          bookingRates: cmd.bookingRates,
          transactionId: cmd.transactionId,
          amount: cmd.amount,
          receivableAccountId: cmd.receivableAccountId,
          ownership: cmd.ownership,
          settlementAllocations: cmd.settlementAllocations,
          occurredAt: cmd.occurredAt,
          counterpartyId: cmd.counterpartyId,
          note: cmd.note,
        ),
      ),
    );
  }

  @override
  Future<PostedTransactionResult> editAdvanceSettlement(
    EditAdvanceSettlementCommand cmd,
  ) async {
    return _ledgerWriter.planAndPersistRewrite(
      () => _transactionGroupRewriteService.rewriteAdvanceSettlement(
        EditAdvanceSettlementTransactionInstruction(
          bookingRates: cmd.bookingRates,
          transactionId: cmd.transactionId,
          actualReceivedAmount: cmd.actualReceivedAmount,
          receivableAccountId: cmd.receivableAccountId,
          ownership: cmd.ownership,
          settlementAllocations: cmd.settlementAllocations,
          gapExpenseAllocations: cmd.gapExpenseAllocations,
          shortfallKind: cmd.shortfallKind,
          occurredAt: cmd.occurredAt,
          counterpartyId: cmd.counterpartyId,
          note: cmd.note,
        ),
      ),
    );
  }

  @override
  Future<PostedTransactionResult> editBorrowing(
    EditBorrowingCommand cmd,
  ) async {
    return _ledgerWriter.planAndPersistRewrite(
      () => _transactionGroupRewriteService.rewriteParentTransaction(
        EditParentTransactionInstruction(
          transactionId: cmd.transactionId,
          occurredAt: cmd.occurredAt,
          counterpartyId: cmd.counterpartyId,
          note: cmd.note,
          editPatch: BorrowingEditPatch(
            bookingRates: cmd.bookingRates,
            amount: cmd.amount,
            liabilityAccountId: cmd.liabilityAccountId,
            receiveAccountId: cmd.receiveAccountId,
          ),
        ),
      ),
      tagIds: cmd.tagIds,
    );
  }

  @override
  Future<PostedTransactionResult> editRepayment(
    EditRepaymentCommand cmd,
  ) async {
    return _ledgerWriter.planAndPersistRewrite(
      () => _transactionGroupRewriteService.rewriteParentTransaction(
        EditParentTransactionInstruction(
          transactionId: cmd.transactionId,
          occurredAt: cmd.occurredAt,
          counterpartyId: cmd.counterpartyId,
          note: cmd.note,
          editPatch: RepaymentEditPatch(
            bookingRates: cmd.bookingRates,
            principal: cmd.principal,
            interest: cmd.interest,
            fee: cmd.fee,
            discount: cmd.discount,
            liabilityAccountId: cmd.liabilityAccountId,
            paidFromAccountId: cmd.paidFromAccountId,
          ),
        ),
      ),
      tagIds: cmd.tagIds,
    );
  }

  @override
  Future<PostedTransactionResult> editLending(EditLendingCommand cmd) =>
      _rewrite(
        transactionId: cmd.transactionId,
        occurredAt: cmd.occurredAt,
        counterpartyId: cmd.counterpartyId,
        note: cmd.note,
        patch: LendingEditPatch(
          bookingRates: cmd.bookingRates,
          amount: cmd.amount,
          receivableAccountId: cmd.receivableAccountId,
          paidFromAccountId: cmd.paidFromAccountId,
        ),
        tagIds: cmd.tagIds,
      );

  @override
  Future<PostedTransactionResult> editReceivableCollection(
    EditReceivableCollectionCommand cmd,
  ) => _rewrite(
    transactionId: cmd.transactionId,
    occurredAt: cmd.occurredAt,
    counterpartyId: cmd.counterpartyId,
    note: cmd.note,
    patch: ReceivableCollectionEditPatch(
      bookingRates: cmd.bookingRates,
      principal: cmd.principal,
      interest: cmd.interest,
      receivableAccountId: cmd.receivableAccountId,
      receiveAccountId: cmd.receiveAccountId,
    ),
    tagIds: cmd.tagIds,
  );

  @override
  Future<PostedTransactionResult> editBadDebt(EditBadDebtCommand cmd) =>
      _rewrite(
        transactionId: cmd.transactionId,
        occurredAt: cmd.occurredAt,
        counterpartyId: cmd.counterpartyId,
        note: cmd.note,
        patch: BadDebtEditPatch(
          bookingRates: cmd.bookingRates,
          amount: cmd.amount,
          receivableAccountId: cmd.receivableAccountId,
        ),
        isExcludedFromStats: cmd.isExcludedFromStats,
        isExcludedFromBudget: cmd.isExcludedFromBudget,
        tagIds: cmd.tagIds,
      );

  @override
  Future<PostedTransactionResult> editDebtRelief(EditDebtReliefCommand cmd) =>
      _rewrite(
        transactionId: cmd.transactionId,
        occurredAt: cmd.occurredAt,
        counterpartyId: cmd.counterpartyId,
        note: cmd.note,
        patch: DebtReliefEditPatch(
          bookingRates: cmd.bookingRates,
          amount: cmd.amount,
          liabilityAccountId: cmd.liabilityAccountId,
        ),
        isExcludedFromStats: cmd.isExcludedFromStats,
        tagIds: cmd.tagIds,
      );

  Future<PostedTransactionResult> _rewrite({
    required String transactionId,
    required PostingEditPatch patch,
    DateTime? occurredAt,
    Patch<String?>? counterpartyId,
    Patch<String?>? note,
    bool? isExcludedFromStats,
    bool? isExcludedFromBudget,
    Set<String>? tagIds,
  }) => _ledgerWriter.planAndPersistRewrite(
    () => _transactionGroupRewriteService.rewriteParentTransaction(
      EditParentTransactionInstruction(
        transactionId: transactionId,
        occurredAt: occurredAt,
        counterpartyId: counterpartyId,
        note: note,
        isExcludedFromStats: isExcludedFromStats,
        isExcludedFromBudget: isExcludedFromBudget,
        editPatch: patch,
      ),
    ),
    tagIds: tagIds,
  );

  @override
  Future<void> deleteTransaction(DeleteTransactionCommand command) async {
    return _ledgerWriter.planAndPersistDeletion(
      () => _transactionGroupRewriteService.deleteCurrentTransaction(
        command.transactionId,
      ),
    );
  }
}
