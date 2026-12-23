import 'package:flutter/material.dart';
import 'package:smartflow/design_system/widget/overlay/bottom_sheet/sf_bottom_sheet.dart';

import 'package:smartflow/design_system/widget/action/icon_button/sf_icon_button.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/picker/sf_cascader.dart';
import 'package:smartflow/design_system/widget/picker/sf_picker.dart';

enum SfRegionLevel { province, city, district }

@immutable
class SfRegionNode {
  const SfRegionNode({
    required this.code,
    required this.name,
    this.children = const [],
  });

  final String code;
  final String name;
  final List<SfRegionNode> children;
}

@immutable
class SfRegionSelection {
  SfRegionSelection(List<SfRegionNode> path) : path = List.unmodifiable(path);

  final List<SfRegionNode> path;
  List<String> get codes => [for (final node in path) node.code];
  String get label => path.map((node) => node.name).join(' / ');
}

/// Parent rows navigate; only a row at [level] completes the selection.
class SfRegionPicker extends StatefulWidget {
  const SfRegionPicker({
    required this.regions,
    required this.onSelected,
    super.key,
    this.level = SfRegionLevel.district,
    this.selectedCodes = const [],
    this.title = '选择地区',
  });

  final List<SfRegionNode> regions;
  final SfRegionLevel level;
  final List<String> selectedCodes;
  final String title;
  final ValueChanged<SfRegionSelection> onSelected;

  @override
  State<SfRegionPicker> createState() => _SfRegionPickerState();
}

class _SfRegionPickerState extends State<SfRegionPicker> {
  @override
  Widget build(BuildContext context) {
    final maxHeight =
        MediaQuery.sizeOf(context).height *
        AppComponentTokens.selectionSheetMaxHeightFactor;
    return SizedBox(
      height: maxHeight,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space16,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: context.appTextStyles.subsectionTitleStrong,
                    ),
                  ),
                  SfIconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: '关闭地区选择',
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(
              child: widget.regions.isEmpty
                  ? Center(
                      child: Text(
                        '暂无可选地区',
                        style: context.appTextStyles.listSupporting,
                      ),
                    )
                  : SfCascader<String>.single(
                      options: [
                        for (final region in widget.regions) _option(region, 0),
                      ],
                      value: widget.selectedCodes.length > widget.level.index
                          ? widget.selectedCodes[widget.level.index]
                          : null,
                      layout: SfCascaderLayout.tabs,
                      onSelected: (codes) {
                        final selected = <SfRegionNode>[];
                        var nodes = widget.regions;
                        for (final code in codes) {
                          final node = nodes
                              .where((item) => item.code == code)
                              .firstOrNull;
                          if (node == null) return;
                          selected.add(node);
                          nodes = node.children;
                        }
                        if (selected.length == widget.level.index + 1) {
                          widget.onSelected(SfRegionSelection(selected));
                        }
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  SfPickerOption<String> _option(SfRegionNode node, int depth) =>
      SfPickerOption(
        value: node.code,
        label: node.name,
        enabled: depth == widget.level.index,
        children: depth == widget.level.index
            ? const []
            : [for (final child in node.children) _option(child, depth + 1)],
      );
}

Future<SfRegionSelection?> showSfRegionPicker({
  required BuildContext context,
  required List<SfRegionNode> regions,
  SfRegionLevel level = SfRegionLevel.district,
  List<String> selectedCodes = const [],
  String title = '选择地区',
  bool useRootNavigator = false,
}) => showSfBottomSheet<SfRegionSelection>(
  context: context,
  useRootNavigator: useRootNavigator,
  builder: (context) => SfBottomSheet(
    child: SfRegionPicker(
      regions: regions,
      level: level,
      selectedCodes: selectedCodes,
      title: title,
      onSelected: (value) => Navigator.of(context).pop(value),
    ),
  ),
);
