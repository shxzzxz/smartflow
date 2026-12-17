import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/action/button/sf_button.dart';
import 'package:smartflow/design_system/widget/action/button/sf_button_style.dart';

class PickerDialogShell extends StatelessWidget {
  const PickerDialogShell({super.key, required this.children, this.footer});

  final List<Widget> children;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final maxDialogHeight =
        MediaQuery.sizeOf(context).height - AppSpacing.space48;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space24,
        vertical: AppSpacing.space24,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 336, maxHeight: maxDialogHeight),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.space12,
              AppSpacing.space12,
              AppSpacing.space12,
              AppSpacing.space10,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...children,
                if (footer != null) ...[
                  const SizedBox(height: AppSpacing.space10),
                  footer!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PickerDialogFooter extends StatelessWidget {
  const PickerDialogFooter({
    super.key,
    required this.onCancel,
    required this.onConfirm,
  });

  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        SfButton(
          onPressed: onCancel,
          label: '取消',
          style: const SfButtonStyle.borderless(),
        ),
        const SizedBox(width: AppSpacing.space8),
        SfButton(onPressed: onConfirm, label: '确定'),
      ],
    );
  }
}

class PickerTitleBar extends StatelessWidget {
  const PickerTitleBar({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space6,
        vertical: AppSpacing.space4,
      ),
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: context.appTextStyles.subsectionTitle,
      ),
    );
  }
}
