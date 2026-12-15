import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/picker/app_region_picker.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';

class RegionPickerPreview extends StatelessWidget {
  const RegionPickerPreview({super.key});

  @override
  Widget build(BuildContext context) {
    const regions = [
      AppRegionNode(
        code: '330000',
        name: '浙江省',
        children: [
          AppRegionNode(
            code: '330100',
            name: '杭州市',
            children: [AppRegionNode(code: '330102', name: '上城区')],
          ),
        ],
      ),
      AppRegionNode(
        code: '320000',
        name: '江苏省',
        children: [
          AppRegionNode(
            code: '320100',
            name: '南京市',
            children: [AppRegionNode(code: '320102', name: '玄武区')],
          ),
        ],
      ),
    ];
    return Wrap(
      spacing: AppSpacing.space8,
      runSpacing: AppSpacing.space8,
      children: [
        for (final level in [AppRegionLevel.city, AppRegionLevel.district])
          OutlinedButton(
            onPressed: () async {
              final result = await showAppRegionPickerSheet(
                context: context,
                regions: regions,
                level: level,
              );
              if (context.mounted && result != null) {
                showcaseMessage(context, '已选择：${result.label}');
              }
            },
            child: Text(level == AppRegionLevel.city ? '选择省市' : '选择省市区'),
          ),
      ],
    );
  }
}
