import '../../../application/shared/app_settings_store.dart';
import 'package:smartflow/design_system/design_system.dart';

const pullToCreateSensitivityOptions =
    <SfSelectOption<PullToCreateSensitivity>>[
      SfSelectOption(value: PullToCreateSensitivity.sensitive, label: '灵敏'),
      SfSelectOption(value: PullToCreateSensitivity.standard, label: '标准'),
      SfSelectOption(value: PullToCreateSensitivity.cautious, label: '稳妥'),
    ];
