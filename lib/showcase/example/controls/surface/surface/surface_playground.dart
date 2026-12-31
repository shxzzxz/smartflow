import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';
import 'package:smartflow/showcase/framework/showcase_stage.dart';

const surfaceFinishes = {
  SfSurfaceFinish.auto: '自动',
  SfSurfaceFinish.flat: '平面',
  SfSurfaceFinish.soft: '轻质感',
  SfSurfaceFinish.translucent: '半透明',
  SfSurfaceFinish.frosted: '磨砂',
  SfSurfaceFinish.glass: '玻璃',
};

const surfaceFeedback = {
  SfPressFeedback.none: '无',
  SfPressFeedback.tint: '变色',
  SfPressFeedback.scale: '缩放',
  SfPressFeedback.sink: '下沉',
  SfPressFeedback.tilt: '倾斜',
};

class SurfacePlayground extends StatefulWidget {
  const SurfacePlayground({super.key}) : card = false;
  const SurfacePlayground.card({super.key}) : card = true;
  final bool card;

  @override
  State<SurfacePlayground> createState() => _SurfacePlaygroundState();
}

class _SurfacePlaygroundState extends State<SurfacePlayground> {
  var _variant = SfCardVariant.filled;
  late var _material = widget.card
      ? SfSurfaceFinish.auto
      : SfSurfaceFinish.glass;
  var _backdrop = true;
  var _radius = AppRadius.radiusXl;
  SfSurfaceShadow? _shadow;
  var _outline = false;
  var _title = true;
  var _description = true;
  var _action = false;
  var _interactive = true;
  var _enabled = true;
  var _feedback = SfPressFeedback.sink;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final enabled = !_interactive || _enabled;
    final tap = _interactive ? () => showcaseMessage(context, '已打开本月明细') : null;
    final hold = _interactive ? () => showcaseMessage(context, '已长按') : null;
    const metric = SfMetric(label: '本月结余', value: Text('8,260.00'), unit: '元');
    final preview = widget.card
        ? SfCard(
            key: const ValueKey('playground-card'),
            title: _title ? '家庭账本' : null,
            description: _title && _description ? '12 月 · 共 86 笔' : null,
            trailing: _title && _action
                ? SfIconButton(
                    tooltip: '更多操作',
                    icon: const Icon(Icons.more_horiz_rounded),
                    onPressed: enabled
                        ? () => showcaseMessage(context, '已打开更多操作')
                        : null,
                  )
                : null,
            variant: _variant,
            style: SfCardStyle(
              material: _material,
              materialBackdrop: _backdrop,
              radius: _radius,
              shadow: _shadow,
            ),
            enabled: enabled,
            onTap: tap,
            onLongPress: hold,
            pressFeedback: _feedback,
            child: metric,
          )
        : SfSurface(
            key: const ValueKey('playground-surface'),
            style: SfSurfaceStyle(
              material: _material,
              materialBackdrop: _backdrop,
              radius: _radius,
              borderColor: _outline ? colors.primary : null,
              shadow: _shadow ?? SfSurfaceShadow.none,
            ),
            enabled: enabled,
            onTap: tap,
            onLongPress: hold,
            pressFeedback: _feedback,
            child: const Padding(
              padding: EdgeInsets.all(AppSpacing.space16),
              child: metric,
            ),
          );
    final material = ShowcaseChoice(
      label: '材质',
      property: 'style.material',
      value: _material,
      options: surfaceFinishes,
      onChanged: (v) => setState(() => _material = v),
    );
    final radius = ShowcaseSlider(
      label: '圆角',
      property: 'style.radius',
      controlKey: const ValueKey('playground-radius'),
      value: _radius,
      max: AppSpacing.space48,
      onChanged: (v) => setState(() => _radius = v),
    );
    return ShowcaseTabbedPlayground(
      defaultBackground: widget.card
          ? ShowcaseBackground.dots
          : ShowcaseBackground.landscape,
      preview: SizedBox(width: double.infinity, child: preview),
      common: widget.card
          ? [
              ShowcaseChoice(
                label: '变体',
                property: 'variant',
                controlKey: const ValueKey('playground-variant'),
                value: _variant,
                options: const {
                  SfCardVariant.filled: '填充',
                  SfCardVariant.outlined: '描边',
                  SfCardVariant.elevated: '悬浮',
                },
                onChanged: (v) => setState(() {
                  _variant = v;
                  _shadow = null;
                }),
              ),
              ShowcaseToggle(
                label: '标题',
                property: 'title',
                value: _title,
                onChanged: (v) => setState(() => _title = v),
              ),
              if (_title) ...[
                ShowcaseToggle(
                  label: '副标题',
                  property: 'description',
                  value: _description,
                  onChanged: (v) => setState(() => _description = v),
                ),
                ShowcaseToggle(
                  label: '尾部操作',
                  property: 'trailing',
                  value: _action,
                  onChanged: (v) => setState(() => _action = v),
                ),
              ],
            ]
          : [
              material,
              radius,
              ShowcaseToggle(
                label: '描边',
                property: 'style.borderColor',
                value: _outline,
                onChanged: (v) => setState(() => _outline = v),
              ),
            ],
      appearance: [
        if (widget.card) ...[material, radius],
        if (_material.supportsBlur)
          ShowcaseToggle(
            label: '背景模糊',
            property: 'style.materialBackdrop',
            value: _backdrop,
            onChanged: (v) => setState(() => _backdrop = v),
          ),
        ShowcaseChoice(
          label: '阴影',
          property: 'style.shadow',
          value:
              _shadow ?? (widget.card ? _variant.shadow : SfSurfaceShadow.none),
          options: const {
            SfSurfaceShadow.none: '无',
            SfSurfaceShadow.low: '低',
            SfSurfaceShadow.medium: '中',
            SfSurfaceShadow.high: '高',
          },
          onChanged: (v) => setState(() => _shadow = v),
        ),
      ],
      interaction: [
        ShowcaseToggle(
          label: '点击与长按',
          property: 'onTap / onLongPress',
          value: _interactive,
          onChanged: (v) => setState(() => _interactive = v),
        ),
        if (_interactive) ...[
          ShowcaseToggle(
            label: '可用',
            property: 'enabled',
            value: _enabled,
            onChanged: (v) => setState(() => _enabled = v),
          ),
          ShowcaseChoice(
            label: '按压反馈',
            property: 'pressFeedback',
            value: _feedback,
            options: surfaceFeedback,
            onChanged: (v) => setState(() => _feedback = v),
          ),
        ],
      ],
    );
  }
}
