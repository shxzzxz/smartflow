import 'package:flutter/material.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_controls.dart';
import 'package:smartflow/design_system/showcase/framework/showcase_playground.dart';
import 'package:smartflow/design_system/widget/display/app_section_card.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';

class SectionCardPlayground extends StatefulWidget {
  const SectionCardPlayground({super.key});

  @override
  State<SectionCardPlayground> createState() => _SectionCardPlaygroundState();
}

class _SectionCardPlaygroundState extends State<SectionCardPlayground> {
  var _variant = AppSurfaceVariant.filled;
  var _emphasis = AppSectionEmphasis.secondary;
  var _longTitle = false;
  var _subtitle = true;
  var _action = true;
  var _tapCount = 0;

  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    previewOnPage: true,
    onReset: () => setState(() {
      _variant = AppSurfaceVariant.filled;
      _emphasis = AppSectionEmphasis.secondary;
      _longTitle = false;
      _subtitle = true;
      _action = true;
      _tapCount = 0;
    }),
    preview: AppSectionCard(
      key: const ValueKey('playground-section'),
      title: _longTitle ? '较长的分组标题与操作按实际可用宽度排列' : '分组标题',
      subtitle: _subtitle ? '辅助说明补充分组内容' : null,
      variant: _variant,
      emphasis: _emphasis,
      onTitleTap: _action ? () => setState(() => _tapCount++) : null,
      titleActionIcon: _action ? Icons.chevron_right : null,
      trailing: _action
          ? TextButton(
              onPressed: () => setState(() => _tapCount++),
              child: const Text('查看全部'),
            )
          : null,
      child: Text('内容由调用方组合，已触发 $_tapCount 次'),
    ),
    controls: [
      ShowcaseChoice<AppSurfaceVariant>(
        label: '变体',
        property: 'variant',
        value: _variant,
        options: const {
          AppSurfaceVariant.filled: '填充',
          AppSurfaceVariant.outlined: '描边',
        },
        onChanged: (value) => setState(() => _variant = value),
      ),
      ShowcaseChoice<AppSectionEmphasis>(
        label: '标题强调',
        property: 'emphasis',
        value: _emphasis,
        options: const {
          AppSectionEmphasis.secondary: '次级',
          AppSectionEmphasis.primary: '主要',
        },
        onChanged: (value) => setState(() => _emphasis = value),
      ),
      ShowcaseToggle(
        label: '长标题',
        property: 'title',
        value: _longTitle,
        onChanged: (value) => setState(() => _longTitle = value),
      ),
      ShowcaseToggle(
        label: '辅助说明',
        property: 'subtitle',
        value: _subtitle,
        onChanged: (value) => setState(() => _subtitle = value),
      ),
      ShowcaseToggle(
        label: '标题与右侧操作',
        property: 'onTitleTap / trailing',
        value: _action,
        onChanged: (value) => setState(() => _action = value),
      ),
    ],
  );
}
