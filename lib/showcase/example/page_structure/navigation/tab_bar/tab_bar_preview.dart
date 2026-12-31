import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

class TabBarPlayground extends StatefulWidget {
  const TabBarPlayground({super.key});
  @override
  State<TabBarPlayground> createState() => _TabBarPlaygroundState();
}

class _TabBarPlaygroundState extends State<TabBarPlayground> {
  var _variant = SfTabBarVariant.pill;
  var _layout = SfTabBarLayout.intrinsic;
  @override
  Widget build(BuildContext context) {
    final scroll = _layout == SfTabBarLayout.scroll;
    final labels = [
      '概览',
      '趋势',
      '明细',
      if (scroll) ...['分类', '对比', '收藏', '归档'],
    ];
    return ShowcasePlayground(
      preview: DefaultTabController(
        length: labels.length,
        child: Column(
          children: [
            SfTabBar(labels: labels, variant: _variant, layout: _layout),
            SizedBox(
              height: AppSpacing.space48 * 2,
              child: TabBarView(
                children: [
                  for (final label in labels) Center(child: Text('$label内容')),
                ],
              ),
            ),
          ],
        ),
      ),
      controls: [
        ShowcaseChoice(
          label: '指示器',
          property: 'variant',
          value: _variant,
          options: const {
            SfTabBarVariant.pill: '胶囊',
            SfTabBarVariant.underline: '下划线',
            SfTabBarVariant.text: '纯文字',
          },
          onChanged: (value) => setState(() => _variant = value),
        ),
        ShowcaseChoice(
          label: '布局',
          property: 'layout',
          value: _layout,
          options: const {
            SfTabBarLayout.intrinsic: '按内容居中',
            SfTabBarLayout.equal: '等宽',
            SfTabBarLayout.scroll: '横向滚动',
          },
          onChanged: (value) => setState(() => _layout = value),
        ),
      ],
    );
  }
}

class TabBarPreview extends StatefulWidget {
  const TabBarPreview({super.key});
  @override
  State<TabBarPreview> createState() => _TabBarPreviewState();
}

class _TabBarPreviewState extends State<TabBarPreview>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 2, vsync: this);
  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ShowcaseState(
    label: '滑动切换同一列表',
    child: SfCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          SfTabBar(
            controller: _tabs,
            labels: const ['全部', '已收藏'],
            layout: SfTabBarLayout.equal,
            variant: SfTabBarVariant.underline,
          ),
          ListenableBuilder(
            listenable: _tabs,
            builder: (context, _) => SfTabSwipeRegion<int>(
              values: const [0, 1],
              selected: _tabs.index,
              onChanged: _tabs.animateTo,
              child: Column(
                children: [
                  const ListTile(
                    leading: Icon(Icons.star_rounded),
                    title: Text('旅行计划'),
                  ),
                  if (_tabs.index == 0)
                    const ListTile(
                      leading: Icon(Icons.star_outline_rounded),
                      title: Text('周末清单'),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
