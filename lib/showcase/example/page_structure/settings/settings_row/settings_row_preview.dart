import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

class SettingsRowPreview extends StatelessWidget {
  const SettingsRowPreview({super.key});

  @override
  Widget build(BuildContext context) => AppSettingsRow(
    label: '外观设置',
    description: '调整主题和页面背景',
    onTap: () => showcaseMessage(context, '已打开外观设置示例'),
    child: const Icon(Icons.chevron_right_rounded),
  );
}
