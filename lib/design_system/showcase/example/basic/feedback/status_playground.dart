import 'package:smartflow/design_system/showcase/framework/showcase_playground.dart';
import 'package:flutter/material.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_badge.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_banner.dart';
import 'package:smartflow/design_system/showcase/framework/showcase_controls.dart';

class StatusPlayground extends StatefulWidget {
  const StatusPlayground({required this.kind, super.key});
  final String kind;
  @override
  State<StatusPlayground> createState() => _StatusPlaygroundState();
}

class _StatusPlaygroundState extends State<StatusPlayground> {
  var _tone = AppStatusTone.info;
  var _size = AppStatusBadgeSize.detail;
  var _longLabel = false;
  @override
  Widget build(BuildContext context) {
    final label = _longLabel ? '这是一条较长的状态说明，用于检查窄屏和大字号下的表现' : '状态说明';
    return ShowcasePlayground(
      onReset: () => setState(() {
        _tone = AppStatusTone.info;
        _size = AppStatusBadgeSize.detail;
        _longLabel = false;
      }),
      preview: widget.kind == 'statusBadge'
          ? Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppStatusBadge(
                key: const ValueKey('playground-status'),
                presentation: AppStatusBadgePresentation(
                  label: label,
                  tone: _tone,
                ),
                size: _size,
              ),
            )
          : AppStatusBanner(
              key: const ValueKey('playground-status'),
              message: label,
              tone: _tone,
            ),
      controls: [
        ShowcaseChoice<AppStatusTone>(
          label: '语义',
          property: 'tone',
          value: _tone,
          options: {
            for (final value in AppStatusTone.values) value: value.name,
          },
          onChanged: (value) => setState(() => _tone = value),
        ),
        if (widget.kind == 'statusBadge')
          ShowcaseChoice<AppStatusBadgeSize>(
            label: '尺寸',
            property: 'size',
            value: _size,
            options: {
              for (final value in AppStatusBadgeSize.values) value: value.name,
            },
            onChanged: (value) => setState(() => _size = value),
          ),
        ShowcaseToggle(
          label: '长文案',
          property: widget.kind == 'statusBadge' ? 'label' : 'message',
          value: _longLabel,
          onChanged: (value) => setState(() => _longLabel = value),
        ),
      ],
    );
  }
}
