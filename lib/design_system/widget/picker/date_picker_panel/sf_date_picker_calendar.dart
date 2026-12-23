part of '../sf_date_picker.dart';

const List<String> _weekdays = ['一', '二', '三', '四', '五', '六', '日'];
const double _headerArrowIconSize = AppSpacing.space20;
const double _gridCellAspectRatio = 2.2;

/// 统一日期面板，包含宫格主体和头部标题钻取导航
/// （日历格点标题进入月宫格，月宫格点标题进入年宫格，年宫格点标题进入十年宫格）。
///
/// 所有回调值均为所选周期的起始日（月为当月 1 日，年为当年 1 月 1 日），
/// 完整区间由调用方按粒度换算。
class _SfDatePickerCalendar extends StatefulWidget {
  const _SfDatePickerCalendar({
    required this.granularity,
    required this.isRange,
    this.initialValue,
    this.initialRange,
    this.firstDate,
    this.lastDate,
    this.onSelected,
    this.onRangeChanged,
  });

  final SfDatePickerGranularity granularity;
  final bool isRange;

  /// 单选模式的初始值。
  final DateTime? initialValue;

  /// 范围模式的初始范围（start / end 为周期起始日，按粒度归一）。
  final DateTimeRange? initialRange;

  final DateTime? firstDate;
  final DateTime? lastDate;

  /// 单选模式点选即回调。
  final ValueChanged<DateTime>? onSelected;

  /// 范围模式每次点选端点后回调；[isComplete] 表示起止均已选定。
  final void Function(DateTimeRange range, bool isComplete)? onRangeChanged;

  @override
  State<_SfDatePickerCalendar> createState() => _SfDatePickerCalendarState();
}

enum _PanelView { day, month, year, decade }

class _SfDatePickerCalendarState extends State<_SfDatePickerCalendar> {
  late _PanelView _view;
  late DateTime _anchor;
  DateTime? _selected;
  DateTime? _rangeStart;
  DateTime? _rangeEnd;
  bool _selectingEnd = false;
  int _monthDirection = 1;

  _PanelView get _baseView => switch (widget.granularity) {
    SfDatePickerGranularity.date => _PanelView.day,
    SfDatePickerGranularity.month => _PanelView.month,
    SfDatePickerGranularity.year => _PanelView.year,
  };

  DateTime get _firstDate => widget.firstDate ?? DateTime(2000);
  DateTime get _lastDate => widget.lastDate ?? DateTime(2100, 12, 31);

  @override
  void initState() {
    super.initState();
    _resetSelection();
  }

