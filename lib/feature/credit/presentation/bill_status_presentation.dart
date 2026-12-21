import '../../../application/credit/credit_query_api.dart';
import 'package:smartflow/design_system/design_system.dart';

String billStatusLabel(BillStatus status) {
  return switch (status) {
    BillStatus.open => '累积中',
    BillStatus.billed => '已出账',
    BillStatus.settled => '已了结',
  };
}

SfLabelData billStatusBadgePresentation(BillStatus status) {
  return switch (status) {
    BillStatus.open => SfLabelData(
      label: billStatusLabel(status),
      tone: SfStatusTone.primary,
    ),
    BillStatus.billed => SfLabelData(
      label: billStatusLabel(status),
      tone: SfStatusTone.warning,
    ),
    BillStatus.settled => SfLabelData(
      label: billStatusLabel(status),
      tone: SfStatusTone.success,
    ),
  };
}
