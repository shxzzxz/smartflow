import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/application/ledger/ledger_command_api.dart';
import 'package:smartflow/design_system/design_system.dart';

class TransactionBatchTagActionSheet extends StatelessWidget {
  const TransactionBatchTagActionSheet({super.key});

  @override
  Widget build(BuildContext context) =>
      const SfBottomSheet<TransactionTagBatchOperation>.actions(
        title: '标签管理',
        items: [
          SfSheetAction(
            value: TransactionTagBatchOperation.add,
            label: '新增标签',
            icon: RemixIcons.add_line,
          ),
          SfSheetAction(
            value: TransactionTagBatchOperation.remove,
            label: '删除标签',
            icon: RemixIcons.subtract_line,
          ),
          SfSheetAction(
            value: TransactionTagBatchOperation.clear,
            label: '清空标签',
            icon: RemixIcons.delete_bin_line,
            tone: SfActionTone.danger,
          ),
        ],
      );
}
