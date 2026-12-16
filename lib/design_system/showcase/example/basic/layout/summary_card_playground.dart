import 'package:flutter/material.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_controls.dart';
import 'package:smartflow/design_system/showcase/framework/showcase_playground.dart';
import 'package:smartflow/design_system/widget/display/app_label.dart';
import 'package:smartflow/design_system/widget/display/app_summary_card.dart';

class SummaryCardPlayground extends StatefulWidget {
  const SummaryCardPlayground({super.key});

  @override
  State<SummaryCardPlayground> createState() => _SummaryCardPlaygroundState();
}

class _SummaryCardPlaygroundState extends State<SummaryCardPlayground> {
  var _variant = AppSummaryCardVariant.surface;
  var _count = 3;
  var _longTitle = false;
  var _supporting = true;
  var _trailing = true;

  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    previewOnPage: true,
    onReset: () => setState(() {
      _variant = AppSummaryCardVariant.surface;
      _count = 3;
      _longTitle = false;
      _supporting = true;
      _trailing = true;
    }),
    preview: AppSummaryCard(
      key: const ValueKey('playground-summary'),
      title: _longTitle ? '较长的概览标题与右侧标注根据实际宽度排列' : '示例概览',
      variant: _variant,
      trailing: _trailing
          ? const AppLabel(label: '汇总', size: AppLabelSize.compact)
          : null,
      mainItems: [
        for (var index = 0; index < _count; index++)
          AppSummaryItem(
            label: '指标 ${index + 1}',
            value: '${128 * (index + 1)}',
          ),
      ],
      supportingItems: _supporting
          ? const [
              AppSummaryItem(
                label: '说明',
                value: '辅助信息随窄屏和大字号调整列数',
                span: 2,
                maxLines: 2,
              ),
              AppSummaryItem(label: '范围', value: '本月'),
              AppSummaryItem(label: '来源', value: '示例'),
            ]
          : const [],
    ),
    controls: [
      ShowcaseChoice<AppSummaryCardVariant>(
        label: '变体',
        property: 'variant',
        controlKey: const ValueKey('summary-variant'),
        value: _variant,
        options: const {
          AppSummaryCardVariant.surface: '普通表面',
          AppSummaryCardVariant.accent: '强调表面',
        },
        onChanged: (value) => setState(() => _variant = value),
      ),
      ShowcaseChoice<int>(
        label: '主要指标数量',
        property: 'mainItems',
        value: _count,
        options: const {1: '1', 2: '2', 3: '3', 4: '4'},
        onChanged: (value) => setState(() => _count = value),
      ),
      ShowcaseToggle(
        label: '长标题',
        property: 'title',
        value: _longTitle,
        onChanged: (value) => setState(() => _longTitle = value),
      ),
      ShowcaseToggle(
        label: '辅助信息',
        property: 'supportingItems',
        value: _supporting,
        onChanged: (value) => setState(() => _supporting = value),
      ),
      ShowcaseToggle(
        label: '右侧标注',
        property: 'trailing',
        value: _trailing,
        onChanged: (value) => setState(() => _trailing = value),
      ),
    ],
  );
}
