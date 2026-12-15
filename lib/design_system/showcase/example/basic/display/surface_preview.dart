import 'package:flutter/material.dart';

import 'package:smartflow/design_system/widget/display/app_surface.dart';

class SurfacePreview extends StatelessWidget {
  const SurfacePreview({super.key});

  @override
  Widget build(BuildContext context) {
    return AppSurface(
      variant: AppSurfaceVariant.outlined,
      child: const ListTile(
        leading: Icon(Icons.widgets_outlined),
        title: Text('卡片标题'),
        subtitle: Text('这是卡片的描述文案'),
        trailing: Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}
