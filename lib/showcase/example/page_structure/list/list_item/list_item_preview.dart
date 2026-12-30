import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';
import 'package:smartflow/showcase/framework/showcase_stage.dart';

const _options = [
  SfSelectOption(value: 0, label: '灵敏'),
  SfSelectOption(value: 1, label: '标准'),
  SfSelectOption(value: 2, label: '稳妥'),
];

enum _ItemKind { normal, navigation, toggle, select, custom }

class ListItemPlayground extends StatefulWidget {
  const ListItemPlayground({super.key});
  @override
  State<ListItemPlayground> createState() => _ListItemPlaygroundState();
}

class _ListItemPlaygroundState extends State<ListItemPlayground> {
  var _kind = _ItemKind.navigation;
  var _size = SfListItemSize.medium;
  var _hasIcon = true,
      _hasDescription = true,
      _hasValue = true,
      _hasBottom = false,
      _hasTrailing = false;
  var _selected = false,
      _enabled = true,
      _scale = true,
      _toggle = true,
      _longPress = false;
  var _choice = 1;
  var _level = .6;

  void _tap() => showcaseMessage(context, '已打开显示偏好');
  void _hold() => showcaseMessage(context, '已长按列表项');

  @override
  Widget build(BuildContext context) {
    final leading = _hasIcon
        ? Icon(Icons.tune_rounded, color: Theme.of(context).colorScheme.primary)
        : null;
    final description = !_hasDescription
        ? null
        : switch (_kind) {
            _ItemKind.toggle => '在首页显示账户余额',
            _ItemKind.select => '调整下拉记账的触发距离',
            _ => '控制列表的显示与交互',
          };
    final trailing = _hasTrailing ? const SfLabel(label: '推荐') : null;
    final value = _hasValue
        ? (_hasBottom ? '${(_level * 100).round()}%' : '标准')
        : null;
    final bottom = _hasBottom
        ? SfSlider(
            value: _level,
            min: 0,
            max: 1,
            onChanged: (value) => setState(() => _level = value),
            semanticLabel: '背景透明度',
          )
        : null;
    final style = SfListItemStyle(pressScaleEnabled: _scale);
    final longPress = _longPress ? _hold : null;
    final item = switch (_kind) {
      _ItemKind.normal => SfListItem(
        title: '显示偏好',
        description: description,
        leading: leading,
        value: value,
        trailing: trailing,
        bottom: bottom,
        size: _size,
        style: style,
        enabled: _enabled,
        selected: _selected,
        onTap: _tap,
        onLongPress: longPress,
      ),
      _ItemKind.navigation => SfListItem.navigation(
        title: '显示偏好',
        description: description,
        leading: leading,
        value: value,
        trailing: trailing,
        bottom: bottom,
        size: _size,
        style: style,
        enabled: _enabled,
        selected: _selected,
        onTap: _tap,
        onLongPress: longPress,
      ),
      _ItemKind.toggle => SfListItem.toggle(
        title: '显示金额',
        description: description,
        leading: leading,
        value: _toggle,
        bottom: bottom,
        size: _size,
        style: style,
        enabled: _enabled,
        onChanged: (value) => setState(() => _toggle = value),
      ),
      _ItemKind.select => SfListItem.select(
        title: '下拉灵敏度',
        description: description,
        leading: leading,
        value: _choice,
        bottom: bottom,
        size: _size,
        style: style,
        enabled: _enabled,
        options: _options,
        onChanged: (value) => setState(() => _choice = value),
      ),
      _ItemKind.custom => SfListItem.custom(
        leading: leading,
        trailing: trailing,
        bottom: bottom,
        size: _size,
        style: style,
        enabled: _enabled,
        selected: _selected,
        onTap: _tap,
        onLongPress: longPress,
        child: const Wrap(
          spacing: AppSpacing.space6,
          children: [
            Text('版本'),
            SfLabel(label: '预览'),
          ],
        ),
      ),
    };
    final plain = _kind == _ItemKind.normal || _kind == _ItemKind.navigation;
    return ShowcaseTabbedPlayground(
      preview: SfListSection(
        key: const ValueKey('playground-list-item'),
        children: [item],
      ),
      common: [
        ShowcaseChoice(
          label: '类型',
          controlKey: const ValueKey('list-item-kind'),
          value: _kind,
          options: const {
            _ItemKind.normal: '普通',
            _ItemKind.navigation: '导航',
            _ItemKind.toggle: '开关',
            _ItemKind.select: '选择',
            _ItemKind.custom: '自定义',
          },
          onChanged: (value) => setState(() => _kind = value),
        ),
        ShowcaseChoice(
          label: '尺寸',
          property: 'size',
          value: _size,
          options: const {
            SfListItemSize.small: '小',
            SfListItemSize.medium: '中',
            SfListItemSize.large: '大',
          },
          onChanged: (value) => setState(() => _size = value),
        ),
        ShowcaseToggle(
          label: '前置图标',
          property: 'leading',
          value: _hasIcon,
          onChanged: (value) => setState(() => _hasIcon = value),
        ),
        if (_kind != _ItemKind.custom)
          ShowcaseToggle(
            label: '辅助说明',
            property: 'description',
            value: _hasDescription,
            onChanged: (value) => setState(() => _hasDescription = value),
          ),
      ],
      appearance: [
        if (plain)
          ShowcaseToggle(
            label: '当前值',
            property: 'value',
            value: _hasValue,
            onChanged: (value) => setState(() => _hasValue = value),
          ),
        if (plain || _kind == _ItemKind.custom)
          ShowcaseToggle(
            label: '后置标签',
            property: 'trailing',
            value: _hasTrailing,
            onChanged: (value) => setState(() => _hasTrailing = value),
          ),
        ShowcaseToggle(
          label: '底部滑块',
          property: 'bottom',
          value: _hasBottom,
          onChanged: (value) => setState(() => _hasBottom = value),
        ),
      ],
      interaction: [
        ShowcaseToggle(
          label: '可操作',
          property: 'enabled',
          value: _enabled,
          onChanged: (value) => setState(() => _enabled = value),
        ),
        if (plain || _kind == _ItemKind.custom)
          ShowcaseToggle(
            label: '选中',
            property: 'selected',
            value: _selected,
            onChanged: (value) => setState(() => _selected = value),
          ),
        ShowcaseToggle(
          label: '按压缩放',
          property: 'style.pressScaleEnabled',
          value: _scale,
          onChanged: (value) => setState(() => _scale = value),
        ),
        if (plain || _kind == _ItemKind.custom)
          ShowcaseToggle(
            label: '长按操作',
            property: 'onLongPress',
            value: _longPress,
            onChanged: (value) => setState(() => _longPress = value),
          ),
      ],
    );
  }
}

