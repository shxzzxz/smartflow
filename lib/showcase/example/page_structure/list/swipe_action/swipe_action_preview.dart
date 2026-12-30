import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/list.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';
import 'package:smartflow/showcase/framework/showcase_stage.dart';

enum _SwipeSide { start, end, both }

class SwipeActionPlayground extends StatefulWidget {
  const SwipeActionPlayground({super.key});
  @override
  State<SwipeActionPlayground> createState() => _SwipeActionPlaygroundState();
}

class _SwipeActionPlaygroundState extends State<SwipeActionPlayground> {
  var _mode = SfSwipeActionMode.trigger;
  var _side = _SwipeSide.start;
  var _two = true, _haptic = true, _enabled = true;
  var _width = AppListTokens.swipeButtonWidth;

  @override
  Widget build(BuildContext context) {
    final edit = SfSwipeActionItem(
      label: '编辑',
      icon: Icons.edit_outlined,
      onTriggered: () => showcaseMessage(context, '已触发编辑'),
    );
    final delete = SfSwipeActionItem(
      label: '删除',
      icon: Icons.delete_outline,
      tone: SfActionTone.danger,
      onTriggered: () => showcaseMessage(context, '已触发删除'),
    );
    final start = _side == _SwipeSide.end
        ? const <SfSwipeActionItem>[]
        : [edit, if (_two) delete];
    final end = _side == _SwipeSide.start
        ? const <SfSwipeActionItem>[]
        : [delete, if (_two) edit];
    return ShowcaseTabbedPlayground(
      preview: SfListSection(
        key: const ValueKey('playground-swipe'),
        children: [
          SfSwipeAction(
            mode: _mode,
            enabled: _enabled,
            hapticFeedback: _haptic,
            startActions: start,
            endActions: end,
            style: SfSwipeActionStyle(actionWidth: _width),
            child: SfListItem(
              title: '午餐',
              value: '−¥35.00',
              leading: const Icon(Icons.restaurant_outlined),
              description: !_enabled
                  ? '滑动已禁用'
                  : switch (_side) {
                      _SwipeSide.start => '向右滑',
                      _SwipeSide.end => '向左滑',
                      _SwipeSide.both => '向左或向右滑',
                    },
            ),
          ),
        ],
      ),
      common: [
        ShowcaseChoice(
          label: '模式',
          controlKey: const ValueKey('swipe-mode'),
          property: 'mode',
          value: _mode,
          options: const {
            SfSwipeActionMode.trigger: '松手触发',
            SfSwipeActionMode.reveal: '展开操作',
          },
          onChanged: (value) => setState(() => _mode = value),
        ),
        ShowcaseChoice(
          label: '操作侧',
          property: 'startActions / endActions',
          value: _side,
          options: const {
            _SwipeSide.start: '起始侧',
            _SwipeSide.end: '结束侧',
            _SwipeSide.both: '双侧',
          },
          onChanged: (value) => setState(() => _side = value),
        ),
        ShowcaseToggle(
          label: '每侧两个操作',
          property: 'startActions / endActions',
          value: _two,
          onChanged: (value) => setState(() => _two = value),
        ),
      ],
      appearance: [
        if (_mode == SfSwipeActionMode.reveal)
          ShowcaseSlider(
            label: '展开按钮宽度',
            property: 'style.actionWidth',
            value: _width,
            min: AppSpacing.space48,
            max: AppSpacing.space48 * 2,
            onChanged: (value) => setState(() => _width = value),
          ),
      ],
      interaction: [
        ShowcaseToggle(
          label: '启用滑动',
          property: 'enabled',
          value: _enabled,
          onChanged: (value) => setState(() => _enabled = value),
        ),
        ShowcaseToggle(
          label: '触觉反馈',
          property: 'hapticFeedback',
          value: _haptic,
          onChanged: (value) => setState(() => _haptic = value),
        ),
      ],
    );
  }
}

class SwipeActionPreview extends StatelessWidget {
  const SwipeActionPreview({super.key});

  @override
  Widget build(BuildContext context) {
    SfSwipeActionItem edit(String name) => SfSwipeActionItem(
      label: '编辑',
      icon: Icons.edit_outlined,
      onTriggered: () => showcaseMessage(context, name),
    );
    SfSwipeActionItem delete(String name) => SfSwipeActionItem(
      label: '删除',
      icon: Icons.delete_outline,
      tone: SfActionTone.danger,
      onTriggered: () => showcaseMessage(context, name),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space20,
      children: [
        showcaseGroup('滑动后松手执行', [
          SfListSection(
            children: [
              SfSwipeAction(
                startActions: [edit('单操作已触发编辑')],
                child: const SfListItem(
                  title: '午餐',
                  value: '−¥35.00',
                  leading: Icon(Icons.restaurant_outlined),
                  description: '右滑编辑',
                ),
              ),
              SfSwipeAction(
                startActions: [edit('双操作已触发编辑'), delete('双操作已触发删除')],
                child: const SfListItem(
                  title: '超市',
                  value: '−¥128.60',
                  leading: Icon(Icons.shopping_basket_outlined),
                  description: '右滑编辑，继续滑动切换到删除',
                ),
              ),
            ],
          ),
        ], background: ShowcaseBackground.dots),
        showcaseGroup('滑动后点击操作', [
          SfListSection(
            children: [
              SfSwipeAction(
                mode: SfSwipeActionMode.reveal,
                startActions: [edit('已编辑咖啡记录')],
                endActions: [delete('已删除咖啡记录')],
                child: const SfListItem(
                  title: '咖啡',
                  value: '−¥28.00',
                  leading: Icon(Icons.coffee_outlined),
                  description: '右滑展开编辑，左滑展开删除',
                ),
              ),
            ],
          ),
        ], background: ShowcaseBackground.dots),
      ],
    );
  }
}
