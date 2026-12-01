DateTime quoteDay(DateTime instant) {
  final local = instant.toUtc().add(const Duration(hours: 8));
  return DateTime.utc(local.year, local.month, local.day);
}

/// Shanghai time bounds for requesting prices, not evidence the market opened.
class QuoteWindow {
  QuoteWindow(DateTime instant)
    : day = quoteDay(instant),
      _local = instant.toUtc().add(const Duration(hours: 8));

  final DateTime day, _local;
  int get _minute => _local.hour * 60 + _local.minute;
  bool get tryTrades =>
      day.weekday <= DateTime.friday && _minute >= 570 && _minute < 900;
  bool get lunch => tryTrades && _minute >= 690 && _minute < 780;

  // This is an upper bound. After holidays or suspensions the actual date
  // can be earlier; only a dated record from the provider supplies a price.
  DateTime _latestWeekdayBy(int minute) {
    var d = _minute >= minute ? day : day.subtract(const Duration(days: 1));
    while (d.weekday > DateTime.friday) {
      d = d.subtract(const Duration(days: 1));
    }
    return d;
  }

  DateTime get closeThrough => _latestWeekdayBy(900);
  DateTime get navCheckDay => _latestWeekdayBy(960);
}
