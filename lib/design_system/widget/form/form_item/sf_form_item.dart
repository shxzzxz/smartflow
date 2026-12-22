part of '../sf_form.dart';

@immutable
class SfFormItemStyle {
  const SfFormItemStyle({
    this.labelStyle,
    this.valueStyle,
    this.supportingStyle,
    this.activeColor,
    this.errorColor,
    this.pressedColor,
  });
  final TextStyle? labelStyle, valueStyle, supportingStyle;
  final Color? activeColor, errorColor, pressedColor;
}

class SfFormItem extends StatelessWidget {
  const SfFormItem({
    super.key,
    required this.label,
    this.layout,
    this.labelWidth,
    this.labelAlign,
    this.contentAlignment,
    this.verticalAlignment = CrossAxisAlignment.center,
    this.minHeight = AppFormTokens.rowMinHeight,
    this.leading,
    this.trailing,
    this.requiredIndicator = false,
    this.supportingText,
    this.errorText,
    this.enabled = true,
    this.style = const SfFormItemStyle(),
    required Widget this.child,
    this.onTap,
    this.supportingPlacement = SfSupportingPlacement.content,
    this.focused = false,
  }) : value = null,
       valueColor = null,
       maxLines = 1,
       showIndicator = false,
       toggleValue = null,
       onChanged = null,
       validator = null,
       onSaved = null,
       autovalidateMode = AutovalidateMode.disabled;

  const SfFormItem.value({
    super.key,
    required this.label,
    this.layout,
    this.labelWidth,
    this.labelAlign,
    this.contentAlignment,
    this.verticalAlignment = CrossAxisAlignment.center,
    this.minHeight = AppFormTokens.rowMinHeight,
    this.leading,
    this.trailing,
    this.requiredIndicator = false,
    this.supportingText,
    this.errorText,
    this.enabled = true,
    this.style = const SfFormItemStyle(),
    required String this.value,
    this.valueColor,
    this.maxLines = 1,
    this.showIndicator = false,
    this.onTap,
    this.supportingPlacement = SfSupportingPlacement.content,
  }) : child = null,
       focused = false,
       toggleValue = null,
       onChanged = null,
       validator = null,
       onSaved = null,
       autovalidateMode = AutovalidateMode.disabled;

  const SfFormItem.toggle({
    super.key,
    required this.label,
    this.layout,
    this.labelWidth,
    this.labelAlign,
    this.contentAlignment,
    this.verticalAlignment = CrossAxisAlignment.center,
    this.minHeight = AppFormTokens.rowMinHeight,
    this.leading,
    this.trailing,
    this.requiredIndicator = false,
    this.supportingText,
    this.errorText,
    this.enabled = true,
    this.style = const SfFormItemStyle(),
    required bool value,
    required this.onChanged,
    this.validator,
    this.onSaved,
    this.autovalidateMode = AutovalidateMode.disabled,
    this.supportingPlacement = SfSupportingPlacement.label,
  }) : toggleValue = value,
       value = null,
       child = null,
       focused = false,
       onTap = null,
       maxLines = 1,
       valueColor = null,
       showIndicator = false;

  final String label;
  final Widget? child, leading, trailing;
  final String? value, supportingText, errorText;
  final Color? valueColor;
  final int maxLines;
  final bool enabled, requiredIndicator, showIndicator, focused;
  final SfFormLayout? layout;
  final SfSupportingPlacement supportingPlacement;
  final double? labelWidth;
  final double minHeight;
  final TextAlign? labelAlign, contentAlignment;
  final CrossAxisAlignment verticalAlignment;
  final VoidCallback? onTap;
  final bool? toggleValue;
  final ValueChanged<bool>? onChanged;
  final FormFieldValidator<bool>? validator;
  final FormFieldSetter<bool>? onSaved;
  final AutovalidateMode autovalidateMode;
  final SfFormItemStyle style;

