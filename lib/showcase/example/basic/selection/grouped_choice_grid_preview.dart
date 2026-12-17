import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/widget/selection/app_grouped_choice_grid.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

class GroupedChoiceGridPlayground extends StatefulWidget {
  const GroupedChoiceGridPlayground({super.key});

  @override
  State<GroupedChoiceGridPlayground> createState() =>
      _GroupedChoiceGridPlaygroundState();
}

class _GroupedChoiceGridPlaygroundState
    extends State<GroupedChoiceGridPlayground> {
  var _selectedId = 'expense-ordinary';
  var _minItemWidth = AppComponentTokens.choiceGridMinItemWidth;
  var _disabled = false;

  @override
  Widget build(BuildContext context) {
    AppChoiceGridItem<String> item(String id, String label, IconData icon) {
      return AppChoiceGridItem(
        id: id,
        value: id,
        label: label,
        iconBuilder: (context, size) => Icon(icon, size: size),
      );
    }

    return ShowcasePlayground(
      onReset: () => setState(() {
        _selectedId = 'expense-ordinary';
        _minItemWidth = AppComponentTokens.choiceGridMinItemWidth;
        _disabled = false;
      }),
      preview: AppGroupedChoiceGrid<String>(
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
        selectedId: _selectedId,
        minItemWidth: _minItemWidth,
        onSelected: _disabled
            ? null
            : (item) => setState(() => _selectedId = item.id),
      ),
      controls: [
        ShowcaseChoice<double>(
          label: '最小项宽',
          property: 'minItemWidth',
          value: _minItemWidth,
          options: {
            for (final width in [
              AppComponentTokens.choiceGridMinItemWidth,
              96.0,
              144.0,
            ])
              width: '${width.round()} dp',
          },
          onChanged: (value) => setState(() => _minItemWidth = value),
        ),
        ShowcaseToggle(
          label: '禁用',
          property: 'onSelected',
          value: _disabled,
          onChanged: (value) => setState(() => _disabled = value),
        ),
      ],
    );
  }
}

class GroupedChoiceGridPreview extends StatelessWidget {
  const GroupedChoiceGridPreview({super.key});

  @override
  Widget build(BuildContext context) => ShowcaseState(
    label: '禁用时保留当前选择',
    child: AppGroupedChoiceGrid<int>(
      selectedId: 'credit',
      onSelected: null,
      groups: [
        AppChoiceGridGroup(
          id: 'account',
          label: '账户类型',
          items: [
            AppChoiceGridItem(
              id: 'fund',
              value: 0,
              label: '资金账户',
              iconBuilder: (_, size) =>
                  Icon(RemixIcons.wallet_line, size: size),
            ),
            AppChoiceGridItem(
              id: 'credit',
              value: 1,
              label: '消费分期账户',
              iconBuilder: (_, size) =>
                  Icon(RemixIcons.bank_card_line, size: size),
            ),
          ],
        ),
      ],
    ),
  );
}
