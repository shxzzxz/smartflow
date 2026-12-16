import 'package:flutter/material.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';

class MotionPreview extends StatefulWidget {
  const MotionPreview({super.key});

  @override
  State<MotionPreview> createState() => _MotionPreviewState();
}

class _MotionPreviewState extends State<MotionPreview> {
  var _expanded = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space16,
    children: [
      Text('轻量反馈：${AppMotion.durationFast.inMilliseconds} ms'),
      Text('标准过渡：${AppMotion.durationStandard.inMilliseconds} ms'),
      AnimatedSize(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : AppMotion.durationStandard,
        curve: AppMotion.curveDecelerate,
        child: AppSurface(
          child: SizedBox(
            height: _expanded ? AppSpacing.space48 * 2 : AppSpacing.space48,
            child: const Center(child: Text('标准过渡预览')),
          ),
        ),
      ),
      OutlinedButton(
        onPressed: () => setState(() => _expanded = !_expanded),
        child: Text(_expanded ? '收起' : '展开'),
      ),
    ],
  );
}
