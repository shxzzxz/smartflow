import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../theme/app_text_styles.dart';
import '../../../token/motion.dart';
import '../../../token/spacing.dart';
import '../progress_indicator/sf_progress_indicator.dart';
import '../sf_status_tone.dart';
part 'state_illustration.dart';

enum SfStateKind { empty, noResults, error, loading, custom }

enum SfStateViewLayout { stacked, inline }

enum SfStateViewSize { auto, small, medium, large }

enum SfStateGraphicStyle { auto, none, icon, decorated, illustration }

class SfStateView extends StatelessWidget {
  const SfStateView.empty({
    super.key,
    this.title,
    this.message,
    this.action,
    this.icon,
    this.illustration,
    this.tone = SfStatusTone.primary,
    this.layout = SfStateViewLayout.stacked,
    this.size = SfStateViewSize.auto,
    this.graphicStyle = SfStateGraphicStyle.auto,
    this.padding,
    this.animated = true,
  }) : indicator = null,
       kind = SfStateKind.empty;
  const SfStateView.noResults({
    super.key,
    this.title,
    this.message,
    this.action,
    this.icon,
    this.illustration,
    this.tone = SfStatusTone.primary,
    this.layout = SfStateViewLayout.stacked,
    this.size = SfStateViewSize.auto,
    this.graphicStyle = SfStateGraphicStyle.auto,
    this.padding,
    this.animated = true,
  }) : indicator = null,
       kind = SfStateKind.noResults;
  const SfStateView.error({
    super.key,
    this.title,
    this.message,
    this.action,
    this.icon,
    this.illustration,
    this.tone = SfStatusTone.danger,
    this.layout = SfStateViewLayout.stacked,
    this.size = SfStateViewSize.auto,
    this.graphicStyle = SfStateGraphicStyle.auto,
    this.padding,
    this.animated = true,
  }) : indicator = null,
       kind = SfStateKind.error;
  const SfStateView.loading({
    super.key,
    this.title,
    this.message,
    this.action,
    this.icon,
    this.illustration,
    this.tone = SfStatusTone.primary,
    this.layout = SfStateViewLayout.stacked,
    this.size = SfStateViewSize.auto,
    this.graphicStyle = SfStateGraphicStyle.auto,
    this.padding,
    this.animated = true,
    this.indicator,
  }) : kind = SfStateKind.loading;
  const SfStateView.custom({
    super.key,
    this.title,
    this.message,
    this.action,
    this.icon,
    this.illustration,
    this.tone = SfStatusTone.primary,
    this.layout = SfStateViewLayout.stacked,
    this.size = SfStateViewSize.auto,
    this.graphicStyle = SfStateGraphicStyle.auto,
    this.padding,
    this.animated = true,
  }) : indicator = null,
       kind = SfStateKind.custom;
  final SfStateKind kind;
  final String? title, message;
  final Widget? action, icon, illustration, indicator;
  final SfStatusTone tone;
  final SfStateViewLayout layout;
  final SfStateViewSize size;
  final SfStateGraphicStyle graphicStyle;
  final EdgeInsetsGeometry? padding;
  final bool animated;
  @override
  Widget build(BuildContext context) {
    final motion = animated && !MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        final inline = layout == SfStateViewLayout.inline;
        final small = inline || box.maxWidth < 240 || box.maxHeight < 180;
        final large =
            box.maxWidth >= 300 && box.hasBoundedHeight && box.maxHeight >= 360;
        final resolved = small
            ? SfStateViewSize.small
            : size == SfStateViewSize.auto
            ? (large ? SfStateViewSize.large : SfStateViewSize.medium)
            : size;
        final compact = resolved == SfStateViewSize.small;
        final full = resolved == SfStateViewSize.large;
        final graphic = graphicStyle != SfStateGraphicStyle.auto
            ? graphicStyle
            : illustration != null
            ? SfStateGraphicStyle.illustration
            : compact
            ? SfStateGraphicStyle.icon
            : full && icon == null && kind != SfStateKind.custom
            ? SfStateGraphicStyle.illustration
            : icon != null || kind != SfStateKind.custom
            ? SfStateGraphicStyle.decorated
            : SfStateGraphicStyle.none;
        final accent = sfStatusToneColor(context, tone);
        final styles = context.appTextStyles;
        final align = inline ? TextAlign.start : TextAlign.center;
        final duration = motion
            ? const Duration(milliseconds: 480)
            : Duration.zero;
        final art = graphic == SfStateGraphicStyle.none
            ? null
            : _graphic(accent, graphic, compact, full);
        final inset =
            padding ??
            EdgeInsets.all(
              compact
                  ? AppSpacing.space12
                  : full
                  ? AppSpacing.space24
                  : AppSpacing.space20,
            );
        final content = TweenAnimationBuilder<double>(
          key: ValueKey((kind, title, message, motion)),
          duration: duration,
          tween: Tween<double>(begin: motion ? 0 : 1, end: 1),
          builder: (context, t, _) {
            Widget stage(double start, Widget item, {bool image = false}) {
              final phase = Interval(
                start,
                start + (image ? .75 : .57),
              ).transform(t);
              final eased =
                  (image ? AppMotion.bottomSpring : AppMotion.dialogDecelerate)
                      .transform(phase);
              return Opacity(
                opacity: (phase * 2).clamp(0, 1),
                child: Transform.translate(
                  offset: Offset(0, 8 * (1 - eased)),
                  child: image
                      ? Transform.scale(scale: .85 + .15 * eased, child: item)
                      : item,
                ),
              );
            }

            final text = Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: inline
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              children: [
                if (title != null)
                  stage(
                    .12,
                    Text(
                      title!,
                      style: full
                          ? styles.sectionTitleStrong
                          : styles.listTitle,
                      textAlign: align,
                    ),
                  ),
                if (message != null) ...[
                  if (title != null) const SizedBox(height: AppSpacing.space4),
                  stage(
                    .23,
                    Text(
                      message!,
                      style: styles.listSupporting,
                      textAlign: align,
                    ),
                  ),
                ],
                if (action != null) ...[
                  const SizedBox(height: AppSpacing.space12),
                  stage(.34, action!),
                ],
              ],
            );
            final hasText = title != null || message != null || action != null;
            if (inline) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.space12,
                children: [
                  if (art != null) stage(0, art, image: true),
                  if (hasText) Flexible(child: text),
                ],
              );
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.space12,
              children: [
                if (art != null) stage(0, art, image: true),
                if (hasText) text,
              ],
            );
          },
        );
        final padded = Padding(padding: inset, child: content);
        final view = box.hasBoundedHeight
            ? SingleChildScrollView(primary: false, child: padded)
            : padded;
        return Align(
          heightFactor: 1,
          alignment: inline
              ? AlignmentDirectional.centerStart
              : Alignment.center,
          child: !motion
              ? view
              : AnimatedSwitcher(
                  duration: AppMotion.durationStandard,
                  child: KeyedSubtree(key: ValueKey(kind), child: view),
                ),
        );
      },
    );
  }

  Widget _graphic(
    Color accent,
    SfStateGraphicStyle style,
    bool compact,
    bool full,
  ) {
    if (kind == SfStateKind.loading) {
      return indicator ??
          illustration ??
          icon ??
          SfProgressIndicator.circular(
            color: accent,
            size: compact
                ? SfProgressSize.small
                : full
                ? SfProgressSize.large
                : SfProgressSize.medium,
          );
    }
    final dimension = compact
        ? 36.0
        : full
        ? 132.0
        : 88.0;
    if (style == SfStateGraphicStyle.illustration) {
      if (illustration != null) {
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: dimension,
            maxHeight: dimension,
          ),
          child: illustration,
        );
      }
      if (kind != SfStateKind.custom) {
        return _Illustration(
          kind: kind,
          accent: accent,
          dimension: dimension,
          animated: animated,
        );
      }
    }
    final content = IconTheme.merge(
      data: IconThemeData(
        size: compact
            ? 24
            : full
            ? 44
            : 32,
        color: accent,
      ),
      child:
          icon ??
          Icon(switch (kind) {
            SfStateKind.error => Icons.error_outline_rounded,
            SfStateKind.noResults => Icons.search_off_rounded,
            _ => Icons.inbox_outlined,
          }),
    );
    return style == SfStateGraphicStyle.decorated
        ? DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  accent.withValues(alpha: .18),
                  accent.withValues(alpha: .045),
                ],
              ),
            ),
            child: Padding(
              padding: EdgeInsets.all(compact ? 6 : 16),
              child: content,
            ),
          )
        : content;
  }
}
