import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/credit/valobj/installment_contract_terms.dart';

class CreateDisbursementInstallmentCommand {
  const CreateDisbursementInstallmentCommand({
    required this.bookingRates,
    this.bookId,
    this.name,
    required this.liabilityAccountId,
    required this.principal,
    required this.borrowingAt,
    this.disbursementAccountId,
    this.note,
    this.counterpartyId,
    required this.stageTerms,
  });

  final BookingRates bookingRates;
  final String? bookId;
  final String liabilityAccountId;
  final String? name;

  /// 放款入账账户。为空时只记录分期与计划，不创建借入交易。
  final String? disbursementAccountId;
  final Money principal;

  /// 借款时间，同时作为借入交易的业务时间；日期部分作为合同借款日。
  final DateTime borrowingAt;

  final String? note;
  final String? counterpartyId;
  final InstallmentContractTerms stageTerms;
}

class DisbursementInstallmentResult {
  const DisbursementInstallmentResult({
    required this.contractId,
    this.disbursementTransactionId,
  });

  /// 分期与合同共用的稳定身份。
  final String contractId;
  final String? disbursementTransactionId;
}

class CreateDisbursementTransactionCommand {
  const CreateDisbursementTransactionCommand({
    required this.bookingRates,
    this.bookId,
    required this.contractId,
    required this.receiveAccountId,
    required this.occurredAt,
  });

  final BookingRates bookingRates;
  final String? bookId;
  final String contractId;
  final String receiveAccountId;

  /// 交易业务时间，默认当前时间，可按实际补录调整。
  final DateTime occurredAt;
}

class CreateDisbursementTransactionResult {
  const CreateDisbursementTransactionResult({required this.transactionId});

  final String transactionId;
}
