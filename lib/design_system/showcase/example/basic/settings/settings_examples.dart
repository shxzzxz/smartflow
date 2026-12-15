import 'package:smartflow/design_system/showcase/catalog/showcase_example.dart';
import 'package:smartflow/design_system/showcase/example/basic/settings/settings_rows_preview.dart';

final settingsExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'settingsRows',
    category: '设置项',
    title: '设置行',
    componentNames:
        'AppSettingsRow / AppSettingsSwitchRow / AppSettingsSelectRow',
    keywords: ['设置', '开关', '选择', '整行', '说明'],
    description: '设置、开关、选择的呈现与交互。',
    previewBuilder: (_) => const SettingsRowsPreview(),
  ),
];
