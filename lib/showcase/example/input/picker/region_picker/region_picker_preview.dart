import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';
import 'package:smartflow/feature/shared/widget/region/sf_region_picker.dart';

class RegionPickerPreview extends StatelessWidget {
  const RegionPickerPreview({super.key});

  @override
  Widget build(BuildContext context) {
    const regions = [
      SfRegionNode(
        code: '330000',
        name: '浙江省',
        children: [
          SfRegionNode(
            code: '330100',
            name: '杭州市',
            children: [SfRegionNode(code: '330102', name: '上城区')],
          ),
        ],
      ),
      SfRegionNode(
        code: '320000',
        name: '江苏省',
        children: [
          SfRegionNode(
            code: '320100',
            name: '南京市',
            children: [SfRegionNode(code: '320102', name: '玄武区')],
          ),
        ],
      ),
    ];
    return Wrap(
      spacing: AppSpacing.space8,
      runSpacing: AppSpacing.space8,
      children: [
        for (final level in [SfRegionLevel.city, SfRegionLevel.district])
          OutlinedButton(
            onPressed: () async {
              final result = await showSfRegionPicker(
                context: context,
                regions: regions,
                level: level,
              );
              if (context.mounted && result != null) {
                showcaseMessage(context, '已选择：${result.label}');
              }
            },
            child: Text(level == SfRegionLevel.city ? '选择省市' : '选择省市区'),
          ),
      ],
    );
  }
}
