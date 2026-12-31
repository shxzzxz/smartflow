part of '../sf_list.dart';

@immutable
class SfSectionHeaderStyle {
  const SfSectionHeaderStyle({
    this.titleStyle,
    this.descriptionStyle,
    this.padding,
    this.wrapTrailing = false,
  });

  final TextStyle? titleStyle, descriptionStyle;
  final EdgeInsetsGeometry? padding;
  final bool wrapTrailing;
}

class SfSectionHeader extends StatelessWidget {
  const SfSectionHeader({
    super.key,
    required this.title,
    this.description,
    this.leading,
    this.trailing,
    this.onTap,
    this.titleActionIcon,
    this.style = const SfSectionHeaderStyle(),
  });

  final String title;
  final String? description;
  final Widget? leading, trailing;
  final VoidCallback? onTap;
  final IconData? titleActionIcon;
  final SfSectionHeaderStyle style;

  @override
  Widget build(BuildContext context) {
    final text = context.appTextStyles;
    final colors = Theme.of(context).colorScheme;
    final heading = Text(
      title,
      maxLines: style.wrapTrailing ? 2 : null,
      overflow: style.wrapTrailing ? TextOverflow.ellipsis : null,
      style: text.groupTitle
          .copyWith(fontWeight: AppTypography.emphasisWeight)
          .merge(style.titleStyle),
    );
    Widget main = Row(
      mainAxisSize: style.wrapTrailing ? MainAxisSize.min : MainAxisSize.max,
      spacing: AppSpacing.space8,
      children: [
        ?leading,
        Flexible(
          fit: style.wrapTrailing ? FlexFit.loose : FlexFit.tight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.space4,
            children: [
              Semantics(
                header: true,
                child: onTap != null && titleActionIcon != null
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: AppSpacing.space4,
                        children: [
                          Flexible(child: heading),
                          Icon(titleActionIcon, size: AppSpacing.space16),
                        ],
                      )
                    : heading,
              ),
              if (description case final description?
                  when description.isNotEmpty)
                Text(
                  description,
                  style: text.formSupporting.merge(style.descriptionStyle),
                ),
            ],
          ),
        ),
      ],
    );
    if (onTap != null) {
      main = InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.radiusMd),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.space48),
          child: main,
        ),
      );
    }
    return Padding(
      padding:
          style.padding ??
          const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
      child: Material(
        type: MaterialType.transparency,
        textStyle: style.wrapTrailing ? DefaultTextStyle.of(context).style : null,
        child: style.wrapTrailing
            ? OverflowBar(
                alignment: MainAxisAlignment.spaceBetween,
                spacing: AppSpacing.space8,
                overflowSpacing: AppSpacing.space8,
                overflowAlignment: OverflowBarAlignment.start,
                children: [main, ?trailing],
              )
            : LayoutBuilder(
                builder: (_, constraints) => Row(
                  spacing: AppSpacing.space8,
                  children: [
                    Expanded(child: main),
                    if (trailing case final trailing?)
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth:
                              constraints.maxWidth *
                              AppListTokens.trailingWidthFactor,
                        ),
                        child: DefaultTextStyle.merge(
                          style: text.listSupporting.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                          child: trailing,
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}
