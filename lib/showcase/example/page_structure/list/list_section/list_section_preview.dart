import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_stage.dart';

import 'list_section_playground.dart';

class ListSectionPreview extends StatefulWidget {
  const ListSectionPreview({super.key});
  @override
  State<ListSectionPreview> createState() => _ListSectionPreviewState();
}

class _ListSectionPreviewState extends State<ListSectionPreview> {
  var _expanded = true;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space20,
    children: [
      showcaseGroup('分组外观', [
        showcasePair(
          _variant('填充', SfListSectionVariant.filled),
          _variant('描边', SfListSectionVariant.outlined),
        ),
        _variant('平面', SfListSectionVariant.plain),
      ], background: ShowcaseBackground.dots),
      showcaseGroup('分隔线对比', [
        showcasePair(
          _dividers(SfListDividerMode.full),
          _dividers(SfListDividerMode.inset),
        ),
        showcasePair(
          _dividers(SfListDividerMode.aligned),
          _dividers(SfListDividerMode.none),
        ),
      ]),
      showcaseGroup('展开与收起', [
        SfListSection.expandable(
          title: '储蓄账户',
          trailing: const Text('¥32,680.00'),
          expanded: _expanded,
          onExpandedChanged: (value) => setState(() => _expanded = value),
          children: const [
            SfListItem(
              title: '招商银行',
              leading: Icon(Icons.account_balance_outlined),
              value: '¥12,680.00',
            ),
            SfListItem(
              title: '工商银行',
              leading: Icon(Icons.account_balance_outlined),
              value: '¥20,000.00',
            ),
          ],
        ),
      ], background: ShowcaseBackground.dots),
      showcaseGroup('表面材质', [
        showcasePair(
          _material(SfSurfaceFinish.flat),
          _material(SfSurfaceFinish.soft),
        ),
        showcasePair(
          _material(SfSurfaceFinish.translucent),
          _material(SfSurfaceFinish.frosted),
        ),
      ], background: ShowcaseBackground.landscape),
      showcaseGroup('玻璃模糊对比', [
        showcasePair(
          _material(SfSurfaceFinish.glass, backdrop: false),
          _material(SfSurfaceFinish.glass),
        ),
      ], background: ShowcaseBackground.landscape),
    ],
  );

  Widget _variant(String label, SfListSectionVariant variant) => SfListSection(
    variant: variant,
    children: [
      SfListItem(title: label, leading: const Icon(Icons.layers_outlined)),
    ],
  );

  Widget _dividers(SfListDividerMode mode) => SfListSection(
    title: dividerNames[mode],
    divider: mode,
    variant: SfListSectionVariant.outlined,
    children: const [
      SfListItem(title: '账户', leading: Icon(Icons.wallet_outlined)),
      SfListItem(title: '分类', leading: Icon(Icons.category_outlined)),
    ],
  );

  Widget _material(SfSurfaceFinish finish, {bool backdrop = true}) =>
      SfListSection(
        style: SfListSectionStyle(material: finish, materialBackdrop: backdrop),
        children: [
          SfListItem(title: backdrop ? finishNames[finish]! : '玻璃 · 无模糊'),
        ],
      );
}
