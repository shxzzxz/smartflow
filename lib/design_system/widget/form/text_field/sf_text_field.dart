part of '../sf_form.dart';

class SfTextField extends FormField<String> {
  SfTextField({
    super.key,
    this.label,
    this.controller,
    String? initialValue,
    this.hintText,
    this.prefix,
    this.suffix,
    this.variant = SfFieldVariant.auto,
    this.size = SfFieldSize.medium,
    this.style = const SfFieldStyle(),
    this.layout,
    this.labelWidth,
    this.labelAlign,
    this.contentAlignment,
    this.verticalAlignment,
    this.minHeight,
    this.supportingPlacement = SfSupportingPlacement.content,
    this.leading,
    this.trailing,
    this.requiredIndicator = false,
    this.supportingText,
    String? errorText,
    super.enabled,
    super.validator,
    super.autovalidateMode,
    super.onSaved,
    this.inputFormatters,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.onTap,
    this.readOnly = false,
    this.autofocus = false,
    this.focusNode,
    this.showCursor,
    this.maxLength,
    this.showCounter,
    this.clearButtonMode = SfClearButtonMode.focused,
    this.scrollPhysics,
    this.keyboardType,
    this.minLines,
    this.maxLines = 1,
  }) : _integer = false,
       _password = false,
       assert(minLines == null || minLines > 0),
       assert(maxLines == null || maxLines >= (minLines ?? 1)),
       assert(controller == null || initialValue == null),
       assert(maxLength == null || maxLength > 0),
       super(
         initialValue: controller?.text ?? initialValue ?? '',
         builder: _buildField,
         forceErrorText: errorText,
       );

  SfTextField.integer({
    super.key,
    this.label,
    this.controller,
    String? initialValue,
    this.hintText,
    this.prefix,
    this.suffix,
    this.variant = SfFieldVariant.auto,
    this.size = SfFieldSize.medium,
    this.style = const SfFieldStyle(),
    this.layout,
    this.labelWidth,
    this.labelAlign,
    this.contentAlignment,
    this.verticalAlignment,
    this.minHeight,
    this.supportingPlacement = SfSupportingPlacement.content,
    this.leading,
    this.trailing,
    this.requiredIndicator = false,
    this.supportingText,
    String? errorText,
    super.enabled,
    super.validator,
    super.autovalidateMode,
    super.onSaved,
    this.inputFormatters,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.onTap,
    this.readOnly = false,
    this.autofocus = false,
    this.focusNode,
    this.showCursor,
    this.maxLength,
    this.showCounter,
    this.clearButtonMode = SfClearButtonMode.focused,
    this.scrollPhysics,
  }) : _integer = true,
       _password = false,
       keyboardType = TextInputType.number,
       minLines = null,
       maxLines = 1,
       assert(controller == null || initialValue == null),
       assert(maxLength == null || maxLength > 0),
       super(
         initialValue: controller?.text ?? initialValue ?? '',
         builder: _buildField,
         forceErrorText: errorText,
       );

  SfTextField.password({
    super.key,
    this.label,
    this.controller,
    String? initialValue,
    this.hintText,
    this.prefix,
    this.suffix,
    this.variant = SfFieldVariant.auto,
    this.size = SfFieldSize.medium,
    this.style = const SfFieldStyle(),
    this.layout,
    this.labelWidth,
    this.labelAlign,
    this.contentAlignment,
    this.verticalAlignment,
    this.minHeight,
    this.supportingPlacement = SfSupportingPlacement.content,
    this.leading,
    this.trailing,
    this.requiredIndicator = false,
    this.supportingText,
    String? errorText,
    super.enabled,
    super.validator,
    super.autovalidateMode,
    super.onSaved,
    this.inputFormatters,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.onTap,
    this.readOnly = false,
    this.autofocus = false,
    this.focusNode,
    this.showCursor,
    this.maxLength,
    this.showCounter,
    this.clearButtonMode = SfClearButtonMode.focused,
    this.scrollPhysics,
  }) : _integer = false,
       _password = true,
       keyboardType = TextInputType.visiblePassword,
       minLines = null,
       maxLines = 1,
       assert(controller == null || initialValue == null),
       assert(maxLength == null || maxLength > 0),
       super(
         initialValue: controller?.text ?? initialValue ?? '',
         builder: _buildField,
         forceErrorText: errorText,
       );

  final String? label, hintText, supportingText;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final Widget? prefix, suffix, leading, trailing;
  final SfFieldVariant variant;
  final SfFieldSize size;
  final SfFieldStyle style;
  final SfFormLayout? layout;
  final double? labelWidth, minHeight;
  final TextAlign? labelAlign, contentAlignment;
  final CrossAxisAlignment? verticalAlignment;
  final SfSupportingPlacement supportingPlacement;
  final bool requiredIndicator, readOnly, autofocus, _integer, _password;
  final bool? showCursor, showCounter;
  final int? minLines, maxLines, maxLength;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged, onSubmitted;
  final VoidCallback? onClear, onTap;
  final SfClearButtonMode clearButtonMode;
  final ScrollPhysics? scrollPhysics;

  static Widget _buildField(FormFieldState<String> field) =>
      (field as _TextFieldState)._buildInput();
  @override
  FormFieldState<String> createState() => _TextFieldState();
}

