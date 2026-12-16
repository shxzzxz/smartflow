import 'package:flutter/material.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/token/spacing.dart';

enum AppSubmitButtonTone { primary, danger }

/// 保留提交文案；加载期间禁用重复提交，使用对应 tone 的内容色。
class AppSubmitButton extends StatelessWidget {
  const AppSubmitButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.loading = false,
    this.tone = AppSubmitButtonTone.primary,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final AppSubmitButtonTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final background = tone == AppSubmitButtonTone.danger
        ? colors.error
        : colors.primary;
    final foreground = tone == AppSubmitButtonTone.danger
        ? colors.onError
        : colors.onPrimary;
    return Semantics(
      liveRegion: loading,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          animationDuration: reduceMotion
              ? Duration.zero
              : AppMotion.durationFast,
          backgroundColor: background,
          foregroundColor: foreground,
          disabledBackgroundColor: loading ? background : null,
          disabledForegroundColor: loading ? foreground : null,
          minimumSize: const Size(
            AppSpacing.space32 * 2,
            AppComponentTokens.controlMinHeight,
          ),
        ),
        child: AnimatedSwitcher(
          key: ValueKey(reduceMotion),
          duration: reduceMotion ? Duration.zero : AppMotion.durationFast,
          switchInCurve: AppMotion.curveDecelerate,
          switchOutCurve: AppMotion.curveDecelerate,
          child: loading
              ? Row(
                  key: const ValueKey('loading'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox.square(
                      dimension: AppComponentTokens.loadingIndicatorSize,
                      child: CircularProgressIndicator(
                        strokeWidth:
                            AppComponentTokens.loadingIndicatorStrokeWidth,
                        color: foreground,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.space8),
                    Flexible(child: Text(label)),
                  ],
                )
              : Text(label, key: const ValueKey('ready')),
        ),
      ),
    );
  }
}
