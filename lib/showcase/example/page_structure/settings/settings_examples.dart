import 'package:smartflow/showcase/catalog/showcase_example.dart';

import 'settings_row/settings_row_preview.dart';
import 'settings_select_row/settings_select_row_preview.dart';
import 'settings_switch_row/settings_switch_row_preview.dart';

final settingsExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'settingsRows',
    category: '设置项',
    title: '设置行',
    componentNames: 'AppSettingsRow',
    keywords: ['整行', '说明'],
    description: '点击整行触发操作。',
    previewBuilder: (_) => const SettingsRowPreview(),
  ),
  ShowcaseExample(
    id: 'settingsSwitchRow',
    category: '设置项',
    title: '开关设置行',
    componentNames: 'AppSettingsSwitchRow',
    keywords: ['整行', '设置'],
    description: '点击整行切换余额显示。',
    previewBuilder: (_) => const SettingsSwitchRowPreview(),
  ),
  ShowcaseExample(
    id: 'settingsSelectRow',
    category: '设置项',
    title: '选择设置行',
    componentNames: 'AppSettingsSelectRow',
    keywords: ['整行', '设置'],
    description: '点击整行调整下拉灵敏度。',
    previewBuilder: (_) => const SettingsSelectRowPreview(),
  ),
];