  @override
  Widget build(BuildContext context) {
    final scope = _FormScope.of(context);
    final active = enabled && (scope?.enabled ?? true);
    if (toggleValue != null) {
      final interactive = active && onChanged != null;
      return SfControlledFormField<bool>(
        enabled: interactive,
        value: toggleValue,
        validator: validator,
        forceErrorText: errorText,
        autovalidateMode: autovalidateMode,
        onSaved: onSaved,
        onChanged: (next) {
          if (next != null) onChanged?.call(next);
        },
        builder: (context, current, error, change) => SwitchRowInteraction(
          value: current ?? toggleValue!,
          onChanged: interactive ? change : null,
          builder: (control, states, tap) =>
              _buildItem(context, control, interactive, error, tap, states),
        ),
      );
    }
    final alignment =
        contentAlignment ??
        scope?.section?.contentAlignment ??
        (value == null ? TextAlign.start : TextAlign.end);
    final content =
        child ??
        Text(
          value!,
          textAlign: alignment,
          maxLines: maxLines,
          overflow: TextOverflow.ellipsis,
          style: context.appTextStyles.formValue
              .merge(style.valueStyle)
              .copyWith(color: valueColor),
        );
    return _buildItem(context, content, active, errorText, onTap, null);
  }

  Widget _buildItem(
    BuildContext context,
    Widget content,
    bool active,
    String? error,
    VoidCallback? tap,
    WidgetStatesController? states,
  ) {
    final section = _FormScope.of(context)?.section;
    final horizontal =
        (layout ?? section?.layout ?? SfFormLayout.horizontal) ==
        SfFormLayout.horizontal;
    final labelAlignment = labelAlign ?? section?.labelAlign ?? TextAlign.start;
    final alignment =
        contentAlignment ??
        section?.contentAlignment ??
        (value != null || toggleValue != null
            ? TextAlign.end
            : TextAlign.start);
    final colors = Theme.of(context).colorScheme;
    final errorColor = style.errorColor ?? colors.error;
    final highlight = focused && active;
    final message = _FieldMessage(
      text: error ?? supportingText,
      error: error != null,
      style: context.appTextStyles.formSupporting
          .merge(style.supportingStyle)
          .copyWith(color: error == null ? null : errorColor),
    );
    final underLabel =
        supportingPlacement == SfSupportingPlacement.label && label.isNotEmpty;
    final labelWidget = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (label.isNotEmpty)
          Row(
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: AppSpacing.space6),
              ],
              Expanded(
                child: Align(
                  alignment: _align(labelAlignment),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: TweenAnimationBuilder<Color?>(
                          duration: _motion(
                            context,
                            highlight
                                ? AppMotion.durationStandard
                                : AppMotion.formExit,
                          ),
                          curve: AppMotion.dialogDecelerate,
                          tween: ColorTween(
                            end: error != null
                                ? errorColor
                                : highlight
                                ? style.activeColor ?? colors.primary
                                : style.labelStyle?.color ?? colors.onSurface,
                          ),
                          builder: (context, color, _) => Text(
                            label,
                            textAlign: labelAlignment,
                            style: context.appTextStyles.formLabel
                                .merge(style.labelStyle)
                                .copyWith(color: color),
                          ),
                        ),
                      ),
                      if (requiredIndicator) ...[
                        const SizedBox(width: AppSpacing.space2),
                        Text(
                          '*',
                          semanticsLabel: '必填',
                          style: context.appTextStyles.formLabel.copyWith(
                            color: errorColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        if (underLabel) message,
      ],
    );
    final aligned = Align(
      heightFactor: 1,
      alignment: _align(alignment),
      child: content,
    );
    final body = Row(
      children: [
        if (label.isEmpty && leading != null) ...[
          leading!,
          const SizedBox(width: AppSpacing.space6),
        ],
        Expanded(child: aligned),
        if (trailing != null) ...[
          const SizedBox(width: AppSpacing.space6),
          trailing!,
        ],
        if (showIndicator)
          Icon(
            RemixIcons.arrow_right_s_line,
            size: AppSpacing.space20,
            color: colors.onSurfaceVariant,
          ),
      ],
    );
    // 固定列在窄容器内按比例收窄，保留内容空间并支持弹窗的固有宽度测量。
    final hasLabel = label.isNotEmpty;
    final labelColumn = MinColumnWidth(
      FixedColumnWidth(
        labelWidth ?? section?.labelWidth ?? AppFormTokens.labelWidth,
      ),
      const FractionColumnWidth(AppFormTokens.maxLabelFraction),
    );
    final flexibleToggle =
        toggleValue != null &&
        underLabel &&
        labelWidth == null &&
        trailing == null &&
        contentAlignment == null;
    final alignmentY = switch (verticalAlignment) {
      CrossAxisAlignment.start => TableCellVerticalAlignment.top,
      CrossAxisAlignment.end => TableCellVerticalAlignment.bottom,
      _ => TableCellVerticalAlignment.middle,
    };
    Widget columns(Widget left, Widget right) => Table(
      columnWidths: {0: labelColumn},
      defaultVerticalAlignment: alignmentY,
      children: [
        TableRow(children: [left, right]),
      ],
    );
    final Widget row;
    if (!hasLabel) {
      row = body;
    } else if (!horizontal) {
      row = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space8,
        children: [labelWidget, body],
      );
    } else if (flexibleToggle) {
      row = Row(
        children: [
          Expanded(child: labelWidget),
          content,
        ],
      );
    } else {
      row = columns(
        Padding(
          padding: const EdgeInsetsDirectional.only(end: AppSpacing.space8),
          child: labelWidget,
        ),
        body,
      );
    }
    return _FormScope(
      enabled: active,
      embedded: true,
      section: section,
      child: _FormInteraction(
        enabled: active,
        child: _ItemPress(
          onTap: active ? tap : null,
          states: states,
          color:
              style.pressedColor ??
              colors.onSurface.withValues(
                alpha: AppComponentTokens.subtleOverlayOpacity,
              ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: minHeight),
                child: Align(
                  heightFactor: 1,
                  alignment: switch (verticalAlignment) {
                    CrossAxisAlignment.start => AlignmentDirectional.topStart,
                    CrossAxisAlignment.end => AlignmentDirectional.bottomStart,
                    _ => AlignmentDirectional.centerStart,
                  },
                  child: row,
                ),
              ),
              if (!underLabel)
                horizontal && hasLabel
                    ? columns(const SizedBox.shrink(), message)
                    : message,
            ],
          ),
        ),
      ),
    );
  }
}

