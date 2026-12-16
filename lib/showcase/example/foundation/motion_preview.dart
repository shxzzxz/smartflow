import 'package:flutter/material.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';
import 'package:smartflow/design_system/widget/selection/app_sliding_segmented_control.dart';

class MotionPreview extends StatefulWidget {
  const MotionPreview({super.key});

  @override
  State<MotionPreview> createState() => _MotionPreviewState();
}

class _MotionPreviewState extends State<MotionPreview> {
  var _expanded = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final content = Container(
      constraints: BoxConstraints(
        minHeight: _expanded ? AppSpacing.space48 * 2 : AppSpacing.space48,
      ),
      alignment: Alignment.center,
      child: Text(_expanded ? '点击收起' : '点击展开'),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space16,
      children: [
        Text(
          reduceMotion
              ? '减少动画 · 即时反馈'
              : '按压 ${AppMotion.durationFast.inMilliseconds} ms · 释放与切换 ${AppMotion.durationStandard.inMilliseconds} ms',
        ),
        AppSlidingSegmentedControl<bool>(
          layout: AppSegmentedControlLayout.expanded,
          segments: const [
            AppSegment(value: false, label: '收起'),
            AppSegment(value: true, label: '展开'),
          ],
          selected: _expanded,
          onChanged: (value) => setState(() => _expanded = value),
        ),
        AppSurface(
          variant: AppSurfaceVariant.outlined,
          pressFeedback: AppSurfacePressFeedback.scale,
          onTap: () => setState(() => _expanded = !_expanded),
          child: reduceMotion
              ? content
              : AnimatedSize(
                  duration: AppMotion.durationStandard,
                  curve: AppMotion.curveDecelerate,
                  child: content,
                ),
        ),
      ],
    );
  }
}
