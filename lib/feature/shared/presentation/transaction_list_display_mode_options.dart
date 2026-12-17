import '../../../application/shared/app_settings_store.dart';
import 'package:smartflow/design_system/design_system.dart';

const transactionListDisplayModeOptions =
    <AppSelectOption<TransactionListDisplayMode>>[
      AppSelectOption(value: TransactionListDisplayMode.standard, label: '标准'),
      AppSelectOption(value: TransactionListDisplayMode.compact, label: '紧凑'),
    ];
