import 'package:flutter/material.dart';
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/feature/shared/view_model/ui_action_outcome.dart';

import '../shared/selection_create_tile.dart';
import '../tag/tag_search_field.dart';

/// 单值对手方选择结果；[counterparty] 为 null 表示明确清除。
class CounterpartySelection {
  const CounterpartySelection(this.counterparty);

  final CounterpartyView? counterparty;

  String? get counterpartyId => counterparty?.id;
}

Future<CounterpartySelection?> showCounterpartySingleSelectSheet({
  required BuildContext context,
  required List<CounterpartyView> counterparties,
  required String? selectedId,
  Future<UiActionOutcome<CounterpartyView>> Function(String name)? onCreate,
}) {
  return showModalBottomSheet<CounterpartySelection>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => _CounterpartySingleSelectSheet(
      counterparties: counterparties,
      initialSelectedId: selectedId,
      onCreate: onCreate,
    ),
  );
}

class _CounterpartySingleSelectSheet extends StatefulWidget {
  const _CounterpartySingleSelectSheet({
    required this.counterparties,
    required this.initialSelectedId,
    required this.onCreate,
  });

  final List<CounterpartyView> counterparties;
  final String? initialSelectedId;
  final Future<UiActionOutcome<CounterpartyView>> Function(String name)?
  onCreate;

  @override
  State<_CounterpartySingleSelectSheet> createState() =>
      _CounterpartySingleSelectSheetState();
}

class _CounterpartySingleSelectSheetState
    extends State<_CounterpartySingleSelectSheet> {
  late final TextEditingController _searchController = TextEditingController();
  bool _creating = false;
  String? _creationError;

  List<CounterpartyView> get _filteredCounterparties {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return widget.counterparties;
    return [
      for (final counterparty in widget.counterparties)
        if (counterparty.name.toLowerCase().contains(query)) counterparty,
    ];
  }

  String? get _creatableName {
    if (widget.onCreate == null) return null;
    final name = _searchController.text.trim();
    if (name.isEmpty) return null;
    if (widget.counterparties.any(
      (counterparty) => counterparty.name == name,
    )) {
      return null;
    }
    return name;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final creatableName = _creatableName;
    final filtered = _filteredCounterparties;
    final mediaQuery = MediaQuery.of(context);
    final keyboardInset = mediaQuery.viewInsets.bottom;
    final availableHeight = (mediaQuery.size.height - keyboardInset)
        .clamp(0.0, mediaQuery.size.height)
        .toDouble();
    final maxHeight =
        availableHeight * AppComponentTokens.selectionSheetMaxHeightFactor;
    return AnimatedPadding(
      padding: EdgeInsets.only(bottom: keyboardInset),
      duration: AppMotion.durationFast,
      curve: Curves.easeOut,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space16,
                  0,
                  AppSpacing.space8,
                  AppSpacing.space8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '选择对手方',
                        style: context.appTextStyles.subsectionTitle,
                      ),
                    ),
                    SfButton(
                      onPressed: _creating
                          ? null
                          : () => Navigator.of(
                              context,
                            ).pop(const CounterpartySelection(null)),
                      label: '不设置',
                      style: const SfButtonStyle.borderless(),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space16,
                  0,
                  AppSpacing.space16,
                  AppSpacing.space8,
                ),
                child: TagSearchField(
                  key: const ValueKey('counterparty-search-field'),
                  controller: _searchController,
                  hintText: '搜索对手方',
                  enabled: !_creating,
                  onChanged: (_) => setState(() => _creationError = null),
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    if (creatableName case final name?)
                      SelectionCreateTile(
                        label: '创建对手方“$name”',
                        creating: _creating,
                        error: _creationError,
                        onTap: () => _createCounterparty(name),
                      ),
                    if (filtered.isEmpty && creatableName == null)
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.space20),
                        child: Text(
                          _searchController.text.trim().isEmpty
                              ? (widget.onCreate == null
                                    ? '暂无可选对手方'
                                    : '还没有对手方，输入名称创建一个吧')
                              : '没有匹配的对手方',
                          style: context.appTextStyles.inputText,
                        ),
                      ),
                    for (final counterparty in filtered)
                      ListTile(
                        leading: const Icon(Icons.account_circle_outlined),
                        title: Text(
                          counterparty.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.appTextStyles.formValue,
                        ),
                        trailing: counterparty.id == widget.initialSelectedId
                            ? Icon(
                                Icons.check_rounded,
                                color: Theme.of(context).colorScheme.primary,
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.space16,
                        ),
                        onTap: _creating
                            ? null
                            : () => Navigator.of(
                                context,
                              ).pop(CounterpartySelection(counterparty)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _createCounterparty(String name) async {
    final create = widget.onCreate;
    if (create == null || _creating) return;
    setState(() {
      _creating = true;
      _creationError = null;
    });
    final result = await create(name);
    if (!mounted || ModalRoute.isCurrentOf(context) != true) return;
    switch (result) {
      case UiActionSuccess(:final value):
        Navigator.of(context).pop(CounterpartySelection(value));
      case UiActionFailure(:final error):
        setState(() {
          _creating = false;
          _creationError = error.message;
        });
    }
  }
}
