import 'package:flutter/material.dart';
import 'package:smartflow/application/ledger/ledger_command_api.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/feature/shared/view_model/ui_action_outcome.dart';
import 'package:smartflow/feature/shared/widget/counterparty/counterparty_single_select_sheet.dart';
import 'package:smartflow/feature/shared/widget/tag/tag_multi_select_sheet.dart';

class TransactionPickersPreview extends StatefulWidget {
  const TransactionPickersPreview({super.key});

  @override
  State<TransactionPickersPreview> createState() =>
      _TransactionPickersPreviewState();
}

class _TransactionPickersPreviewState extends State<TransactionPickersPreview> {
  final _tags = [
    const TagView(id: 'travel', name: '旅行', sortOrder: 0, usageCount: 0),
    const TagView(id: 'work', name: '工作', sortOrder: 1, usageCount: 0),
  ];
  final _counterparties = [
    const CounterpartyView(id: 'market', name: '社区超市'),
    const CounterpartyView(id: 'cafe', name: '街角咖啡馆'),
  ];
  Set<String> _selectedIds = {};
  CounterpartyView? _counterparty;

  @override
  Widget build(BuildContext context) {
    final selectedNames = [
      for (final tag in _tags)
        if (_selectedIds.contains(tag.id)) tag.name,
    ];
    return SfFormSection(
      variant: SfFormSectionVariant.plain,
      children: [
        SfFormItem.value(
          label: '标签',
          value: selectedNames.isEmpty ? '未选择' : selectedNames.join('、'),
          onTap: _selectTags,
        ),
        SfFormItem.value(
          label: '对手方',
          value: _counterparty?.name ?? '未设置',
          onTap: _selectCounterparty,
        ),
      ],
    );
  }

  Future<void> _selectTags() async {
    final result = await showTagMultiSelectSheet(
      context: context,
      tags: _tags,
      selectedIds: _selectedIds,
      onCreate: (name) async {
        final tag = TagView(
          id: 'tag-${_tags.length}',
          name: name,
          sortOrder: _tags.length,
          usageCount: 0,
        );
        _tags.add(tag);
        return UiActionOutcome.success(tag);
      },
    );
    if (!mounted || result == null) return;
    setState(() => _selectedIds = result.selectedTagIds);
  }

  Future<void> _selectCounterparty() async {
    final result = await showCounterpartySingleSelectSheet(
      context: context,
      counterparties: _counterparties,
      selectedId: _counterparty?.id,
      onCreate: (name) async {
        final item = CounterpartyView(
          id: 'party-${_counterparties.length}',
          name: name,
        );
        _counterparties.add(item);
        return UiActionOutcome.success(item);
      },
    );
    if (!mounted || result == null) return;
    setState(() => _counterparty = result.counterparty);
  }
}
