import 'package:flutter/material.dart';
import 'package:smartflow/widget/business/analytics/category_progress_list_item.dart';

import 'package:smartflow/design_system/theme/app_theme_extension.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';

class CategoryProgressPreview extends StatelessWidget {
  const CategoryProgressPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CategoryProgressListItem(
          title: '餐饮',
          progress: .68,
          color: Theme.of(context).extension<AppThemeExtension>()!.expense,
          trailing: const Text('68%'),
          onTap: () => showcaseMessage(context, '打开餐饮分类'),
        ),
        CategoryProgressListItem(
          title: '交通',
          progress: .32,
          color: Theme.of(context).extension<AppThemeExtension>()!.income,
          trailing: const Text('32%'),
          onTap: () => showcaseMessage(context, '打开交通分类'),
        ),
      ],
    );
  }
}
