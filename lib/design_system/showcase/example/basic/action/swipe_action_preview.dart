import 'package:flutter/material.dart';

import 'package:smartflow/design_system/widget/display/app_surface.dart';
import 'package:smartflow/design_system/widget/action/app_swipe_action.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';

class SwipeActionPreview extends StatelessWidget {
  const SwipeActionPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return AppSwipeAction(
      dismissibleKey: const ValueKey('showcase-swipe-action'),
      label: '编辑',
      icon: Icons.edit_rounded,
      onTriggered: () => showcaseMessage(context, '已触发滑动操作'),
      child: AppSurface(
        variant: AppSurfaceVariant.outlined,
        child: const ListTile(
          leading: Icon(Icons.swipe_right_rounded),
          title: Text('向右滑动'),
          subtitle: Text('展示列表项的快捷操作'),
        ),
      ),
    );
  }
}
