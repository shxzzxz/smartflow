import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';
import 'package:smartflow/feature/shared/presentation/transaction_list_presentation.dart';
import 'package:smartflow/feature/shared/widget/transaction/transaction_row.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';

import 'transaction_fixtures.dart';

class TransactionRowPlayground extends StatefulWidget {
  const TransactionRowPlayground({super.key});

  @override
  State<TransactionRowPlayground> createState() =>
      _TransactionRowPlaygroundState();
}

class _TransactionRowPlaygroundState extends State<TransactionRowPlayground> {
  var _row = sampleTransactionRows.first;
  var _selectable = false;
  var _selected = false;
  var _quickEdit = true;
  String? _result;

  void _select(bool value) => setState(() => _selected = value);

  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    previewOnPage: true,
    onReset: () => setState(() {
      _row = sampleTransactionRows.first;
      _selectable = false;
      _selected = false;
      _quickEdit = true;
      _result = null;
    }),
    preview: Column(
      spacing: AppSpacing.space8,
      children: [
        AppSurface(
          child: TransactionRow(
            key: const ValueKey('playground-transaction-row'),
            presentation: _row.copyWith(
              selectable: _selectable,
              selected: _selected,
            ),
            enableQuickEdit: !_selectable && _quickEdit,
            onQuickEdit: () => setState(() => _result = '快捷编辑 · ${_row.title}'),
            onTap: _selectable
                ? () => _select(!_selected)
                : () => setState(() => _result = '查看详情 · ${_row.title}'),
            onSelectionChanged: _selectable ? _select : null,
          ),
        ),
        if (_result case final result?) Text(result),
      ],
    ),
    controls: [
      ShowcaseChoice<TransactionRowPresentation>(
        label: '交易样本',
        property: 'presentation',
        controlKey: const ValueKey('transaction-sample'),
        value: _row,
        options: {
          for (final row in sampleTransactionRows) row: row.title,
          sampleLargeExpenseRow: '大额支出',
        },
        onChanged: (value) => setState(() {
          _row = value;
          _selected = false;
          _result = null;
        }),
      ),
      ShowcaseToggle(
        label: '批量选择',
        property: 'presentation.selectable',
        value: _selectable,
        onChanged: (value) => setState(() {
          _selectable = value;
          _selected = false;
          _result = null;
        }),
      ),
      if (_selectable)
        ShowcaseToggle(
          label: '选中',
          property: 'presentation.selected',
          value: _selected,
          onChanged: _select,
        )
      else if (_row.canQuickEdit)
        ShowcaseToggle(
          label: '快捷编辑',
          property: 'enableQuickEdit',
          value: _quickEdit,
          onChanged: (value) => setState(() => _quickEdit = value),
        ),
    ],
  );
}
