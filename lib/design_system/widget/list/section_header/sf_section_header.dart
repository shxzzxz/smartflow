part of '../sf_list.dart';

@immutable
class SfSectionHeaderStyle {
  const SfSectionHeaderStyle({
    this.titleStyle,
    this.descriptionStyle,
    this.padding,
  });

  final TextStyle? titleStyle, descriptionStyle;
  final EdgeInsetsGeometry? padding;
}

class SfSectionHeader extends StatelessWidget {
  const SfSectionHeader({
    super.key,
    required this.title,
    this.description,
    this.leading,
    this.trailing,
    this.onTap,
    this.style = const SfSectionHeaderStyle(),
  });

  final String title;
  final String? description;
  final Widget? leading, trailing;
  final VoidCallback? onTap;
  final SfSectionHeaderStyle style;

  @override
  Widget build(BuildContext context) {
    final text = context.appTextStyles;
    final colors = Theme.of(context).colorScheme;
    Widget main = Row(
      spacing: AppSpacing.space8,
      children: [
        ?leading,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.space4,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: text.groupTitle
                      .copyWith(fontWeight: AppTypography.emphasisWeight)
                      .merge(style.titleStyle),
                ),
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
        child: LayoutBuilder(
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
