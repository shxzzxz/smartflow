part of '../sf_form.dart';

/// 只有显式调用 select 才提交。关闭弹层不调用，select(null) 表示主动选择空值。
typedef SfFieldPicker<T> = void Function(ValueChanged<T?> select);

class SfSelectField<T> extends StatelessWidget {
  const SfSelectField.menu({
    super.key,
    this.label,
    this.placeholder = '请选择',
    this.variant = SfFieldVariant.auto,
    this.size = SfFieldSize.medium,
    this.style = const SfFieldStyle(),
    this.layout,
    this.labelWidth,
    this.labelAlign,
    this.contentAlignment,
    this.verticalAlignment = CrossAxisAlignment.center,
    this.minHeight,
    this.leading,
    this.trailing,
    this.requiredIndicator = false,
    this.supportingText,
    this.supportingPlacement = SfSupportingPlacement.content,
    this.errorText,
    this.enabled = true,
    this.validator,
    this.autovalidateMode = AutovalidateMode.disabled,
    this.onSaved,
    this.showIndicator = true,
    this.clearable = false,
    this.onClear,
    required T this.value,
    required List<SfSelectOption<T>> this.options,
    ValueChanged<T>? onChanged,
    this.tooltip,
    this.menuAlignment = SfMenuAlignment.end,
    this.matchTriggerWidth = false,
  }) : _menuChanged = onChanged,
       _pickerChanged = null,
       valueText = null,
       onPick = null;

  const SfSelectField.picker({
    super.key,
    this.label,
    this.placeholder = '请选择',
    this.variant = SfFieldVariant.auto,
    this.size = SfFieldSize.medium,
    this.style = const SfFieldStyle(),
    this.layout,
    this.labelWidth,
    this.labelAlign,
    this.contentAlignment,
    this.verticalAlignment = CrossAxisAlignment.center,
    this.minHeight,
    this.leading,
    this.trailing,
    this.requiredIndicator = false,
    this.supportingText,
    this.supportingPlacement = SfSupportingPlacement.content,
    this.errorText,
    this.enabled = true,
    this.validator,
    this.autovalidateMode = AutovalidateMode.disabled,
    this.onSaved,
    this.showIndicator = true,
    this.clearable = false,
    this.onClear,
    required this.value,
    this.valueText,
    this.onPick,
    ValueChanged<T?>? onChanged,
  }) : _pickerChanged = onChanged,
       _menuChanged = null,
       options = null,
       tooltip = null,
       menuAlignment = SfMenuAlignment.auto,
       matchTriggerWidth = false;

  final T? value;
  final String? label, valueText, tooltip, supportingText, errorText;
  final String placeholder;
  final List<SfSelectOption<T>>? options;
  final ValueChanged<T>? _menuChanged;
  final ValueChanged<T?>? _pickerChanged;
  final SfFieldPicker<T>? onPick;
  final VoidCallback? onClear;
  final SfMenuAlignment menuAlignment;
  final bool matchTriggerWidth,
      showIndicator,
      clearable,
      enabled,
      requiredIndicator;
  final SfFieldVariant variant;
  final SfFieldSize size;
  final SfFieldStyle style;
  final SfFormLayout? layout;
  final SfSupportingPlacement supportingPlacement;
  final double? labelWidth, minHeight;
  final TextAlign? labelAlign, contentAlignment;
  final CrossAxisAlignment verticalAlignment;
  final Widget? leading, trailing;
  final FormFieldValidator<T>? validator;
  final FormFieldSetter<T>? onSaved;
  final AutovalidateMode autovalidateMode;

  void _changed(T? next) {
    if (next is T) _menuChanged?.call(next);
    _pickerChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final menu = options != null;
    final active =
        enabled &&
        (_FormScope.of(context)?.enabled ?? true) &&
        (!menu || _menuChanged != null);
    return SfControlledFormField<T>(
      value: value,
      enabled: active,
      validator: validator,
      onSaved: onSaved,
      forceErrorText: errorText,
      autovalidateMode: autovalidateMode,
      onChanged: _changed,
      builder: (context, current, error, change) {
        Widget trigger(String? selected, bool open, VoidCallback? tap) {
          final colors = Theme.of(context).colorScheme;
          final alignment =
              contentAlignment ??
              _FormScope.of(context)?.section?.contentAlignment ??
              (menu ? TextAlign.end : TextAlign.start);
          final variant = _resolveVariant(context, this.variant, label, layout);
          final text = selected ?? placeholder;
          final canClear =
              active &&
              clearable &&
              current != null &&
              (!menu || null is T || onClear != null);
          return SfFormItem(
            label: label ?? '',
            enabled: active,
            onTap: tap,
            focused: open,
            layout: layout,
            labelWidth: labelWidth,
            labelAlign: labelAlign,
            contentAlignment: alignment,
            verticalAlignment: verticalAlignment,
            minHeight:
                minHeight ?? (label == null ? 0 : AppFormTokens.rowMinHeight),
            leading: leading,
            trailing: trailing,
            requiredIndicator: requiredIndicator,
            supportingPlacement: supportingPlacement,
            supportingText: supportingText,
            errorText: error,
            style: SfFormItemStyle(activeColor: style.activeColor),
            child: _FieldSurface(
              variant: variant,
              size: size,
              style: style,
              focused: open,
              error: error != null,
              child: Row(
                children: [
                  Expanded(
                    child: AnimatedSwitcher(
                      layoutBuilder: (current, previous) =>
                          current ?? const SizedBox.shrink(),
                      duration: _motion(context, AppMotion.durationStandard),
                      switchInCurve: AppMotion.dialogDecelerate,
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween(
                            begin: const Offset(0, .14),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      ),
                      child: SizedBox(
                        key: ValueKey(text),
                        width: double.infinity,
                        child: Text(
                          text,
                          textAlign: alignment,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.appTextStyles.formValue
                              .copyWith(fontSize: size.fontSize)
                              .merge(style.textStyle)
                              .copyWith(
                                color: selected == null
                                    ? colors.onSurfaceVariant
                                    : null,
                              )
                              .merge(selected == null ? style.hintStyle : null),
                        ),
                      ),
                    ),
                  ),
                  if (canClear)
                    _FieldAction(
                      tooltip: '清空选择',
                      onPressed: () {
                        change(null);
                        onClear?.call();
                      },
                    ),
                  if (showIndicator) ...[
                    const SizedBox(width: AppSpacing.space6),
                    AnimatedRotation(
                      turns: open ? .5 : 0,
                      duration: _motion(context, AppMotion.durationStandard),
                      curve: AppMotion.dialogDecelerate,
                      child: Icon(
                        menu
                            ? RemixIcons.arrow_down_s_line
                            : RemixIcons.arrow_right_s_line,
                        size: AppSpacing.space20,
                        color: open
                            ? style.activeColor ?? colors.primary
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }

        if (!menu) {
          final pick = onPick;
          return trigger(
            current == null ? null : valueText ?? '$current',
            false,
            active && pick != null ? () => pick(change) : null,
          );
        }
        return SfSelectMenu<T?>.custom(
          value: current,
          options: options!,
          enabled: active,
          onChanged: active ? change : null,
          tooltip: tooltip ?? (label == null ? placeholder : '选择$label'),
          alignment: menuAlignment,
          matchTriggerWidth: matchTriggerWidth,
          triggerBuilder: (context, selected, open, tap) =>
              trigger(selected?.label, open, tap),
        );
      },
    );
  }
}
