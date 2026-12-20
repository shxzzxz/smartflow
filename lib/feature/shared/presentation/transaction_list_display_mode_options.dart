import '../../../application/shared/app_settings_store.dart';
import 'package:smartflow/design_system/design_system.dart';

const transactionListDisplayModeOptions =
    <SfSelectOption<TransactionListDisplayMode>>[
      SfSelectOption(value: TransactionListDisplayMode.standard, label: '标准'),
      SfSelectOption(value: TransactionListDisplayMode.compact, label: '紧凑'),
    ];
