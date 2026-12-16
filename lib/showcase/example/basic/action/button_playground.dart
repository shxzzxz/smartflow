import 'package:smartflow/showcase/framework/showcase_playground.dart';
import 'package:flutter/material.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/action/app_action_tone.dart';
import 'package:smartflow/design_system/widget/action/app_inline_action_button.dart';
import 'package:smartflow/design_system/widget/action/app_submit_button.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';

class ButtonPlayground extends StatefulWidget {
  const ButtonPlayground({required this.kind, super.key});
  final String kind;
  @override
  State<ButtonPlayground> createState() => _ButtonPlaygroundState();
}

class _ButtonPlaygroundState extends State<ButtonPlayground> {
  var _disabled = false;
  var _loading = false;
  var _danger = false;
  var _longLabel = false;
  var _variant = 'filled';
  var _size = AppSubmitButtonSize.regular;
  var _actions = 0;
  @override
  Widget build(BuildContext context) {
    final label = _longLabel ? '确认并继续下一步操作' : '执行操作';
    final tone = _danger ? AppActionTone.danger : AppActionTone.primary;
    final VoidCallback? action = _disabled
        ? null
        : () => setState(() => _actions++);
    final Widget button = switch (widget.kind) {
      'submitButton' => AppSubmitButton(
        key: const ValueKey('playground-button'),
        label: label,
        onPressed: action,
        loading: _loading,
        tone: tone,
        size: _size,
      ),
      'inlineActionButton' => AppInlineActionButton(
        key: const ValueKey('playground-button'),
        icon: Icons.refresh_rounded,
        tone: tone,
        label: label,
        onPressed: action,
      ),
      _ => switch (_variant) {
        'outlined' => OutlinedButton(onPressed: action, child: Text(label)),
        'text' => TextButton(onPressed: action, child: Text(label)),
        'icon' => Center(
          child: IconButton(
            onPressed: action,
            tooltip: label,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ),
        _ => FilledButton(onPressed: action, child: Text(label)),
      },
    };
    return ShowcasePlayground(
      onReset: () => setState(() {
        _disabled = false;
        _loading = false;
        _danger = false;
        _longLabel = false;
        _variant = 'filled';
        _size = AppSubmitButtonSize.regular;
        _actions = 0;
      }),
      preview: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space8,
        children: [button, Text('已触发 $_actions 次')],
      ),
      controls: [
        if (widget.kind == 'buttons')
          ShowcaseChoice<String>(
            label: '按钮类型',
            value: _variant,
            options: const {
              'filled': '填充',
              'outlined': '描边',
              'text': '文字',
              'icon': '图标',
            },
            onChanged: (value) => setState(() => _variant = value),
          ),
        if (widget.kind == 'submitButton')
          ShowcaseChoice<AppSubmitButtonSize>(
            label: '尺寸',
            property: 'size',
            value: _size,
            options: const {
              AppSubmitButtonSize.regular: '常规',
              AppSubmitButtonSize.compact: '紧凑',
            },
            onChanged: (value) => setState(() => _size = value),
          ),
        ShowcaseToggle(
          key: const ValueKey('playground-disabled'),
          label: '禁用',
          property: 'onPressed',
          value: _disabled,
          onChanged: (value) => setState(() => _disabled = value),
        ),
        if (widget.kind == 'submitButton')
          ShowcaseToggle(
            key: const ValueKey('playground-loading'),
            label: '加载',
            property: 'loading',
            value: _loading,
            onChanged: (value) => setState(() => _loading = value),
          ),
        if (widget.kind != 'buttons')
          ShowcaseToggle(
            label: '危险操作',
            property: 'tone',
            value: _danger,
            onChanged: (value) => setState(() => _danger = value),
          ),
        ShowcaseToggle(
          label: '长文案',
          property: switch (widget.kind) {
            'buttons' when _variant == 'icon' => 'tooltip',
            'buttons' => 'child',
            _ => 'label',
          },
          value: _longLabel,
          onChanged: (value) => setState(() => _longLabel = value),
        ),
      ],
    );
  }
}
