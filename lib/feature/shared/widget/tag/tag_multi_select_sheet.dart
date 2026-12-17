import 'package:flutter/material.dart';
import 'package:smartflow/application/ledger/tag/query/tag_read_models.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/feature/shared/view_model/ui_action_outcome.dart';

import '../shared/selection_create_tile.dart';
import 'tag_search_field.dart';

class TagMultiSelectResult {
  const TagMultiSelectResult({
    required this.selectedTagIds,
    required this.untaggedOnly,
  });

  final Set<String> selectedTagIds;
  final bool untaggedOnly;
}

/// 标签多选弹窗。提供 [onCreate] 时可以创建并选中标签。
/// [allowUntagged] 开启「未打标签」互斥项（筛选场景），
/// 此时 [untaggedOnly] 传入当前筛选的未打标签状态。
Future<TagMultiSelectResult?> showTagMultiSelectSheet({
  required BuildContext context,
  required List<TagView> tags,
  required Set<String> selectedIds,
  bool untaggedOnly = false,
  Future<UiActionOutcome<TagView>> Function(String name)? onCreate,
  bool allowUntagged = false,
}) {
  return showModalBottomSheet<TagMultiSelectResult>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => _TagMultiSelectSheet(
      tags: tags,
      initialSelectedIds: selectedIds,
      initialUntaggedOnly: untaggedOnly,
      onCreate: onCreate,
      allowUntagged: allowUntagged,
    ),
  );
}

class _TagMultiSelectSheet extends StatefulWidget {
  const _TagMultiSelectSheet({
    required this.tags,
    required this.initialSelectedIds,
    required this.initialUntaggedOnly,
    required this.onCreate,
    required this.allowUntagged,
  });

  final List<TagView> tags;
  final Set<String> initialSelectedIds;
  final bool initialUntaggedOnly;
  final Future<UiActionOutcome<TagView>> Function(String name)? onCreate;
  final bool allowUntagged;

  @override
  State<_TagMultiSelectSheet> createState() => _TagMultiSelectSheetState();
}

class _TagMultiSelectSheetState extends State<_TagMultiSelectSheet> {
  late final TextEditingController _searchController = TextEditingController();
  late final Set<String> _selectedIds = widget.initialSelectedIds.intersection({
    for (final tag in widget.tags) tag.id,
  });
  late bool _untaggedOnly = widget.initialUntaggedOnly && widget.allowUntagged;
  late final List<TagView> _visibleTags = [...widget.tags];
  bool _creating = false;
  String? _creationError;

  List<TagView> get _filteredTags {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _visibleTags;
    return [
      for (final tag in _visibleTags)
        if (tag.name.toLowerCase().contains(query)) tag,
    ];
  }

  String? get _creatableName {
    if (widget.onCreate == null) return null;
    final name = _searchController.text.trim();
    if (name.isEmpty) return null;
    if (_visibleTags.any((tag) => tag.name == name)) return null;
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
    final filteredTags = _filteredTags;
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
                        '选择标签',
                        style: context.appTextStyles.subsectionTitle,
                      ),
                    ),
                    SfButton(
                      onPressed:
                          _creating || (_selectedIds.isEmpty && !_untaggedOnly)
                          ? null
                          : () => setState(() {
                              _selectedIds.clear();
                              _untaggedOnly = false;
                            }),
                      label: '清除',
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
                  controller: _searchController,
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
                        label: '创建标签“$name”',
                        creating: _creating,
                        error: _creationError,
                        onTap: () => _createTag(name),
                      ),
                    if (filteredTags.isEmpty &&
                        creatableName == null &&
                        !widget.allowUntagged)
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.space20),
                        child: Text(
                          _searchController.text.trim().isEmpty
                              ? (widget.onCreate != null
                                    ? '还没有标签，输入名称创建一个吧'
                                    : '暂无可选标签')
                              : '没有匹配的标签',
                          style: context.appTextStyles.inputText,
                        ),
                      ),
                    if (widget.allowUntagged)
                      CheckboxListTile(
                        value: _untaggedOnly,
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.space16,
                        ),
                        title: Text(
                          '未打标签',
                          style: context.appTextStyles.formValue,
                        ),
                        onChanged: _creating
                            ? null
                            : (_) => setState(() {
                                _untaggedOnly = !_untaggedOnly;
                                if (_untaggedOnly) _selectedIds.clear();
                              }),
                      ),
                    for (final tag in filteredTags)
                      CheckboxListTile(
                        value: _selectedIds.contains(tag.id),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.space16,
                        ),
                        title: Text(
                          tag.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.appTextStyles.formValue,
                        ),
                        onChanged: _creating ? null : (_) => _toggle(tag.id),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space16,
                  AppSpacing.space8,
                  AppSpacing.space16,
                  AppSpacing.space8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SfButton(
                      label: '确定',
                      onPressed: _creating
                          ? null
                          : () => Navigator.of(context).pop(
                              TagMultiSelectResult(
                                selectedTagIds: Set.of(_selectedIds),
                                untaggedOnly: _untaggedOnly,
                              ),
                            ),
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

  void _toggle(String id) {
    setState(() {
      _untaggedOnly = false;
      if (!_selectedIds.remove(id)) _selectedIds.add(id);
    });
  }

  Future<void> _createTag(String name) async {
    final create = widget.onCreate;
    if (create == null || _creating) return;
    setState(() {
      _creating = true;
      _creationError = null;
    });
    final result = await create(name);
    if (!mounted) return;
    setState(() {
      _creating = false;
      switch (result) {
        case UiActionFailure(:final error):
          _creationError = error.message;
        case UiActionSuccess(value: final tag):
          if (!_visibleTags.any((item) => item.id == tag.id)) {
            _visibleTags.add(tag);
          }
          _untaggedOnly = false;
          _selectedIds.add(tag.id);
      }
    });
  }
}
