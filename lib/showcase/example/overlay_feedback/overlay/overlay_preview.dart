import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

const overlayMaterials = {
  SfSurfaceFinish.auto: '自动',
  SfSurfaceFinish.flat: '平面',
  SfSurfaceFinish.soft: '轻质感',
  SfSurfaceFinish.translucent: '半透明',
  SfSurfaceFinish.frosted: '磨砂',
  SfSurfaceFinish.glass: '玻璃',
};

class OverlayPreview extends StatelessWidget {
  const OverlayPreview({required this.open, this.label, super.key});

  final Future<String?> Function(BuildContext context) open;
  final String? label;

  @override
  Widget build(BuildContext context) => SfButton(
    label: label ?? '打开示例',
    style: label == null
        ? const SfButtonStyle.primary()
        : const SfButtonStyle.secondary(),
    onPressed: () async {
      final result = await open(context);
      if (context.mounted && result != null) showcaseMessage(context, result);
    },
  );
}
