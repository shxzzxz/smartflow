import 'package:smartflow/application/shared/transaction_runner.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/core/id/id_generator.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/domain/credit/port/bill_repository.dart';
import 'package:smartflow/domain/credit/port/credit_ledger_port.dart';
import 'package:smartflow/domain/credit/port/installment_repository.dart';
import 'package:smartflow/domain/credit/port/repayment_repository.dart';
import 'package:smartflow/domain/credit/service/installment/installment_contract_origination_service.dart';
import 'package:smartflow/domain/credit/valobj/credit_error_code.dart';
import 'package:smartflow/domain/credit/valobj/installment_contract_terms.dart';
import 'package:smartflow/domain/credit/valobj/installment_enums.dart';

import 'installment_command.dart';
import 'installment_contract_removal_app_service.dart';
import 'disbursement_installment_command.dart';

abstract interface class DisbursementInstallmentAppService {
  Future<DisbursementInstallmentResult> create(
    CreateDisbursementInstallmentCommand command,
  );

  Future<CreateDisbursementTransactionResult> createBorrowingTransaction(
    CreateDisbursementTransactionCommand command,
  );

  Future<void> delete(DeleteInstallmentCommand command);
}

class DisbursementInstallmentAppServiceImpl
    implements DisbursementInstallmentAppService {
  DisbursementInstallmentAppServiceImpl({
    required InstallmentRepository installments,
    required BillRepository bills,
    required RepaymentRepository repayments,
    required CreditLedgerPort ledger,
    required TransactionRunner runner,
    required IdGenerator idGenerator,
    InstallmentContractOriginationService origination =
        const InstallmentContractOriginationService(),
  }) : _installments = installments,
       _ledger = ledger,
       _runner = runner,
       _idGenerator = idGenerator,
       _origination = origination,
       _removal = InstallmentContractRemovalAppService(
         installments: installments,
         bills: bills,
         repayments: repayments,
         ledger: ledger,
       );

  final InstallmentRepository _installments;
  final CreditLedgerPort _ledger;
  final TransactionRunner _runner;
  final IdGenerator _idGenerator;
  final InstallmentContractOriginationService _origination;
  final InstallmentContractRemovalAppService _removal;

  @override
  Future<DisbursementInstallmentResult> create(
    CreateDisbursementInstallmentCommand command,
  ) {
    return _runner.run(() async {
      if (command.disbursementAccountId != null) {
        await _validateBorrowingAccounts(
          liabilityAccountId: command.liabilityAccountId,
          receiveAccountId: command.disbursementAccountId!,
          bookingRates: command.bookingRates,
        );
      }
      final inputTerms = command.stageTerms;
      final stageTerms = InstallmentContractTerms(
        dayCount: inputTerms.dayCount,
        rounding: inputTerms.rounding,
        stages: [
          for (final stage in inputTerms.stages)
            InstallmentContractStage(
              id: _idGenerator.newId(),
              terms: stage.terms,
            ),
        ],
      );
      final disbursementAccountId = command.disbursementAccountId;
      final borrowing = disbursementAccountId == null
          ? null
          : await _ledger.postBorrowing(
              CreditLedgerPostBorrowingCommand(
                bookingRates: command.bookingRates,
                bookId: command.bookId,
                amount: command.principal,
                liabilityAccountId: command.liabilityAccountId,
                occurredAt: command.borrowingAt,
                receiveAccountId: disbursementAccountId,
                counterpartyId: command.counterpartyId,
                note: command.note,
              ),
            );
      final contractId = _idGenerator.newId();
      final aggregate = _origination.originateDisbursement(
        contractId: contractId,
        liabilityAccountId: command.liabilityAccountId,
        disbursementTransactionId: borrowing?.transactionId,
        terms: InstallmentOriginationTerms(
          name: command.name,
          principal: command.principal,
          borrowingDate: _dateOnly(command.borrowingAt),
          note: command.note,
          stageTerms: stageTerms,
        ),
        createdAt: DateTime.now(),
        newScheduleId: _idGenerator.newId,
      );
      await _installments.insertAggregate(aggregate.contract);
      if (borrowing != null) {
        await _ledger.updateOwnership(
          transactionId: borrowing.transactionId,
          ownership: _installmentOwnership(contractId),
        );
      }
      return DisbursementInstallmentResult(
        contractId: contractId,
        disbursementTransactionId: borrowing?.transactionId,
      );
    });
  }

  @override
  Future<CreateDisbursementTransactionResult> createBorrowingTransaction(
    CreateDisbursementTransactionCommand command,
  ) {
    return _runner.run(() async {
      final contract = await _installments.findContract(command.contractId);
      if (contract == null) {
        throw BusinessException(CreditErrorCode.contractNotFound);
      }
      if (contract.installmentType != InstallmentType.disbursement) {
        throw BusinessException(
          CreditErrorCode.contractInvalidCommand,
          message: '只有放款分期支持补建放款交易',
        );
      }
      if (contract.sourceRefId != null) {
        throw BusinessException(
          CreditErrorCode.contractInvalidCommand,
          message: '该分期已关联放款交易',
        );
      }
      final receiveAccountId = command.receiveAccountId.trim();
      if (receiveAccountId.isEmpty) {
        throw BusinessException(
          CreditErrorCode.contractInvalidCommand,
          message: '请选择放款入账账户',
        );
      }
      await _validateBorrowingAccounts(
        liabilityAccountId: contract.liabilityAccountId,
        receiveAccountId: receiveAccountId,
        bookingRates: command.bookingRates,
      );
      final borrowing = await _ledger.postBorrowing(
        CreditLedgerPostBorrowingCommand(
          bookingRates: command.bookingRates,
          bookId: command.bookId,
          amount: contract.principal,
          liabilityAccountId: contract.liabilityAccountId,
          occurredAt: command.occurredAt,
          receiveAccountId: receiveAccountId,
          note: contract.note,
        ),
      );
      await _ledger.updateOwnership(
        transactionId: borrowing.transactionId,
        ownership: _installmentOwnership(contract.id),
      );
      contract.attachDisbursementTransaction(borrowing.transactionId);
      await _installments.saveAggregate(contract);
      return CreateDisbursementTransactionResult(
        transactionId: borrowing.transactionId,
      );
    });
  }

  @override
  Future<void> delete(DeleteInstallmentCommand command) {
    return _runner.run(() async {
      final contract = await _installments.findContract(command.contractId);
      if (contract == null) {
        throw BusinessException(CreditErrorCode.contractNotFound);
      }
      if (contract.installmentType != InstallmentType.disbursement) {
        throw BusinessException(
          CreditErrorCode.contractInvalidCommand,
          message: '只有放款分期支持该操作',
        );
      }
      await _removal.remove(contract);
    });
  }

  CreditLedgerOwnership _installmentOwnership(String contractId) {
    return CreditLedgerOwnership(
      ownerType: installmentOwnerType,
      ownerId: contractId,
    );
  }

  Future<void> _validateBorrowingAccounts({
    required String liabilityAccountId,
    required String receiveAccountId,
    required BookingRates? bookingRates,
  }) async {
    final liability = await _ledger.findAccount(liabilityAccountId);
    final receive = await _ledger.findAccount(receiveAccountId);
    if (liability == null || receive == null) {
      throw BusinessException(
        CreditErrorCode.contractInvalidCommand,
        message: '借款账户或到账账户不存在',
      );
    }
    if (liability.balance.currency != receive.balance.currency) {
      throw BusinessException(
        CreditErrorCode.contractInvalidCommand,
        message: '放款到账账户必须与贷款账户币种相同',
      );
    }
    if (liability.balance.currency != ledgerBaseCurrency &&
        bookingRates == null) {
      throw BusinessException(
        CreditErrorCode.contractInvalidCommand,
        message: '缺少 ${liability.balance.currency.code} 入账汇率',
      );
    }
  }
}

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);