  @override
  void didUpdateWidget(covariant _SfDatePickerCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRange != oldWidget.isRange ||
        widget.granularity != oldWidget.granularity) {
      _resetSelection();
      return;
    }
    final boundsChanged =
        widget.firstDate != oldWidget.firstDate ||
        widget.lastDate != oldWidget.lastDate;
    if (widget.isRange) {
      if (widget.initialRange != oldWidget.initialRange) {
        final next = _initialRange;
        if (next?.start != _rangeStart || next?.end != _rangeEnd) {
          _resetSelection();
        }
      } else if (boundsChanged && _rangeStart != null && _rangeEnd != null) {
        final range = _normalizeRange(
          DateTimeRange(start: _rangeStart!, end: _rangeEnd!),
        );
        _rangeStart = range.start;
        _rangeEnd = range.end;
      }
    } else if (widget.initialValue != oldWidget.initialValue) {
      if (_initialSelection != _selected) _resetSelection();
    } else if (boundsChanged && _selected != null) {
      _selected = _normalizeDate(_selected!);
    }
    if (boundsChanged && !_isViewPeriodEnabled(_viewPeriodStart(_anchor))) {
      _anchor = _boundedDate(_anchor, _firstDate, _lastDate);
    }
  }

  DateTime get _initialSelection =>
      _normalizeDate(widget.initialValue ?? DateTime.now());

  DateTime _normalizeDate(DateTime date) => _datePeriod(
    _boundedDate(date, _firstDate, _lastDate),
    widget.granularity,
  );

  DateTimeRange? get _initialRange => switch (widget.initialRange) {
    final range? => _normalizeRange(range),
    null => null,
  };

  DateTimeRange _normalizeRange(DateTimeRange range) =>
      _boundedRange(range, _firstDate, _lastDate, widget.granularity);

  void _resetSelection() {
    _view = _baseView;
    _selectingEnd = false;
    _selected = widget.isRange ? null : _initialSelection;
    final range = widget.isRange ? _initialRange : null;
    _rangeStart = range?.start;
    _rangeEnd = range?.end;
    _anchor = _selected ?? _rangeStart ?? _initialSelection;
  }

  @override
  Widget build(BuildContext context) {
    final view = switch (_view) {
      _PanelView.day => _buildDayGrid(context),
      _PanelView.month => _buildMonthGrid(context),
      _PanelView.year => _buildYearGrid(context),
      _PanelView.decade => _buildDecadeGrid(context),
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildHeader(context),
        const SizedBox(height: AppSpacing.space4),
        AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : AppMotion.menuEnter,
          reverseDuration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : AppMotion.menuFade,
          switchInCurve: AppMotion.dialogDecelerate,
          switchOutCurve: AppMotion.overlayExit,
          transitionBuilder: (child, animation) {
            final direction = Directionality.of(context) == TextDirection.rtl
                ? -_monthDirection
                : _monthDirection;
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: Offset(direction * .035, 0),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            );
          },
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.topCenter,
            children: [...previous, ?current],
          ),
          child: KeyedSubtree(
            key: ValueKey((_view, _anchor.year, _anchor.month)),
            child: view,
          ),
        ),
      ],
    );
  }

  // ===== Header =====

  Widget _buildHeader(BuildContext context) {
    final (title, canDrillUp) = switch (_view) {
      _PanelView.day => ('${_anchor.year}年${_anchor.month}月', true),
      _PanelView.month => ('${_anchor.year}年', true),
      _PanelView.year => (
        '${_decadeStart(_anchor.year)}-'
            '${_decadeStart(_anchor.year) + 9}',
        true,
      ),
      _PanelView.decade => (
        '${_centuryStart(_anchor.year)}-'
            '${_centuryStart(_anchor.year) + 99}',
        false,
      ),
    };
    final showMonthArrows = _view == _PanelView.day;
    final yearStep = switch (_view) {
      _PanelView.day || _PanelView.month => 1,
      _PanelView.year => 10,
      _PanelView.decade => 100,
    };

    return Row(
      children: [
        if (showMonthArrows)
          _HeaderArrowButton(
            icon: Icons.keyboard_double_arrow_left,
            tooltip: '上一年',
            onPressed: _canShiftAnchor(years: -1)
                ? () => _shiftAnchor(years: -1)
                : null,
          ),
        _HeaderArrowButton(
          icon: Icons.chevron_left,
          tooltip: showMonthArrows ? '上个月' : '向前',
          onPressed: showMonthArrows
              ? (_canShiftAnchor(months: -1)
                    ? () => _shiftAnchor(months: -1)
                    : null)
              : (_canShiftAnchor(years: -yearStep)
                    ? () => _shiftAnchor(years: -yearStep)
                    : null),
        ),
        Expanded(
          child: InkWell(
            onTap: canDrillUp ? _drillUp : null,
            borderRadius: BorderRadius.circular(AppRadius.radiusMd),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space6,
                vertical: AppSpacing.space4,
              ),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: context.appTextStyles.subsectionTitle,
              ),
            ),
          ),
        ),
        _HeaderArrowButton(
          icon: Icons.chevron_right,
          tooltip: showMonthArrows ? '下个月' : '向后',
          onPressed: showMonthArrows
              ? (_canShiftAnchor(months: 1)
                    ? () => _shiftAnchor(months: 1)
                    : null)
              : (_canShiftAnchor(years: yearStep)
                    ? () => _shiftAnchor(years: yearStep)
                    : null),
        ),
        if (showMonthArrows)
          _HeaderArrowButton(
            icon: Icons.keyboard_double_arrow_right,
            tooltip: '下一年',
            onPressed: _canShiftAnchor(years: 1)
                ? () => _shiftAnchor(years: 1)
                : null,
          ),
      ],
    );
  }

  void _drillUp() {
    setState(() {
      _view = switch (_view) {
        _PanelView.day => _PanelView.month,
        _PanelView.month => _PanelView.year,
        _PanelView.year || _PanelView.decade => _PanelView.decade,
      };
    });
  }

  bool _canShiftAnchor({int years = 0, int months = 0}) {
    final shifted = DateTime(_anchor.year + years, _anchor.month + months);
    return switch (_view) {
      _PanelView.day =>
        !DateTime(
              shifted.year,
              shifted.month + 1,
            ).isBefore(DateTime(_firstDate.year, _firstDate.month + 1)) &&
            !DateTime(
              shifted.year,
              shifted.month,
            ).isAfter(DateTime(_lastDate.year, _lastDate.month)),
      _PanelView.month =>
        shifted.year >= _firstDate.year && shifted.year <= _lastDate.year,
      _PanelView.year =>
        _decadeStart(shifted.year) + 9 >= _firstDate.year &&
            _decadeStart(shifted.year) <= _lastDate.year,
      _PanelView.decade =>
        _centuryStart(shifted.year) + 99 >= _firstDate.year &&
            _centuryStart(shifted.year) <= _lastDate.year,
    };
  }

  void _shiftAnchor({int years = 0, int months = 0}) {
    setState(() {
      _monthDirection = months < 0 || (months == 0 && years < 0) ? -1 : 1;
      _anchor = DateTime(_anchor.year + years, _anchor.month + months);
    });
  }

  // ===== Grids =====

  Widget _buildDayGrid(BuildContext context) {
    final days = _calendarDays(_anchor);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            for (final weekday in _weekdays)
              Expanded(
                child: Text(
                  weekday,
                  textAlign: TextAlign.center,
                  style: context.appTextStyles.formLabel,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.space2),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: days.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: AppSpacing.space2,
            crossAxisSpacing: widget.isRange ? 0 : AppSpacing.space2,
            childAspectRatio: 1,
          ),
          itemBuilder: (context, index) {
            final date = days[index];
            return _buildPeriodCell(
              context,
              periodStart: date,
              label: '${date.day}',
              dimmed: date.month != _anchor.month,
            );
          },
        ),
      ],
    );
  }

  Widget _buildMonthGrid(BuildContext context) {
    return _buildThreeColumnGrid(context, [
      for (var month = 1; month <= 12; month++)
        (
          periodStart: DateTime(_anchor.year, month),
          label: '$month月',
          dimmed: false,
        ),
    ]);
  }

  Widget _buildYearGrid(BuildContext context) {
    final start = _decadeStart(_anchor.year);
    return _buildThreeColumnGrid(context, [
      for (var year = start - 1; year <= start + 10; year++)
        (
          periodStart: DateTime(year),
          label: '$year',
          dimmed: year < start || year > start + 9,
        ),
    ]);
  }

  Widget _buildDecadeGrid(BuildContext context) {
    final start = _centuryStart(_anchor.year);
    return _buildThreeColumnGrid(context, [
      for (var decade = start - 10; decade <= start + 100; decade += 10)
        (
          periodStart: DateTime(decade),
          label: '$decade-${decade + 9}',
          dimmed: decade < start || decade > start + 90,
        ),
    ]);
  }

  Widget _buildThreeColumnGrid(
    BuildContext context,
    List<({DateTime periodStart, String label, bool dimmed})> cells,
  ) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: cells.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: AppSpacing.space4,
        crossAxisSpacing: widget.isRange ? 0 : AppSpacing.space4,
        childAspectRatio: _gridCellAspectRatio,
      ),
      itemBuilder: (context, index) {
        final cell = cells[index];
        return _buildPeriodCell(
          context,
          periodStart: cell.periodStart,
          label: cell.label,
          dimmed: cell.dimmed,
        );
      },
    );
  }

  Widget _buildPeriodCell(
    BuildContext context, {
    required DateTime periodStart,
    required String label,
    bool dimmed = false,
  }) {
    final atBaseView = _view == _baseView;
    final enabled = _isViewPeriodEnabled(periodStart);
    final rangeStart = atBaseView && _isSamePeriod(periodStart, _rangeStart);
    final rangeEnd = atBaseView && _isSamePeriod(periodStart, _rangeEnd);
    final selected =
        atBaseView &&
        (_isSamePeriod(periodStart, _selected) || rangeStart || rangeEnd);
    final inRange =
        atBaseView &&
        widget.isRange &&
        _rangeStart != null &&
        _rangeEnd != null &&
        periodStart.isAfter(_rangeStart!) &&
        periodStart.isBefore(_rangeEnd!);
    return _PanelCell(
      label: label,
      selected: selected,
      inRange: inRange,
      rangeStart: rangeStart && !rangeEnd,
      rangeEnd: rangeEnd && !rangeStart,
      dimmed: dimmed,
      isCurrent:
          atBaseView && _isSamePeriod(periodStart, _viewPeriodStartOfNow()),
      onTap: enabled ? () => _onCellTap(periodStart) : null,
    );
  }

  void _onCellTap(DateTime periodStart) {
    if (_view != _baseView) {
      setState(() {
        _monthDirection = periodStart.isBefore(_anchor) ? -1 : 1;
        _anchor = periodStart;
        _view = switch (_view) {
          _PanelView.decade => _PanelView.year,
          _PanelView.year =>
            _baseView == _PanelView.year ? _PanelView.year : _PanelView.month,
          _PanelView.month || _PanelView.day => _PanelView.day,
        };
      });
      return;
    }
    if (!widget.isRange) {
      setState(() {
        _monthDirection = periodStart.isBefore(_anchor) ? -1 : 1;
        _selected = periodStart;
        _anchor = periodStart;
      });
      widget.onSelected?.call(periodStart);
      return;
    }
    setState(() {
      _monthDirection = periodStart.isBefore(_anchor) ? -1 : 1;
      _anchor = periodStart;
      if (!_selectingEnd || _rangeStart == null) {
        _rangeStart = periodStart;
        _rangeEnd = periodStart;
        _selectingEnd = true;
      } else if (periodStart.isBefore(_rangeStart!)) {
        _rangeStart = periodStart;
        _rangeEnd = periodStart;
      } else {
        _rangeEnd = periodStart;
        _selectingEnd = false;
      }
    });
    widget.onRangeChanged?.call(
      DateTimeRange(start: _rangeStart!, end: _rangeEnd!),
      !_selectingEnd,
    );
  }

  // ===== Period math =====

  /// 当前视图层级的周期起始（钻取上层时按上层粒度归一）。
  DateTime _viewPeriodStart(DateTime date) => switch (_view) {
    _PanelView.day => DateTime(date.year, date.month, date.day),
    _PanelView.month => DateTime(date.year, date.month),
    _PanelView.year => DateTime(date.year),
    _PanelView.decade => DateTime(_decadeStart(date.year)),
  };

  DateTime _viewPeriodStartOfNow() => _viewPeriodStart(DateTime.now());

  bool _isViewPeriodEnabled(DateTime periodStart) {
    return !periodStart.isAfter(_viewPeriodStart(_lastDate)) &&
        !periodStart.isBefore(_viewPeriodStart(_firstDate));
  }

  bool _isSamePeriod(DateTime a, DateTime? b) {
    return b != null && _viewPeriodStart(a) == _viewPeriodStart(b);
  }
}