AlignmentGeometry _align(TextAlign align) => switch (align) {
  TextAlign.center => Alignment.center,
  TextAlign.left => Alignment.centerLeft,
  TextAlign.right => Alignment.centerRight,
  TextAlign.end => AlignmentDirectional.centerEnd,
  _ => AlignmentDirectional.centerStart,
};

class _FieldMessage extends StatelessWidget {
  const _FieldMessage({
    required this.text,
    required this.error,
    required this.style,
  });
  final String? text;
  final bool error;
  final TextStyle style;
  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: _motion(context, AppMotion.menuEnter),
    reverseDuration: _motion(context, AppMotion.formExit),
    curve: AppMotion.dialogDecelerate,
    alignment: AlignmentDirectional.topStart,
    child: text == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space2),
            child: Semantics(
              liveRegion: error,
              child: Text(text!, style: style),
            ),
          ),
  );
}

class _ItemPress extends StatefulWidget {
  const _ItemPress({
    required this.child,
    required this.color,
    this.onTap,
    this.states,
  });
  final Widget child;
  final Color color;
  final VoidCallback? onTap;
  final WidgetStatesController? states;
  @override
  State<_ItemPress> createState() => _ItemPressState();
}

class _ItemPressState extends State<_ItemPress> {
  bool _pressed = false;
  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null && widget.states == null) return widget.child;
    final pressed = _pressed && widget.onTap != null;
    return AnimatedContainer(
      curve: AppMotion.dialogDecelerate,
      duration: _motion(
        context,
        pressed ? AppMotion.formPress : AppMotion.durationStandard,
      ),
      decoration: BoxDecoration(
        color: pressed ? widget.color : widget.color.withValues(alpha: 0),
        borderRadius: BorderRadius.circular(AppRadius.radiusMd),
      ),
      child: InkWell(
        onTap: widget.onTap,
        statesController: widget.states,
        enableFeedback: widget.states == null,
        canRequestFocus: widget.onTap != null,
        onHighlightChanged: (pressed) {
          if (mounted) setState(() => _pressed = pressed);
        },
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.radiusMd),
        child: widget.child,
      ),
    );
  }
}
