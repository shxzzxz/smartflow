import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/design_system/widget/selection/app_grouped_choice_grid.dart';

class GroupedChoiceGridPreview extends StatefulWidget {
  const GroupedChoiceGridPreview({super.key});
  @override
  State<GroupedChoiceGridPreview> createState() =>
      _GroupedChoiceGridPreviewState();
}

class _GroupedChoiceGridPreviewState extends State<GroupedChoiceGridPreview> {
  String? _selectedGroupedChoiceId = 'expense-ordinary';

  @override
  Widget build(BuildContext context) => _groupedChoiceGridPreview();

  Widget _groupedChoiceGridPreview() {
    AppChoiceGridItem<String> item(String id, String label, IconData icon) {
      return AppChoiceGridItem(
        id: id,
        value: id,
        label: label,
        iconBuilder: (context, size) => Icon(icon, size: size),
      );
    }

    return AppGroupedChoiceGrid<String>(
      groups: [
        AppChoiceGridGroup(
          id: 'expense',
          label: '支出',
          items: [
            item('expense-ordinary', '普通支出', RemixIcons.wallet_line),
            item('expense-aa', 'AA', RemixIcons.user_shared_line),
            item('expense-reimbursement', '报销', RemixIcons.file_list_3_line),
          ],
        ),
        AppChoiceGridGroup(
          id: 'income',
          label: '收入',
          items: [
            item(
              'income-ordinary',
              '普通收入',
              RemixIcons.money_dollar_circle_line,
            ),
            item('income-transfer', '转账收入', RemixIcons.arrow_left_right_line),
          ],
        ),
      ],
      selectedId: _selectedGroupedChoiceId,
      onSelected: (item) => setState(() => _selectedGroupedChoiceId = item.id),
    );
  }
}