class _PanelCell extends StatelessWidget {
  const _PanelCell({
    required this.label,
    required this.selected,
    required this.inRange,
    required this.rangeStart,
    required this.rangeEnd,
    required this.dimmed,
    required this.isCurrent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool inRange;
  final bool rangeStart;
  final bool rangeEnd;
  final bool dimmed;
  final bool isCurrent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.durationFast;
    final contrast = MediaQuery.highContrastOf(context);
    final bandColor = contrast
        ? colors.secondaryContainer
        : colors.primaryContainer;
    const shape = StadiumBorder();
    return Semantics(
      button: true,
      selected: selected || inRange,
      enabled: onTap != null,
      child: Stack(
        alignment: AlignmentDirectional.center,
        fit: StackFit.expand,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.space4),
            child: FractionallySizedBox(
              alignment: rangeStart
                  ? AlignmentDirectional.centerEnd
                  : AlignmentDirectional.centerStart,
              widthFactor: rangeStart || rangeEnd ? .5 : 1,
              child: AnimatedContainer(
                duration: duration,
                curve: AppMotion.dialogDecelerate,
                color: inRange || rangeStart || rangeEnd
                    ? bandColor
                    : Colors.transparent,
              ),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              customBorder: shape,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.space4),
                child: AppMotionBuilder<double>(
                  duration: duration,
                  tween: Tween(end: selected ? 1.0 : 0.0),
                  builder: (context, progress, child) => Ink(
                    decoration: ShapeDecoration(
                      color: Color.lerp(
                        Colors.transparent,
                        colors.primary,
                        progress,
                      ),
                      shape: isCurrent && !selected
                          ? const StadiumBorder().copyWith(
                              side: BorderSide(
                                color: colors.primary,
                                width: AppComponentTokens.outlineWidth,
                              ),
                            )
                          : shape,
                    ),
                    child: child,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: context.appTextStyles.detailValue.copyWith(
                        color: selected
                            ? colors.onPrimary
                            : onTap == null || dimmed
                            ? colors.onSurfaceVariant
                            : inRange
                            ? (contrast
                                  ? colors.onSecondaryContainer
                                  : colors.onPrimaryContainer)
                            : colors.onSurface,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderArrowButton extends StatelessWidget {
  const _HeaderArrowButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SfIconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, color: colors.onSurfaceVariant),
      style: const SfIconButtonStyle.borderless(
        iconSize: _headerArrowIconSize,
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.all(AppSpacing.space4),
        constraints: BoxConstraints.tightFor(
          width: AppSpacing.space32,
          height: AppSpacing.space32,
        ),
      ),
    );
  }
}

List<DateTime> _calendarDays(DateTime visibleMonth) {
  final firstDay = DateTime(visibleMonth.year, visibleMonth.month);
  final dayCount = DateTime(visibleMonth.year, visibleMonth.month + 1, 0).day;
  final leadingEmptyCount = firstDay.weekday - 1;
  final cellCount = ((leadingEmptyCount + dayCount + 6) ~/ 7) * 7;
  return List<DateTime>.generate(
    cellCount,
    (index) => DateTime(
      visibleMonth.year,
      visibleMonth.month,
      index - leadingEmptyCount + 1,
    ),
  );
}

int _decadeStart(int year) => year - year % 10;

int _centuryStart(int year) => year - year % 100;
