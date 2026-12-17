import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/surface/surface/app_surface.dart';

enum AppSectionEmphasis { primary, secondary }

class AppSectionCard extends StatelessWidget {
  const AppSectionCard({
    required this.title,
    required this.child,
    super.key,
    this.subtitle,
    this.onTitleTap,
    this.titleActionIcon,
    this.titleActionIconSize = AppSpacing.space16,
    this.titleTooltip,
    this.trailing,
    this.headerPadding = const EdgeInsets.fromLTRB(
      AppSpacing.space16,
      AppSpacing.space16,
      AppSpacing.space16,
      0,
    ),
    this.contentPadding = const EdgeInsets.fromLTRB(
      AppSpacing.space16,
      AppSpacing.space16,
      AppSpacing.space16,
      AppSpacing.space16,
    ),
    this.emphasis = AppSectionEmphasis.secondary,
    this.variant = AppSurfaceVariant.filled,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onTitleTap;
  final IconData? titleActionIcon;
  final double titleActionIconSize;
  final String? titleTooltip;
  final Widget? trailing;
  final EdgeInsetsGeometry headerPadding;
  final EdgeInsetsGeometry contentPadding;
  final Widget child;
  final AppSectionEmphasis emphasis;
  final AppSurfaceVariant variant;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final titleContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTitle(context, colors),
        if (subtitle != null) ...[
          const SizedBox(height: AppSpacing.space4),
          Text(
            subtitle!,
            style: context.appTextStyles.listSupporting.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
    return AppSurface(
      variant: variant,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: headerPadding,
            child: OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              spacing: AppSpacing.space8,
              overflowSpacing: AppSpacing.space8,
              overflowAlignment: OverflowBarAlignment.start,
              children: [titleContent, ?trailing],
            ),
          ),
          Padding(padding: contentPadding, child: child),
        ],
      ),
    );
  }

  Widget _buildTitle(BuildContext context, ColorScheme colors) {
    final text = Text(
      title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: emphasis == AppSectionEmphasis.primary
          ? context.appTextStyles.sectionTitleStrong
          : context.appTextStyles.subsectionTitleStrong,
    );
    if (onTitleTap == null) return text;
    return Tooltip(
      message: titleTooltip ?? title,
      child: Semantics(
        button: true,
        label: titleTooltip ?? title,
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.radiusMd),
          child: InkWell(
            key: const ValueKey('app-section-title-action'),
            onTap: onTitleTap,
            borderRadius: BorderRadius.circular(AppRadius.radiusMd),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSpacing.space48),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: text),
                  if (titleActionIcon != null) ...[
                    const SizedBox(width: AppSpacing.space4),
                    Icon(
                      titleActionIcon,
                      size: titleActionIconSize,
                      color: colors.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
