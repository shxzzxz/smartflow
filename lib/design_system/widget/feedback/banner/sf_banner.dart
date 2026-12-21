import 'package:flutter/material.dart';
import '../../../theme/app_chrome_theme.dart';
import '../../../theme/app_text_styles.dart';
import '../../../token/motion.dart';
import '../../../token/spacing.dart';
import '../../../util/app_motion_builder.dart';
import '../../action/button/sf_button_style.dart';
import '../../action/icon_button/sf_icon_button.dart';
import '../../surface/surface_material/sf_surface_material.dart';
import '../feedback_transition.dart';
import '../sf_status_tone.dart';

enum SfBannerVariant { tonal, outlined, plain }

enum SfBannerActionPlacement { auto, trailing, below }

class SfBanner extends StatefulWidget {
  const SfBanner({
    super.key,
    required this.message,
    this.title,
    this.leading,
    this.action,
    this.showIcon = true,
    this.variant = SfBannerVariant.tonal,
    this.tone = SfStatusTone.info,
    this.material = SfSurfaceFinish.auto,
    this.cornerRadius,
    this.actionPlacement = SfBannerActionPlacement.auto,
    this.visible = true,
    this.onClose,
    this.onTap,
    this.collapsedLines,
    this.initiallyExpanded = false,
    this.onExpandedChanged,
  }) : assert(collapsedLines == null || collapsedLines > 0),
       assert(cornerRadius == null || cornerRadius >= 0);
  final String message;
  final String? title;
  final Widget? leading, action;
  final bool showIcon, visible, initiallyExpanded;
  final SfBannerVariant variant;
  final SfStatusTone tone;
  final SfSurfaceFinish material;
  final double? cornerRadius;
  final SfBannerActionPlacement actionPlacement;
  final VoidCallback? onTap, onClose;
  final int? collapsedLines;
  final ValueChanged<bool>? onExpandedChanged;
  @override
  State<SfBanner> createState() => _BannerState();
}

class _BannerState extends State<SfBanner> {
  late bool _expanded = widget.initiallyExpanded;
  @override
  void didUpdateWidget(SfBanner old) {
    super.didUpdateWidget(old);
    if (widget.initiallyExpanded != old.initiallyExpanded ||
        widget.message != old.message) {
      _expanded = widget.initiallyExpanded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.durationFast;
    return AnimatedSize(
      duration: duration,
      curve: AppMotion.dialogDecelerate,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: duration,
        layoutBuilder: (current, old) => Stack(
          alignment: Alignment.topCenter,
          children: [
            for (final w in old)
              Positioned.fill(
                child: IgnorePointer(
                  child: OverflowBox(
                    minHeight: 0,
                    maxHeight: double.infinity,
                    alignment: Alignment.topCenter,
                    child: w,
                  ),
                ),
              ),
            current ?? const SizedBox.shrink(),
          ],
        ),
        child: !widget.visible
            ? null
            : Semantics(
                liveRegion: true,
                child: LayoutBuilder(
                  builder: (context, box) => _surface(context, box, duration),
                ),
              ),
      ),
    );
  }

