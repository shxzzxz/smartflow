import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';

class SummaryCardPlayground extends StatefulWidget {
  const SummaryCardPlayground({super.key});

  @override
  State<SummaryCardPlayground> createState() => _SummaryCardPlaygroundState();
}

class _SummaryCardPlaygroundState extends State<SummaryCardPlayground> {
  var _variant = SfSummaryCardVariant.surface;
  static const _metrics = [
    SfSummaryItem(label: '收入', value: '18,600.00'),
    SfSummaryItem(label: '支出', value: '10,340.00'),
    SfSummaryItem(label: '结余', value: '8,260.00'),
    SfSummaryItem(label: '预算', value: '12,000.00'),
  ];
  var _count = 2;
  var _longTitle = false;
  var _supporting = true;
  var _trailing = true;

  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    previewOnPage: true,
    preview: SfSummaryCard(
      key: const ValueKey('playground-summary'),
      title: _longTitle ? '家庭日常支出与年度旅行计划联合账本' : '家庭账本',
      variant: _variant,
      trailing: _trailing
          ? const SfLabel(label: '汇总', size: SfLabelSize.small)
          : null,
      mainItems: _metrics.take(_count).toList(),
      supportingItems: _supporting
          ? const [
              SfSummaryItem(
                label: '统计期间',
                value: '2026 年 1 月至 12 月',
                span: 2,
                maxLines: 2,
              ),
              SfSummaryItem(label: '币种', value: '人民币'),
              SfSummaryItem(label: '成员', value: '3 人'),
            ]
          : const [],
    ),
    controls: [
      ShowcaseChoice<SfSummaryCardVariant>(
        label: '变体',
        property: 'variant',
        controlKey: const ValueKey('summary-variant'),
        value: _variant,
        options: const {
          SfSummaryCardVariant.surface: '普通表面',
          SfSummaryCardVariant.accent: '强调表面',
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
