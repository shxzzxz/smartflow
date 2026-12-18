part of 'sf_dialog.dart';

/// 仅点击确认返回 true，取消、遮罩和系统返回均返回 false。
Future<bool> showSfConfirmDialog({
  required BuildContext context,
  required String title,
  Widget? icon,
  String? description,
  Widget? child,
  String confirmLabel = '确定',
  String cancelLabel = '取消',
  SfActionTone confirmTone = SfActionTone.primary,
  SfDialogStyle style = const SfDialogStyle(),
  SfDialogAlignment alignment = SfDialogAlignment.auto,
  bool barrierDismissible = true,
  bool backDismissible = true,
  bool useRootNavigator = true,
}) async {
  final confirmed = await showSfDialog<bool>(
    context: context,
    alignment: alignment,
    barrierDismissible: barrierDismissible,
    backDismissible: backDismissible,
    useRootNavigator: useRootNavigator,
    builder: (context) => SfDialog(
      icon: icon,
      title: title,
      description: description,
      style: style,
      primaryAction: SfDialogAction(
        label: confirmLabel,
        tone: confirmTone,
        onPressed: () => Navigator.pop(context, true),
      ),
      secondaryAction: SfDialogAction(
        label: cancelLabel,
        onPressed: () => Navigator.pop(context, false),
      ),
      child: child,
    ),
  );
  return confirmed == true;
}

/// 确认时回传原始文本（包括空字符串），取消返回 null。
Future<String?> showSfInputDialog({
  required BuildContext context,
  required String title,
  Widget? icon,
  String? description,
  String initialValue = '',
  String? hintText,
  int? maxLength,
  int maxLines = 1,
  bool autofocus = true,
  FormFieldValidator<String>? validator,
  String confirmLabel = '确定',
  String cancelLabel = '取消',
  SfActionTone confirmTone = SfActionTone.primary,
  SfDialogStyle style = const SfDialogStyle(),
  SfDialogAlignment alignment = SfDialogAlignment.auto,
  bool barrierDismissible = true,
  bool backDismissible = true,
  bool useRootNavigator = true,
}) {
  final field = GlobalKey<FormFieldState<String>>();
  return showSfDialog<String>(
    context: context,
    alignment: alignment,
    barrierDismissible: barrierDismissible,
    backDismissible: backDismissible,
    useRootNavigator: useRootNavigator,
    builder: (context) {
      void submit() {
        if (ModalRoute.isCurrentOf(context) != true) return;
        final state = field.currentState!;
        if (state.validate()) Navigator.pop(context, state.value);
      }

      return SfDialog(
        icon: icon,
        title: title,
        description: description,
        style: style,
        primaryAction: SfDialogAction(
          label: confirmLabel,
          tone: confirmTone,
          onPressed: submit,
        ),
        secondaryAction: SfDialogAction(
          label: cancelLabel,
          onPressed: () => Navigator.pop(context),
        ),
        child: TextFormField(
          key: field,
          initialValue: initialValue,
          maxLength: maxLength,
          maxLines: maxLines,
          autofocus: autofocus,
          validator: validator,
          style: context.appTextStyles.inputText,
          decoration: appFormInputDecoration(context, hintText: hintText),
          onFieldSubmitted: maxLines == 1 ? (_) => submit() : null,
        ),
      );
    },
  );
}
