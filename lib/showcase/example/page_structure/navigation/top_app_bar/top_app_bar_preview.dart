import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';
import 'package:remixicon/remixicon.dart';
import 'package:smartflow/design_system/token/component.dart';
import '../header_stage.dart';

enum _TitleMode { standard, large, custom }

class TopAppBarPlayground extends StatefulWidget {
  const TopAppBarPlayground({super.key});
  @override
  State<TopAppBarPlayground> createState() => _TopAppBarPlaygroundState();
}

class _TopAppBarPlaygroundState extends State<TopAppBarPlayground> {
  final _scroll = ScrollController();
  var _mode = _TitleMode.large;
  var _finish = SfSurfaceFinish.glass;
  var _alignment = SfTopAppBarTitleAlignment.page;
  var _back = true;
  var _bottom = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final actions = [headerMenu(context)];
    void back() => showcaseMessage(context, '返回');
    final bottom = _bottom ? const SfProgressIndicator.linear(value: .6) : null;
    final bar = switch (_mode) {
      _TitleMode.standard => SfTopAppBar(
        title: '收藏夹',
        subtitle: '最近添加',
        titleAlignment: _alignment,
        material: _finish,
        showBackButton: _back,
        onBack: back,
        actions: actions,
        bottom: bottom,
      ),
      _TitleMode.large => SfTopAppBar.large(
        title: '收藏夹',
        scrollController: _scroll,
        titleAlignment: _alignment,
        material: _finish,
        showBackButton: _back,
        onBack: back,
        actions: actions,
        bottom: bottom,
      ),
      _TitleMode.custom => SfTopAppBar.custom(
        titleContent: const SfTabBar(labels: ['文章', '图片']),
        titleAlignment: _alignment,
        material: _finish,
        showBackButton: _back,
        onBack: back,
        actions: actions,
        bottom: bottom,
      ),
    };
    return ShowcasePlayground(
      previewOnPage: true,
      preview: NavigationStage(
        child: SizedBox(
          height: AppComponentTokens.chromeAppearancePreviewHeight,
          child: DefaultTabController(
            length: 2,
            child: Column(
              children: [
                bar,
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final tabs = DefaultTabController.of(context);
                      return ListenableBuilder(
                        listenable: tabs,
                        builder: (context, _) {
                          final pictures =
                              _mode == _TitleMode.custom && tabs.index == 1;
                          const names = [
                            '旅行计划',
                            '周末清单',
                            '城市漫步',
                            '读书笔记',
                            '摄影记录',
                            '美食地图',
                            '运动日记',
                          ];
                          return ListView.builder(
                            controller: _scroll,
                            padding: EdgeInsets.zero,
                            itemCount: names.length,
                            itemBuilder: (context, index) => ListTile(
                              leading: Icon(
                                pictures
                                    ? RemixIcons.image_line
                                    : RemixIcons.file_text_line,
                              ),
                              title: Text(
                                names[index],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      controls: [
        ShowcaseChoice(
          label: '标题形式',
          property: 'SfTopAppBar',
          value: _mode,
          options: const {
            _TitleMode.standard: '标准标题',
            _TitleMode.large: '滚动大标题',
            _TitleMode.custom: '自定义页签',
          },
          onChanged: (mode) {
            if (_scroll.hasClients) _scroll.jumpTo(0);
            setState(() => _mode = mode);
          },
        ),
        ShowcaseChoice(
          label: '标题对齐',
          property: 'titleAlignment',
          value: _alignment,
          options: const {
            SfTopAppBarTitleAlignment.page: '整屏居中',
            SfTopAppBarTitleAlignment.start: '起始边',
            SfTopAppBarTitleAlignment.remainingSpace: '剩余空间居中',
          },
          onChanged: (value) => setState(() => _alignment = value),
        ),
        ShowcaseChoice(
          label: '材质',
          property: 'material',
          value: _finish,
          options: navigationFinishes,
          onChanged: (value) => setState(() => _finish = value),
        ),
        ShowcaseToggle(
          label: '返回按钮',
          property: 'showBackButton',
          value: _back,
          onChanged: (value) => setState(() => _back = value),
        ),
        ShowcaseToggle(
          label: '底部进度条',
          property: 'bottom',
          value: _bottom,
          onChanged: (value) => setState(() => _bottom = value),
        ),
      ],
    );
  }
}

class TopAppBarPreview extends StatefulWidget {
  const TopAppBarPreview({super.key});

  @override
  State<TopAppBarPreview> createState() => _TopAppBarPreviewState();
}

class _TopAppBarPreviewState extends State<TopAppBarPreview> {
  var _accountFilter = 0;
  var _assetViewId = 'daily';

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space24,
    children: [
      headerExample(
        context,
        '返回与页面名称',
        SfTopAppBar(
          title: '账户详情',
          onBack: () => showcaseMessage(context, '返回'),
          actions: [
            SfIconButton(
              icon: const Icon(RemixIcons.edit_line),
              tooltip: '编辑账户',
              onPressed: () => showcaseMessage(context, '编辑账户'),
            ),
            headerMenu(context),
          ],
        ),
      ),

      headerExample(
        context,
        '整屏居中与自适应账户筛选',
        SfTopAppBar.custom(
          showBackButton: false,
          singleRow: true,
          titleAlignment: SfTopAppBarTitleAlignment.page,
          leading: SfSelectMenu<String>.navigation(
            label: _assetViewId == 'default' ? '默认' : '日常收支与长期规划',
            tooltip: '切换视图',
            value: _assetViewId,
            onChanged: (id) => setState(() => _assetViewId = id),
            options: const [
              SfSelectOption(value: 'default', label: '默认'),
              SfSelectOption(value: 'daily', label: '日常收支与长期规划'),
            ],
            actions: [
              SfMenuItem.action(
                label: '新建',
                onPressed: () => showcaseMessage(context, '新建视图'),
              ),
              SfMenuItem.action(
                label: '管理',
                onPressed: () => showcaseMessage(context, '管理视图'),
              ),
            ],
          ),
          titleContent: SfSegmentedButton<int>(
            header: true,
            overflow: SfSegmentOverflow.menu,
            segments: const [
              SfSegment(value: 0, label: '全部'),
              SfSegment(value: 1, label: '资产'),
              SfSegment(value: 2, label: '负债'),
            ],
            selected: _accountFilter,
            onChanged: (value) => setState(() => _accountFilter = value),
          ),
          actions: [
            SfIconButton(
              icon: const Icon(RemixIcons.add_line),
              tooltip: '新建账户',
              onPressed: () => showcaseMessage(context, '新建账户'),
            ),
          ],
        ),
      ),

      headerExample(
        context,
        '页面名称与保存',
        SfTopAppBar(
          title: '编辑账户',
          onBack: () => showcaseMessage(context, '返回'),
          actions: [
            SfButton(
              label: '保存',
              onPressed: () => showcaseMessage(context, '保存'),
            ),
          ],
        ),
      ),
      headerExample(
        context,
        '长标题与禁用状态',
        SfTopAppBar(
          title: '二级页标题文案很长时会省略',
          subtitle: '页面说明文案',
          onBack: () => showcaseMessage(context, '返回'),
          actions: const [
            SfIconButton(
              icon: Icon(RemixIcons.delete_bin_line),
              tooltip: '暂不可删除',
              onPressed: null,
            ),
          ],
        ),
      ),
    ],
  );
}
