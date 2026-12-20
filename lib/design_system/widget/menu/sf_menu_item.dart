part of 'sf_menu.dart';

@immutable
class SfSelectOption<T> {
  const SfSelectOption({
    required this.value,
    required this.label,
    this.description,
    this.leading,
    this.trailing,
    this.enabled = true,
  });

  final T value;
  final String label;
  final String? description;
  final Widget? leading, trailing;
  final bool enabled;
}

enum _Kind { action, choice, toggle, select, submenu, custom, header, divider }

/// 同一份描述可用于普通菜单、选择菜单的附加操作和二级菜单。
@immutable
class SfMenuItem {
  const SfMenuItem._(
    this._kind, {
    this.label = '',
    this.description,
    this.leading,
    this.trailing,
    this.tone = SfActionTone.neutral,
    this.onPressed,
    this.closeOnActivate = false,
    this.selected = false,
    this.onChanged,
    this.child,
    this.items = const [],
    this._current,
  });

  const SfMenuItem.action({
    required String label,
    required VoidCallback? onPressed,
    String? description,
    Widget? leading,
    Widget? trailing,
    SfActionTone tone = SfActionTone.neutral,
    bool closeOnActivate = true,
  }) : this._(
         _Kind.action,
         label: label,
         description: description,
         leading: leading,
         trailing: trailing,
         tone: tone,
         onPressed: onPressed,
         closeOnActivate: closeOnActivate,
       );

  const SfMenuItem.choice({
    required String label,
    required bool selected,
    required VoidCallback? onPressed,
    String? description,
    Widget? leading,
    Widget? trailing,
    bool closeOnActivate = false,
  }) : this._(
         _Kind.choice,
         label: label,
         description: description,
         leading: leading,
         trailing: trailing,
         selected: selected,
         onPressed: onPressed,
         closeOnActivate: closeOnActivate,
       );

  const SfMenuItem.toggle({
    required String label,
    required bool value,
    required ValueChanged<bool>? onChanged,
    String? description,
    Widget? leading,
  }) : this._(
         _Kind.toggle,
         label: label,
         description: description,
         leading: leading,
         selected: value,
         onChanged: onChanged,
       );

  /// 泛型方法保留每组候选值的类型，同一菜单可混用不同的 T。
  static SfMenuItem select<T>({
    required String label,
    required T value,
    required List<SfSelectOption<T>> options,
    required ValueChanged<T>? onChanged,
    String? description,
    Widget? leading,
  }) => SfMenuItem._(
    _Kind.select,
    label: label,
    description: description,
    leading: leading,
    current:
        options.where((option) => option.value == value).firstOrNull?.label ??
        '请选择',
    items: onChanged == null ? const [] : _choices(options, value, onChanged),
  );

  const SfMenuItem.submenu({
    required String label,
    required List<SfMenuItem> items,
    String? description,
    Widget? leading,
  }) : this._(
         _Kind.submenu,
         label: label,
         items: items,
         description: description,
         leading: leading,
       );

  const SfMenuItem.custom({required Widget child, String label = ''})
    : this._(_Kind.custom, label: label, child: child);

  const SfMenuItem.header({required String label})
    : this._(_Kind.header, label: label);
  const SfMenuItem.divider() : this._(_Kind.divider);

  final _Kind _kind;
  final String label;
  final String? description, _current;
  final Widget? leading, trailing, child;
  final SfActionTone tone;
  final bool selected, closeOnActivate;
  final VoidCallback? onPressed;
  final ValueChanged<bool>? onChanged;
  final List<SfMenuItem> items;

  bool get _branch => _kind == _Kind.select || _kind == _Kind.submenu;
  bool get _enabled =>
      onPressed != null || onChanged != null || items.isNotEmpty;
}

List<SfMenuItem> _choices<T>(
  List<SfSelectOption<T>> options,
  T value,
  ValueChanged<T>? onChanged,
) => [
  for (final option in options)
    SfMenuItem.choice(
      label: option.label,
      description: option.description,
      leading: option.leading,
      trailing: option.trailing,
      selected: option.value == value,
      closeOnActivate: true,
      onPressed: !option.enabled || onChanged == null
          ? null
          : () {
              if (option.value != value) onChanged(option.value);
            },
    ),
];
