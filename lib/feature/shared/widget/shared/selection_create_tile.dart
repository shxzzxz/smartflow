import 'package:smartflow/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:smartflow/design_system/token/component.dart';

class SelectionCreateTile extends StatelessWidget {
  const SelectionCreateTile({
    required this.label,
    required this.creating,
    required this.error,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool creating;
  final String? error;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SfListItem.custom(
      leading: creating
          ? const SizedBox.square(
              dimension: AppComponentTokens.loadingIndicatorSize,
              child: SfProgressIndicator.circular(
                strokeWidth: AppComponentTokens.loadingIndicatorStrokeWidth,
              ),
            )
          : const Icon(Icons.add),
      enabled: !creating,
      onTap: creating ? null : onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.titleMedium),
          Semantics(
            liveRegion: true,
            child: Text(
              error ?? (creating ? '正在创建…' : '使用当前输入内容创建并选择'),
              style: error == null
                  ? null
                  : TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }
}
