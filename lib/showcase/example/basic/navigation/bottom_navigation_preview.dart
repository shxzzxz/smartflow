import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';
import 'package:smartflow/design_system/theme/app_chrome_theme.dart';
import 'package:smartflow/design_system/widget/navigation/app_bottom_navigation_bar.dart';

class BottomNavigationPreview extends StatefulWidget {
  const BottomNavigationPreview({super.key});

  @override
  State<BottomNavigationPreview> createState() =>
      _BottomNavigationPreviewState();
}

class _BottomNavigationPreviewState extends State<BottomNavigationPreview> {
  var _selected = 'explore';

  @override
  Widget build(BuildContext context) => AppBottomNavigationBar<String>(
    destinations: const [
      AppBottomNavigationDestination(
        value: 'explore',
        label: '发现',
        icon: RemixIcons.compass_3_line,
        selectedIcon: RemixIcons.compass_3_fill,
      ),
      AppBottomNavigationDestination(
        value: 'favorites',
        label: '收藏',
        icon: RemixIcons.star_line,
        selectedIcon: RemixIcons.star_fill,
      ),
      AppBottomNavigationDestination(
        value: 'messages',
        label: '消息',
        icon: RemixIcons.message_2_line,
        selectedIcon: RemixIcons.message_2_fill,
      ),
    ],
    style: AppChromeStyle.classic,
    selected: _selected,
    showLabels: true,
    onDestinationSelected: (value) => setState(() => _selected = value),
  );
}