class ListItemPreview extends StatefulWidget {
  const ListItemPreview({super.key});
  @override
  State<ListItemPreview> createState() => _ListItemPreviewState();
}

class _ListItemPreviewState extends State<ListItemPreview> {
  var _reminder = true;
  var _sensitivity = 1;
  var _opacity = .6;

  var _selected = 0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    void notify() => showcaseMessage(context, '已点击列表项');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space20,
      children: [
        showcaseGroup('设置项与当前值', [
          SfListSection(
            children: [
              const SfListItem(
                title: '默认币种',
                leading: Icon(Icons.currency_yen_rounded),
                value: '人民币',
              ),
              SfListItem.navigation(
                title: '默认账本',
                leading: Icon(Icons.book_outlined, color: colors.primary),
                value: '日常账本',
                onTap: () => showcaseMessage(context, '已打开账本'),
              ),
              SfListItem.toggle(
                title: '还款提醒',
                description: '同日待还合并为一条通知',
                leading: Icon(
                  Icons.notifications_outlined,
                  color: colors.primary,
                ),
                value: _reminder,
                onChanged: (value) => setState(() => _reminder = value),
              ),
              SfListItem.select(
                title: '下拉灵敏度',
                leading: Icon(
                  Icons.vertical_align_center_rounded,
                  color: colors.primary,
                ),
                value: _sensitivity,
                options: _options,
                onChanged: (value) => setState(() => _sensitivity = value),
              ),
            ],
          ),
        ], padding: const EdgeInsets.all(AppSpacing.space8)),
        showcaseGroup('三档密度', [
          SfListSection(
            children: [
              for (final size in SfListItemSize.values)
                SfListItem.navigation(
                  leading: Icon(
                    Icons.account_balance_wallet_outlined,
                    color: colors.primary,
                  ),
                  title: const ['小号', '中号', '大号'][size.index],
                  value: '${size.minHeight.toInt()} dp',
                  size: size,
                  onTap: notify,
                ),
            ],
          ),
        ], padding: const EdgeInsets.all(AppSpacing.space8)),
        showcaseGroup('选中与禁用', [
          SfListSection(
            children: [
              for (var i = 0; i < 3; i++)
                SfListItem(
                  title: const ['个人账本', '家庭账本', '已归档账本'][i],
                  leading: const Icon(Icons.book_outlined),
                  selected: _selected == i,
                  enabled: i != 2,
                  trailing: i == _selected
                      ? Icon(Icons.check_rounded, color: colors.primary)
                      : null,
                  onTap: () => setState(() => _selected = i),
                ),
            ],
          ),
        ], padding: const EdgeInsets.all(AppSpacing.space8)),
        showcaseGroup('自定义与扩展内容', [
          SfListSection(
            children: [
              SfListItem(
                title: '备份记录',
                leading: Icon(Icons.history_rounded, color: colors.primary),
                onTap: () => showcaseMessage(context, '已打开备份记录'),
                trailing: SfButton(
                  label: '备份',
                  style: SfButtonDefaults.compact,
                  onPressed: () => showcaseMessage(context, '已触发备份'),
                ),
              ),
              SfListItem.custom(
                leading: Icon(Icons.cloud_done_outlined, color: colors.primary),
                child: Wrap(
                  spacing: AppSpacing.space8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: const [
                    Text('云端备份'),
                    SfLabel(label: '已同步', tone: SfStatusTone.success),
                  ],
                ),
              ),
              SfListItem(
                title: '背景透明度',
                leading: Icon(Icons.opacity, color: colors.primary),
                value: '${(_opacity * 100).round()}%',
                bottom: SfSlider(
                  value: _opacity,
                  min: 0,
                  max: 1,
                  semanticLabel: '背景透明度',
                  onChanged: (value) => setState(() => _opacity = value),
                ),
              ),
            ],
          ),
        ], padding: const EdgeInsets.all(AppSpacing.space8)),
        showcaseGroup('按压反馈', [
          SfListSection(
            variant: SfListSectionVariant.plain,
            children: [
              SfListItem(
                title: '仅变色',
                leading: const Icon(Icons.touch_app_outlined),
                style: const SfListItemStyle(pressScaleEnabled: false),
                onTap: notify,
              ),
              SfListItem(
                title: '按压缩放',
                leading: const Icon(Icons.touch_app_outlined),
                onTap: notify,
              ),
            ],
          ),
        ], padding: const EdgeInsets.all(AppSpacing.space8)),
      ],
    );
  }
}
