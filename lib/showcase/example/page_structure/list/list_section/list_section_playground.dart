import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';
import 'package:smartflow/showcase/framework/showcase_stage.dart';

const dividerNames = {
  SfListDividerMode.none: '隐藏',
  SfListDividerMode.full: '通栏',
  SfListDividerMode.inset: '内缩',
  SfListDividerMode.aligned: '标题对齐',
};
const finishNames = {
  SfSurfaceFinish.auto: '自动',
  SfSurfaceFinish.flat: '平面',
  SfSurfaceFinish.soft: '轻质感',
  SfSurfaceFinish.translucent: '半透明',
  SfSurfaceFinish.frosted: '磨砂',
  SfSurfaceFinish.glass: '玻璃',
};

class ListSectionPlayground extends StatefulWidget {
  const ListSectionPlayground({super.key});
  @override
  State<ListSectionPlayground> createState() => _ListSectionPlaygroundState();
}

class _ListSectionPlaygroundState extends State<ListSectionPlayground> {
  var _expandable = true, _expanded = true, _icon = true, _blur = true;
  var _count = 3;
  var _variant = SfListSectionVariant.filled;
  var _finish = SfSurfaceFinish.auto;
  var _divider = SfListDividerMode.aligned;
  var _radius = AppRadius.radius2xl;
  int? _selected;

  @override
  Widget build(BuildContext context) {
    const titles = ['日常账本', '旅行账本', '家庭账本'];
    const icons = [
      Icons.wallet_outlined,
      Icons.flight_rounded,
      Icons.home_outlined,
    ];
    final rows = [
      for (var i = 0; i < _count; i++)
        SfListItem(
          title: titles[i],
          leading: _icon ? Icon(icons[i]) : null,
          selected: _selected == i,
          trailing: _selected == i ? const Icon(Icons.check_rounded) : null,
          onTap: () => setState(() => _selected = _selected == i ? null : i),
        ),
    ];
    final style = SfListSectionStyle(
      radius: _radius,
      material: _finish,
      materialBackdrop: _blur,
    );
    final plain = _variant == SfListSectionVariant.plain;
    final surface = Theme.of(context).colorScheme.surfaceContainerLowest;
    final section = _expandable
        ? SfListSection.expandable(
            title: '我的账本',
            trailing: Text('$_count 项'),
            expanded: _expanded,
            onExpandedChanged: (value) => setState(() => _expanded = value),
            variant: _variant,
            divider: _divider,
            style: style,
            children: rows,
          )
        : SfListSection(
            header: Material(
              color: surface,
              borderRadius: BorderRadius.circular(AppRadius.radiusLg),
              child: SfSectionHeader(
                title: '我的账本',
                trailing: Text('$_count 项'),
                style: const SfSectionHeaderStyle(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.space12,
                    vertical: AppSpacing.space8,
                  ),
                ),
              ),
            ),
            variant: _variant,
            divider: _divider,
            style: style,
            children: rows,
          );
    return ShowcaseTabbedPlayground(
      defaultBackground: !plain && _finish.supportsBlur
          ? ShowcaseBackground.landscape
          : ShowcaseBackground.dots,
      preview: KeyedSubtree(
        key: const ValueKey('playground-list-section'),
        child: plain
            ? Material(
                color: surface,
                borderRadius: BorderRadius.circular(AppRadius.radiusXl),
                child: section,
              )
            : section,
      ),
      common: [
        ShowcaseChoice(
          label: '样式',
          property: 'variant',
          value: _variant,
          options: const {
            SfListSectionVariant.filled: '填充',
            SfListSectionVariant.outlined: '描边',
            SfListSectionVariant.plain: '平面',
          },
          onChanged: (value) => setState(() => _variant = value),
        ),
        ShowcaseChoice(
          label: '行数',
          controlKey: const ValueKey('list-section-count'),
          property: 'children',
          value: _count,
          options: const {1: '一行', 2: '两行', 3: '三行'},
          onChanged: (value) => setState(() => _count = value),
        ),
        ShowcaseToggle(
          label: '前置图标',
          property: 'leading',
          value: _icon,
          onChanged: (value) => setState(() => _icon = value),
        ),
        ShowcaseChoice(
          label: '分隔线',
          property: 'divider',
          value: _divider,
          options: dividerNames,
          onChanged: (value) => setState(() => _divider = value),
        ),
      ],
      appearance: [
        if (!plain) ...[
          ShowcaseChoice(
            label: '材质效果',
            controlKey: const ValueKey('list-section-material'),
            property: 'style.material',
            value: _finish,
            options: finishNames,
            onChanged: (value) => setState(() => _finish = value),
          ),
          if ((_finish == SfSurfaceFinish.frosted ||
                  _finish == SfSurfaceFinish.glass) &&
              !MediaQuery.highContrastOf(context))
            ShowcaseToggle(
              label: '背景模糊',
              property: 'style.materialBackdrop',
              value: _blur,
              onChanged: (value) => setState(() => _blur = value),
            ),
          ShowcaseSlider(
            label: '圆角',
            property: 'style.radius',
            value: _radius,
            max: AppSpacing.space32,
            onChanged: (value) => setState(() => _radius = value),
          ),
        ],
      ],
      interaction: [
        ShowcaseToggle(
          label: '允许折叠',
          value: _expandable,
          onChanged: (value) => setState(() => _expandable = value),
        ),
        if (_expandable)
          ShowcaseToggle(
            label: '展开',
            property: 'expanded',
            value: _expanded,
            onChanged: (value) => setState(() => _expanded = value),
          ),
      ],
    );
  }
}
