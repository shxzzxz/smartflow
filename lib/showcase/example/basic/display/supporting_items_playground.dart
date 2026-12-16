import 'package:flutter/material.dart';

import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';
import 'package:smartflow/design_system/widget/display/app_supporting_items.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_tone.dart';

class SupportingItemsPlayground extends StatefulWidget {
  const SupportingItemsPlayground({super.key});

  @override
  State<SupportingItemsPlayground> createState() =>
      _SupportingItemsPlaygroundState();
}

class _SupportingItemsPlaygroundState extends State<SupportingItemsPlayground> {
  var _tone = AppStatusTone.neutral;
  var _longText = false;
  var _multiple = true;

  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    onReset: () => setState(() {
      _tone = AppStatusTone.neutral;
      _longText = false;
      _multiple = true;
    }),
    preview: AppSupportingItems(
      key: const ValueKey('playground-supporting'),
      items: [
        AppSupportingItem(_longText ? '较长的单项辅助信息在当前宽度内省略' : '更新于 07-25'),
        if (_multiple) const AppSupportingItem('2 个阶段'),
        if (_multiple) AppSupportingItem('需关注', tone: _tone),
      ],
    ),
    controls: [
      ShowcaseToggle(
        label: '长单项',
        property: 'items.text',
        value: _longText,
        onChanged: (value) => setState(() => _longText = value),
      ),
      ShowcaseToggle(
        label: '多项信息',
        property: 'items',
        value: _multiple,
        onChanged: (value) => setState(() => _multiple = value),
      ),
      if (_multiple)
        ShowcaseChoice<AppStatusTone>(
          label: '末项语义',
          property: 'items.tone',
          value: _tone,
          options: {for (final tone in AppStatusTone.values) tone: tone.name},
          onChanged: (value) => setState(() => _tone = value),
        ),
    ],
  );
}
