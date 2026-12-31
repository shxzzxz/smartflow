part of 'sf_cartesian_chart.dart';

/// 使用根导航器展示横屏内容，布局按旋转后的实际可用宽高重新计算。
Future<void> showSfChartFullscreen(
  BuildContext context, {
  required WidgetBuilder builder,
  Set<Object> initiallyHiddenSeries = const {},
}) async {
  final themes = InheritedTheme.capture(
    from: context,
    to: Navigator.of(context, rootNavigator: true).context,
  );
  await Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => themes.wrap(
        _FullscreenChart(
          builder: builder,
          initiallyHiddenSeries: initiallyHiddenSeries,
        ),
      ),
    ),
  );
}

class _FullscreenChart extends StatefulWidget {
  const _FullscreenChart({
    required this.builder,
    required this.initiallyHiddenSeries,
  });
  final WidgetBuilder builder;
  final Set<Object> initiallyHiddenSeries;

  @override
  State<_FullscreenChart> createState() => _FullscreenChartState();
}

class _FullscreenChartState extends State<_FullscreenChart> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SfScaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space8),
        child: Builder(builder: widget.builder),
      ),
    ),
  );
}