  Widget _surface(BuildContext context, BoxConstraints box, Duration duration) {
    final colors = Theme.of(context).colorScheme;

    final plain = widget.variant == SfBannerVariant.plain;
    final hasIcon = widget.leading != null || widget.showIcon;
    final width = box.hasBoundedWidth
        ? box.maxWidth
        : MediaQuery.sizeOf(context).width;
    final compact = width < 170;
    final icon = hasIcon && !compact;
    final horizontal = plain ? 0.0 : AppSpacing.space12;
    final textWidth =
        width -
        horizontal * 2 -
        (icon ? 28 : 0) -
        (widget.onClose == null ? 0 : 44);
    final below =
        widget.action != null &&
        switch (widget.actionPlacement) {
          SfBannerActionPlacement.below => true,
          SfBannerActionPlacement.trailing => false,
          SfBannerActionPlacement.auto =>
            textWidth < 180 || !_fits(context, textWidth * .6, 2),
        };
    final single =
        widget.title == null &&
        !below &&
        _fits(context, widget.action == null ? textWidth : textWidth * .6, 1);
    final finish = widget.material.resolve(
      context,
      automatic: AppChromeTheme.of(context).usesGlassHeader
          ? SfSurfaceFinish.frosted
          : SfSurfaceFinish.soft,
    );
    final radius = widget.cornerRadius ?? (single ? 28.0 : 16.0);
    Widget contentFor(OutlinedBorder shape, Color accent) {
      return Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: widget.onTap,
          customBorder: shape,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontal,
              vertical: single ? AppSpacing.space8 : AppSpacing.space12,
            ),
            child: Row(
              spacing: AppSpacing.space8,
              children: [
                if (icon)
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: width * .2),
                    child: IconTheme.merge(
                      data: IconThemeData(size: 20, color: accent),
                      child: widget.leading ?? Icon(statusIcon(widget.tone)),
                    ),
                  ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return _message(context, constraints, below, duration);
                    },
                  ),
                ),
                if (widget.action != null && !below)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: (textWidth * .4 - 8).clamp(0, double.infinity),
                    ),
                    child: widget.action,
                  ),
                if (widget.onClose != null)
                  SfIconButton(
                    icon: const Icon(Icons.close_rounded),
                    tooltip: '关闭',
                    onPressed: widget.onClose,
                    style: SfButtonDefaults.inline,
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return AppMotionBuilder<Color>(
      duration: duration,
      tween: _AccentTween(end: sfStatusToneColor(context, widget.tone)),
      builder: (_, accent, _) => AppMotionBuilder<double>(
        duration: duration,
        tween: Tween(end: radius),
        builder: (_, r, _) {
          final shape = RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(r),
          );
          final content = contentFor(shape, accent);
          if (plain) return content;
          final outlined = widget.variant == SfBannerVariant.outlined;
          return DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: ShapeDecoration(
              shape: shape.copyWith(
                side: outlined
                    ? BorderSide(color: accent.withValues(alpha: .44))
                    : BorderSide.none,
              ),
            ),
            child: SfSurfaceLayer(
              material: finish,
              backdrop: true,
              shape: shape,
              color: outlined
                  ? colors.surface
                  : Color.alphaBlend(
                      accent.withValues(alpha: .115),
                      colors.surface,
                    ),
              child: content,
            ),
          );
        },
      ),
    );
  }

  bool _fits(BuildContext context, double w, int lines) {
    final painter = TextPainter(
      text: TextSpan(
        text: widget.message,
        style: DefaultTextStyle.of(
          context,
        ).style.merge(context.appTextStyles.listSupporting),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: lines,
    )..layout(maxWidth: w.clamp(0, double.infinity));
    final result = !painter.didExceedMaxLines;
    painter.dispose();
    return result;
  }

  Widget _message(
    BuildContext context,
    BoxConstraints constraints,
    bool below,
    Duration duration,
  ) {
    final styles = context.appTextStyles;
    final colors = Theme.of(context).colorScheme;
    final expandable =
        widget.collapsedLines != null &&
        !_fits(context, constraints.maxWidth, widget.collapsedLines!);
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.title case final title?) ...[
          Text(title, style: styles.listTitle),
          const SizedBox(height: AppSpacing.space4),
        ],
        FeedbackTransition(
          alignment: AlignmentDirectional.centerStart,
          slide: .15,
          child: Text(
            widget.message,
            key: ValueKey(widget.message),
            style: styles.listSupporting.copyWith(color: colors.onSurface),
            maxLines: expandable && !_expanded ? widget.collapsedLines : null,
            overflow: expandable && !_expanded ? TextOverflow.ellipsis : null,
          ),
        ),
        if (below)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space6),
            child: widget.action,
          ),
      ],
    );
    if (!expandable) return body;
    final arrow = SfIconButton(
      icon: AnimatedRotation(
        turns: _expanded ? .5 : 0,
        duration: duration,
        curve: AppMotion.dialogDecelerate,
        child: const Icon(Icons.expand_more_rounded),
      ),
      tooltip: _expanded ? '收起' : '展开',
      style: SfButtonDefaults.inline,
      onPressed: () {
        setState(() => _expanded = !_expanded);
        widget.onExpandedChanged?.call(_expanded);
      },
    );
    if (constraints.maxWidth < 100) {
      return Column(mainAxisSize: MainAxisSize.min, children: [body, arrow]);
    }
    return Row(
      spacing: AppSpacing.space4,
      children: [
        Expanded(child: body),
        arrow,
      ],
    );
  }
}

class _AccentTween extends Tween<Color> {
  _AccentTween({required super.end});
  @override
  Color lerp(double t) => Color.lerp(begin, end, t)!;
}
