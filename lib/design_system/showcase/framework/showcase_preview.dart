import 'package:flutter/material.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';

/// 自带表面的组件直接展示，其余组件使用统一的预览区域。
class ShowcasePreview extends StatelessWidget {
  const ShowcasePreview({required this.child, this.onPage = false, super.key});

  final Widget child;
  final bool onPage;

  @override
  Widget build(BuildContext context) => onPage
      ? child
      : AppSurface(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.space16),
            child: child,
          ),
        );
}

void ignoreShowcaseSwitchChange(bool _) {}

void showcaseMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class ShowcaseState extends StatelessWidget {
  const ShowcaseState({
    super.key,
    required this.label,
    required this.child,
    this.inline = false,
  });

  final String label;
  final Widget child;

  /// 行内示例左对齐并使用更小的标签间距；默认示例横向拉伸。
  final bool inline;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: inline
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.stretch,
      spacing: inline ? AppSpacing.space4 : AppSpacing.space6,
      children: [
        Text(label, style: context.appTextStyles.listSupporting),
        child,
      ],
    );
  }
}

class SampleTile extends StatelessWidget {
  const SampleTile({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppSpacing.space48 * 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.space4,
        children: [
          child,
          Text(label, style: context.appTextStyles.listSupporting),
        ],
      ),
    );
  }
}

class PreviewBox extends StatelessWidget {
  const PreviewBox({super.key, required this.child, this.width});

  final Widget child;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: width,
      padding: const EdgeInsets.all(AppSpacing.space8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.radiusMd),
        border: Border.all(
          color: colors.outlineVariant.withValues(
            alpha: AppComponentTokens.subduedOutlineOpacity,
          ),
        ),
      ),
      child: child,
    );
  }
}

class PreviewBackdrop extends StatelessWidget {
  const PreviewBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.space12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(
          alpha: AppComponentTokens.segmentedControlTrackOpacity,
        ),
        borderRadius: BorderRadius.circular(AppRadius.radiusLg),
      ),
      child: child,
    );
  }
}

class ProgressSample extends StatelessWidget {
  const ProgressSample({
    super.key,
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: LinearProgressIndicator(
            value: value,
            color: color,
            backgroundColor: colors.surfaceContainerHighest,
          ),
        ),
        const SizedBox(width: AppSpacing.space12),
        SizedBox(
          width: AppSpacing.space32 * 2,
          child: Text(label, style: context.appTextStyles.listSupporting),
        ),
      ],
    );
  }
}

class ColorSample extends StatelessWidget {
  const ColorSample({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SampleTile(
      label: label,
      child: Container(
        height: AppSpacing.space48,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppRadius.radiusMd),
        ),
      ),
    );
  }
}

class TokenSample extends StatelessWidget {
  const TokenSample({
    super.key,
    required this.label,
    required this.size,
    required this.radius,
  });

  final String label;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SampleTile(
      label: label,
      child: Container(
        width: AppSpacing.space48,
        height: AppSpacing.space48,
        padding: EdgeInsets.all(size / 2),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
      ),
    );
  }
}
