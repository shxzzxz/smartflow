part of '../sf_form.dart';

enum SfSearchShape { pill, rounded }

enum SfCancelButtonMode { never, focused, always }

class SfSearchField extends StatefulWidget {
  const SfSearchField({
    super.key,
    this.controller,
    this.initialValue,
    this.focusNode,
    this.autofocus = false,
    this.enabled = true,
    this.readOnly = false,
    this.hintText = '搜索',
    this.variant = SfFieldVariant.filled,
    this.shape = SfSearchShape.pill,
    this.size = SfFieldSize.medium,
    this.style = const SfFieldStyle(),
    this.centered = false,
    this.expandOnFocus = true,
    this.clearButtonMode = SfClearButtonMode.always,
    this.cancelButtonMode = SfCancelButtonMode.never,
    this.cancelLabel = '取消',
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.onCancel,
    this.onTap,
    this.onTapOutside,
  }) : assert(controller == null || initialValue == null);

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? initialValue;
  final String hintText, cancelLabel;
  final bool enabled, readOnly, autofocus, centered, expandOnFocus;
  final SfFieldVariant variant;
  final SfSearchShape shape;
  final SfFieldSize size;
  final SfFieldStyle style;
  final SfClearButtonMode clearButtonMode;
  final SfCancelButtonMode cancelButtonMode;
  final ValueChanged<String>? onChanged, onSubmitted;
  final VoidCallback? onClear, onCancel, onTap;
  final TapRegionCallback? onTapOutside;

  @override
  State<SfSearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SfSearchField>
    with _EditingState<SfSearchField> {
  @override
  TextEditingController? get externalController => widget.controller;
  @override
  FocusNode? get externalFocus => widget.focusNode;
  @override
  String get initialText => widget.initialValue ?? '';

  void _clear() {
    focus.requestFocus();
    controller.clear();
    widget.onChanged?.call('');
    widget.onClear?.call();
  }

  void _cancel() {
    focus.unfocus();
    if (!widget.readOnly && controller.text.isNotEmpty) {
      controller.clear();
      widget.onChanged?.call('');
    }
    widget.onCancel?.call();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled && (_FormScope.of(context)?.enabled ?? true);
    final focused = enabled && focus.hasFocus;
    final empty = controller.text.isEmpty;
    final duration = _motion(
      context,
      focused ? AppMotion.searchExpand : AppMotion.menuEnter,
    );
    final cancel =
        widget.cancelButtonMode == SfCancelButtonMode.always ||
        (widget.cancelButtonMode == SfCancelButtonMode.focused && focused);
    final centered = widget.centered && empty && !focused;
    final colors = Theme.of(context).colorScheme;
    final size = widget.size;
    final textStyle = context.appTextStyles.formValue
        .copyWith(fontSize: size.fontSize)
        .merge(widget.style.textStyle);
    final hintStyle = textStyle
        .copyWith(color: colors.onSurfaceVariant)
        .merge(widget.style.hintStyle);
    final clear = _showClear(
      widget.clearButtonMode,
      focused,
      enabled && !widget.readOnly,
      controller.text,
    );
    return _FormInteraction(
      enabled: enabled,
      child: TextFieldTapRegion(
        child: Row(
          children: [
            Expanded(
              child: AnimatedPadding(
                duration: duration,
                curve: AppMotion.dialogDecelerate,
                padding: EdgeInsets.symmetric(
                  horizontal: widget.expandOnFocus && !focused
                      ? AppSpacing.space4
                      : 0,
                ),
                child: _FieldSurface(
                  variant: widget.variant,
                  size: size,
                  style: widget.style,
                  focused: focused,
                  pill: widget.shape == SfSearchShape.pill,
                  onTap: enabled ? () => focusInput(widget.onTap) : null,
                  child: Stack(
                    alignment: AlignmentDirectional.centerStart,
                    children: [
                      Row(
                        children: [
                          const SizedBox(width: AppSpacing.space28),
                          Expanded(
                            child: Semantics(
                              label: widget.hintText,
                              child: TextField(
                                controller: controller,
                                focusNode: focus,
                                enabled: enabled,
                                readOnly: widget.readOnly,
                                autofocus: widget.autofocus,
                                style: textStyle,
                                decoration: _decoration(
                                  context,
                                  textStyle,
                                  null,
                                  null,
                                ),
                                textInputAction: TextInputAction.search,
                                onChanged: widget.onChanged,
                                onSubmitted: widget.onSubmitted,
                                onTap: widget.onTap,
                                onTapOutside: widget.onTapOutside,
                              ),
                            ),
                          ),
                          _FieldAction(
                            visible: clear,
                            tooltip: '清除搜索',
                            onPressed: _clear,
                          ),
                        ],
                      ),
                      IgnorePointer(
                        child: ExcludeSemantics(
                          child: AnimatedAlign(
                            duration: duration,
                            curve: AppMotion.dialogDecelerate,
                            heightFactor: 1,
                            alignment: centered
                                ? AlignmentDirectional.center
                                : AlignmentDirectional.centerStart,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  RemixIcons.search_line,
                                  size: AppSpacing.space20,
                                  color: focused
                                      ? widget.style.activeColor ??
                                            colors.primary
                                      : colors.onSurfaceVariant,
                                ),
                                if (empty) ...[
                                  const SizedBox(width: AppSpacing.space8),
                                  Flexible(
                                    child: Text(
                                      widget.hintText,
                                      style: hintStyle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (widget.cancelButtonMode != SfCancelButtonMode.never)
              TweenAnimationBuilder<double>(
                tween: Tween(end: cancel ? 1 : 0),
                duration: duration,
                curve: AppMotion.dialogDecelerate,
                builder: (context, progress, child) => progress == 0
                    ? const SizedBox.shrink()
                    : ClipRect(
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          widthFactor: progress,
                          child: Opacity(
                            opacity: progress,
                            child: ExcludeFocus(
                              excluding: !cancel,
                              child: ExcludeSemantics(
                                excluding: !cancel,
                                child: child,
                              ),
                            ),
                          ),
                        ),
                      ),
                child: SfButton(
                  label: widget.cancelLabel,
                  style: SfButtonDefaults.inline,
                  onPressed: enabled && cancel ? _cancel : null,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
