import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:smartflow/app/provider.dart';
import 'package:smartflow/application/ledger/ledger_command_api.dart';

import 'action_guard.dart';
import 'ui_action_outcome.dart';

final _logger = Logger('feature.tag.selection');

Future<UiActionOutcome<TagView>> createTagForSelection(
  Ref ref,
  String name, {
  void Function(TagView tag)? onCreated,
}) {
  return guardUiAction(_logger, 'Create tag', () async {
    final id = await ref.read(tagApplicationServiceProvider).createTag(name);
    final tag = TagView(id: id, name: name, sortOrder: 0, usageCount: 0);
    if (ref.mounted) onCreated?.call(tag);
    return tag;
  });
}

/// 词表流可能在创建命令之前或之后刷新。优先保留词表中的完整记录。
List<TagView> withCreatedTag(List<TagView> tags, TagView tag) {
  if (tags.any((item) => item.id == tag.id)) return tags;
  return [...tags, tag];
}
