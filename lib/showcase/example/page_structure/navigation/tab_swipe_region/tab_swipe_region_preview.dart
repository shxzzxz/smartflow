import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

import '../header_stage.dart';

class TabSwipeRegionPreview extends StatefulWidget {
  const TabSwipeRegionPreview({super.key});

  @override
  State<TabSwipeRegionPreview> createState() => _TabSwipeRegionPreviewState();
}

class _TabSwipeRegionPreviewState extends State<TabSwipeRegionPreview> {
  var _tab = 0;

  @override
  Widget build(BuildContext context) => headerExample(
    context,
    '中间悬浮 Tab',
    Column(
      children: [
        AppPageHeader.custom(
          onBack: () => showcaseMessage(context, '返回'),
          titleContent: SfSegmentedButton<int>(
            header: true,
            segments: const [
              SfSegment(value: 0, label: '支出'),
              SfSegment(value: 1, label: '收入'),
            ],
            selected: _tab,
            onChanged: (tab) => setState(() => _tab = tab),
          ),
          actions: [
            AppHeaderIconButton(
              icon: RemixIcons.add_line,
              tooltip: '新建',
              onPressed: () => showcaseMessage(context, '新建'),
            ),
            headerMenu(context),
          ],
        ),
        AppTabSwipeRegion<int>(
          values: const [0, 1],
          selected: _tab,
          onChanged: (tab) => setState(() => _tab = tab),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.space24),
            child: Center(
              child: Text('当前：${_tab == 0 ? '支出' : '收入'} · 左右滑动切换'),
            ),
          ),
        ),
      ],
    ),
  );
}
