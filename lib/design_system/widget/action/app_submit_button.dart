import 'package:flutter/material.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/action/app_action_tone.dart';

enum AppSubmitButtonSize { regular, compact }

/// 保留提交文案；加载期间禁用重复提交，使用对应 tone 的内容色。
class AppSubmitButton extends StatelessWidget {
  const AppSubmitButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.loading = false,
    this.size = AppSubmitButtonSize.regular,
    this.tone = AppActionTone.primary,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final AppSubmitButtonSize size;
  final AppActionTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final compact = size == AppSubmitButtonSize.compact;
    final (background, foreground) = switch (tone) {
      AppActionTone.primary => (colors.primary, colors.onPrimary),
      AppActionTone.danger => (colors.error, colors.onError),
    };
    final duration = reduceMotion ? Duration.zero : AppMotion.durationFast;
    final text = Text(label, textAlign: TextAlign.center);
    return Semantics(
      liveRegion: loading,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          animationDuration: duration,
          backgroundColor: background,
          foregroundColor: foreground,
          disabledBackgroundColor: loading ? background : null,
          disabledForegroundColor: loading ? foreground : null,
          padding: compact ? const EdgeInsets.all(AppSpacing.space4) : null,
        ),
        child: Flex(
          direction: compact ? Axis.vertical : Axis.horizontal,
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              key: ValueKey(reduceMotion),
              duration: duration,
              switchInCurve: AppMotion.curveDecelerate,
              switchOutCurve: AppMotion.curveDecelerate,
              child: loading
                  ? Padding(
                      padding: compact
                          ? const EdgeInsets.only(bottom: AppSpacing.space4)
                          : const EdgeInsetsDirectional.only(
                              end: AppSpacing.space8,
                            ),
                      child: SizedBox.square(
                        dimension: AppComponentTokens.loadingIndicatorSize,
                        child: CircularProgressIndicator(
                          strokeWidth:
                              AppComponentTokens.loadingIndicatorStrokeWidth,
                          color: foreground,
                          semanticsLabel: '提交中',
                        ),
                      ),
                    )
                  : null,
            ),
            Flexible(
              child: compact
                  ? FittedBox(fit: BoxFit.scaleDown, child: text)
                  : text,
            ),
          ],
        ),
      ),
    );
  }
}