class _TextFieldState extends FormFieldState<String>
    with _EditingState<FormField<String>> {
  @override
  SfTextField get widget => super.widget as SfTextField;
  @override
  TextEditingController? get externalController => widget.controller;
  @override
  FocusNode? get externalFocus => widget.focusNode;
  @override
  String get initialText => widget.initialValue ?? '';
  late String _resetText;
  bool _revealed = false;

  @override
  void initState() {
    super.initState();
    _resetText = controller.text;
  }

  @override
  void didUpdateWidget(covariant SfTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) _resetText = controller.text;
    if (oldWidget._password != widget._password) _revealed = false;
  }

  @override
  void syncValue(String text) => setValue(text);

  @override
  void reset() {
    super.reset();
    _revealed = false;
    setValue(_resetText);
    syncTextControllerText(controller, _resetText);
  }

  void _change(String text) {
    didChange(text);
    widget.onChanged?.call(text);
  }

  void _clear() {
    focus.requestFocus();
    controller.clear();
    _change('');
    widget.onClear?.call();
  }

  Widget _buildInput() {
    final scope = _FormScope.of(context);
    final enabled = widget.enabled && (scope?.enabled ?? true);
    final focused = enabled && focus.hasFocus;
    final multiline = widget.maxLines != 1;
    final variant = _resolveVariant(
      context,
      widget.variant,
      widget.label,
      widget.layout,
    );
    final style = widget.style;
    final textStyle = context.appTextStyles.formValue
        .copyWith(fontSize: widget.size.fontSize)
        .merge(style.textStyle);
    final alignment =
        widget.contentAlignment ??
        scope?.section?.contentAlignment ??
        TextAlign.start;
    final count = widget.showCounter ?? widget.maxLength != null;
    final clear = _showClear(
      widget.clearButtonMode,
      focused,
      enabled && !widget.readOnly,
      controller.text,
    );
    final input = TextField(
      controller: controller,
      focusNode: focus,
      decoration: _decoration(
        context,
        textStyle,
        widget.hintText,
        style.hintStyle,
      ),
      style: textStyle,
      textAlign: alignment,
      textAlignVertical: multiline
          ? TextAlignVertical.top
          : TextAlignVertical.center,
      minLines: widget.minLines,
      maxLines: widget.maxLines,
      keyboardType:
          widget.keyboardType ??
          (multiline ? TextInputType.multiline : TextInputType.text),
      inputFormatters: [
        if (widget._integer) FilteringTextInputFormatter.digitsOnly,
        ...?widget.inputFormatters,
        if (widget.maxLength != null)
          LengthLimitingTextInputFormatter(widget.maxLength),
      ],
      textInputAction: widget.textInputAction,
      enabled: enabled,
      readOnly: widget.readOnly,
      autofocus: widget.autofocus,
      showCursor: widget.showCursor,
      obscureText: widget._password && !_revealed,
      autocorrect: !widget._password,
      enableSuggestions: !widget._password,
      scrollPhysics: widget.scrollPhysics,
      onTap: widget.onTap,
      onChanged: _change,
      onSubmitted: widget.onSubmitted,
    );
    final surface = _FieldSurface(
      variant: variant,
      size: widget.size,
      style: style,
      focused: focused,
      error: hasError,
      multiline: multiline,
      onTap: enabled ? () => focusInput(widget.onTap) : null,
      child: Row(
        crossAxisAlignment: multiline
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          if (widget.prefix != null) ...[
            widget.prefix!,
            const SizedBox(width: AppSpacing.space6),
          ],
          Expanded(
            child: Semantics(label: widget.label, child: input),
          ),
          _FieldAction(
            visible: clear,
            tooltip: '清空${widget.label ?? '输入'}',
            onPressed: _clear,
          ),
          if (widget._password)
            _FieldAction(
              tooltip: _revealed ? '隐藏密码' : '显示密码',
              icon: RemixIcons.eye_off_line,
              selectedIcon: RemixIcons.eye_line,
              selected: _revealed,
              onPressed: enabled
                  ? () => setState(() => _revealed = !_revealed)
                  : null,
            ),
          ?widget.suffix,
        ],
      ),
    );
    final length = count ? controller.text.characters.length : 0;
    return SfFormItem(
      label: widget.label ?? '',
      layout: widget.layout,
      labelWidth: widget.labelWidth,
      labelAlign: widget.labelAlign,
      contentAlignment: alignment,
      leading: widget.leading,
      trailing: widget.trailing,
      minHeight:
          widget.minHeight ??
          (widget.label == null ? 0 : AppFormTokens.rowMinHeight),
      verticalAlignment:
          widget.verticalAlignment ??
          (multiline ? CrossAxisAlignment.start : CrossAxisAlignment.center),
      requiredIndicator: widget.requiredIndicator,
      supportingPlacement: widget.supportingPlacement,
      supportingText: widget.supportingText,
      errorText: errorText,
      enabled: enabled,
      focused: focused,
      style: SfFormItemStyle(activeColor: style.activeColor),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          surface,
          if (count)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.space4),
              child: Text(
                widget.maxLength == null
                    ? '$length'
                    : '$length/${widget.maxLength}',
                textAlign: TextAlign.end,
                style: context.appTextStyles.formSupporting,
              ),
            ),
        ],
      ),
    );
  }
}
