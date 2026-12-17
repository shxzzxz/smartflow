import 'package:flutter/material.dart';
import 'package:smartflow/application/shared/app_appearance_settings.dart';
import 'package:smartflow/feature/shared/theme/finance_theme.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';
import 'package:smartflow/design_system/theme/app_theme_extension.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/layout/app_list_section.dart';
import 'package:smartflow/design_system/widget/layout/app_section_header.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';

/// 空覆盖值跟随应用；环境只在当前预览会话生效。
@immutable
class ShowcaseEnvironment {
  const ShowcaseEnvironment({
    this.mode = ThemeMode.system,
    this.primaryColor,
    this.textScale,
    this.reduceMotion = false,
    this.showPropertyNames = false,
  });
  final ThemeMode mode;
  final Color? primaryColor;
  final double? textScale;
  final bool reduceMotion;
  final bool showPropertyNames;

  ThemeData resolveTheme(ThemeData inherited, AppAppearanceSettings settings) {
    if (mode == ThemeMode.system && primaryColor == null) return inherited;
    final brightness = switch (mode) {
      ThemeMode.system => inherited.brightness,
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
    };
    final appearance = settings.copyWith(
      primaryColor: (primaryColor ?? inherited.colorScheme.primary).toARGB32(),
    );
    return brightness == Brightness.dark
        ? SmartFlowTheme.dark(appearance: appearance)
        : SmartFlowTheme.light(appearance: appearance);
  }

  MediaQueryData resolveMedia(MediaQueryData inherited) => inherited.copyWith(
    textScaler: textScale == null ? null : TextScaler.linear(textScale!),
    disableAnimations: reduceMotion || inherited.disableAnimations,
  );
}

class ShowcaseEnvironmentControls extends StatefulWidget {
  const ShowcaseEnvironmentControls({
    required this.environment,
    required this.onChanged,
    required this.appTheme,
    required this.appearance,
    required this.appMedia,
    super.key,
  });
  final ShowcaseEnvironment environment;
  final ValueChanged<ShowcaseEnvironment> onChanged;
  final ThemeData appTheme;
  final AppAppearanceSettings appearance;
  final MediaQueryData appMedia;
  @override
  State<ShowcaseEnvironmentControls> createState() =>
      _ShowcaseEnvironmentControlsState();
}

class _ShowcaseEnvironmentControlsState
    extends State<ShowcaseEnvironmentControls> {
  late var _environment = widget.environment;
  void _change(ShowcaseEnvironment value) {
    setState(() => _environment = value);
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeExtension.light();
    final colorOptions = <String, Color?>{
      '跟随应用': null,
      '蓝色': colors.info,
      '绿色': colors.success,
      '紫色': FinanceTheme.light().equity,
    };
    return Theme(
      data: _environment.resolveTheme(widget.appTheme, widget.appearance),
      child: ShowcaseMediaQuery(
        data: _environment.resolveMedia(widget.appMedia),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.space16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.space16,
              children: [
                AppSectionHeader(
                  title: '预览环境',
                  subtitle: '仅影响组件预览',
                  trailing: TextButton(
                    onPressed: () => _change(const ShowcaseEnvironment()),
                    child: const Text('恢复默认'),
                  ),
                ),
                AppListSection(
                  children: [
                    ShowcaseChoice<ThemeMode>(
                      controlKey: const ValueKey('showcase-theme-mode'),
                      label: '明暗模式',
                      value: _environment.mode,
                      options: const {
                        ThemeMode.system: '跟随应用',
                        ThemeMode.light: '亮色',
                        ThemeMode.dark: '暗色',
                      },
                      onChanged: (mode) => _change(
                        ShowcaseEnvironment(
                          mode: mode,
                          showPropertyNames: _environment.showPropertyNames,
                          primaryColor: _environment.primaryColor,
                          textScale: _environment.textScale,
                          reduceMotion: _environment.reduceMotion,
                        ),
                      ),
                    ),
                    ShowcaseChoice<String>(
                      controlKey: const ValueKey('showcase-primary-color'),
                      label: '主题色',
                      value: colorOptions.entries
                          .firstWhere(
                            (entry) => entry.value == _environment.primaryColor,
                            orElse: () => colorOptions.entries.first,
                          )
                          .key,
                      options: {for (final key in colorOptions.keys) key: key},
                      onChanged: (key) => _change(
                        ShowcaseEnvironment(
                          mode: _environment.mode,
                          primaryColor: colorOptions[key],
                          showPropertyNames: _environment.showPropertyNames,
                          textScale: _environment.textScale,
                          reduceMotion: _environment.reduceMotion,
                        ),
                      ),
                    ),
                    ShowcaseChoice<double>(
                      controlKey: const ValueKey('showcase-text-scale'),
                      label: '文字缩放',
                      value: _environment.textScale ?? 0,
                      options: {0: '跟随应用', 1: '1.0×', 1.5: '1.5×', 2: '2.0×'},
                      onChanged: (scale) => _change(
                        ShowcaseEnvironment(
                          mode: _environment.mode,
                          primaryColor: _environment.primaryColor,
                          textScale: scale == 0 ? null : scale,
                          showPropertyNames: _environment.showPropertyNames,
                          reduceMotion: _environment.reduceMotion,
                        ),
                      ),
                    ),
                    ShowcaseChoice<bool>(
                      controlKey: const ValueKey('showcase-reduce-motion'),
                      label: '动效',
                      value: _environment.reduceMotion,
                      options: const {false: '跟随系统', true: '减少动画'},
                      onChanged: (reduceMotion) => _change(
                        ShowcaseEnvironment(
                          mode: _environment.mode,
                          primaryColor: _environment.primaryColor,
                          textScale: _environment.textScale,
                          reduceMotion: reduceMotion,
                          showPropertyNames: _environment.showPropertyNames,
                        ),
                      ),
                    ),
                    ShowcaseToggle(
                      label: '显示属性名',
                      value: _environment.showPropertyNames,
                      onChanged: (visible) => _change(
                        ShowcaseEnvironment(
                          mode: _environment.mode,
                          primaryColor: _environment.primaryColor,
                          textScale: _environment.textScale,
                          reduceMotion: _environment.reduceMotion,
                          showPropertyNames: visible,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 随 Theme 一起被弹层捕获，让根 Navigator 的对话框保留预览文字缩放和动效设置。
class ShowcaseMediaQuery extends InheritedTheme {
  ShowcaseMediaQuery({required this.data, required Widget child, super.key})
    : super(
        child: MediaQuery(data: data, child: child),
      );
  final MediaQueryData data;
  @override
  Widget wrap(BuildContext context, Widget child) =>
      ShowcaseMediaQuery(data: data, child: child);
  @override
  bool updateShouldNotify(ShowcaseMediaQuery oldWidget) =>
      data != oldWidget.data;
}
