import 'package:smartflow/application/credit/credit_query_api.dart';
import 'package:smartflow/design_system/design_system.dart';

SfLabelData contractStatusBadgePresentation(InstallmentContractStatus status) {
  return switch (status) {
    InstallmentContractStatus.active => const SfLabelData(
      label: '进行中',
      tone: SfStatusTone.primary,
    ),
    InstallmentContractStatus.settled => const SfLabelData(
      label: '已结清',
      tone: SfStatusTone.success,
    ),
  };
}
