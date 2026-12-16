import 'package:flutter/material.dart';
import 'package:smartflow/application/shared/app_settings_store.dart';
import 'package:smartflow/design_system/widget/navigation/app_bottom_navigation_bar.dart';

class BottomNavigationPreview extends StatefulWidget {
  const BottomNavigationPreview({super.key});

  @override
  State<BottomNavigationPreview> createState() =>
      _BottomNavigationPreviewState();
}

class _BottomNavigationPreviewState extends State<BottomNavigationPreview> {
  var _selected = 0;

  @override
  Widget build(BuildContext context) => AppBottomNavigationBar(
    style: BottomNavigationStyle.classic,
    selectedIndex: _selected,
    showLabels: true,
    onDestinationSelected: (value) => setState(() => _selected = value),
  );
}
