import 'package:flutter/material.dart';

import '../../../theme/app_text_styles.dart';
import '../../../token/component.dart';
import '../../../token/spacing.dart';
import '../../action/icon_button/sf_icon_button.dart';
import '../../overlay/bottom_sheet/sf_bottom_sheet.dart';
import '../sf_cascader.dart';
import '../sf_picker.dart';

enum AppRegionLevel { province, city, district }

@immutable
class AppRegionNode {
  const AppRegionNode({
    required this.code,
    required this.name,
    this.children = const [],
  });

  final String code;
  final String name;
  final List<AppRegionNode> children;
}

@immutable
class AppRegionSelection {
  AppRegionSelection(List<AppRegionNode> path) : path = List.unmodifiable(path);

  final List<AppRegionNode> path;
  List<String> get codes => [for (final node in path) node.code];
  String get label => path.map((node) => node.name).join(' / ');
}

Future<AppRegionSelection?> showAppRegionPickerSheet({
  required BuildContext context,
  required List<AppRegionNode> regions,
  AppRegionLevel level = AppRegionLevel.district,
  List<String> selectedCodes = const [],
  String title = '选择地区',
  bool useRootNavigator = false,
}) => showSfBottomSheet<AppRegionSelection>(
  context: context,
  useRootNavigator: useRootNavigator,
  builder: (context) => SfBottomSheet(
    child: AppRegionPickerSheet(
      regions: regions,
      level: level,
      selectedCodes: selectedCodes,
      title: title,
      onSelected: (selection) => Navigator.of(context).pop(selection),
    ),
  ),
);

class AppRegionPickerSheet extends StatelessWidget {
  const AppRegionPickerSheet({
    required this.regions,
    required this.onSelected,
    this.level = AppRegionLevel.district,
    this.selectedCodes = const [],
    this.title = '选择地区',
    super.key,
  });

  final List<AppRegionNode> regions;
  final AppRegionLevel level;
  final List<String> selectedCodes;
  final String title;
  final ValueChanged<AppRegionSelection> onSelected;

  @override
  Widget build(BuildContext context) => SizedBox(
    height:
        MediaQuery.sizeOf(context).height *
        AppComponentTokens.selectionSheetMaxHeightFactor,
    child: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: context.appTextStyles.subsectionTitleStrong,
                  ),
                ),
                SfIconButton(
                  tooltip: '关闭地区选择',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Expanded(
            child: SfCascader<String>.single(
              options: [for (final node in regions) _option(node, 0)],
              value: selectedCodes.length > level.index
                  ? selectedCodes[level.index]
                  : null,
              layout: SfCascaderLayout.tabs,
              onSelected: (codes) {
                final selected = <AppRegionNode>[];
                var siblings = regions;
                for (final code in codes) {
                  final node = siblings
                      .where((item) => item.code == code)
                      .firstOrNull;
                  if (node == null) return;
                  selected.add(node);
                  siblings = node.children;
                }
                if (selected.length == level.index + 1) {
                  onSelected(AppRegionSelection(selected));
                }
              },
            ),
          ),
        ],
      ),
    ),
  );

  SfPickerOption<String> _option(AppRegionNode node, int depth) =>
      SfPickerOption(
        value: node.code,
        label: node.name,
        enabled: depth == level.index,
        children: depth == level.index
            ? const []
            : [for (final child in node.children) _option(child, depth + 1)],
      );
}
