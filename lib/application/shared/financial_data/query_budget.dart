import 'dart:async';

/// All physical reads in a logical query (pages, batches and fallback) spend
/// the same budget. A timed-out queue entry must never start a late request.
final _budgetKey = Object();

class FinancialQueryBudget {
  FinancialQueryBudget(this.limit);
  static FinancialQueryBudget get current =>
      Zone.current[_budgetKey] as FinancialQueryBudget? ??
      FinancialQueryBudget(const Duration(seconds: 20));
  final Duration limit;
  final watch = Stopwatch()..start();
  bool _expired = false;
  Duration get remaining => limit - watch.elapsed;
  void check([Duration wait = Duration.zero]) {
    if (_expired || remaining <= wait) {
      throw TimeoutException('Financial query deadline');
    }
  }

  Future<T> timeout<T>(Future<T> work) => work.timeout(
    remaining,
    onTimeout: () {
      // Timer precision can leave time on the clock after a timeout fires.
      _expired = true;
      throw TimeoutException('Financial query deadline');
    },
  );
}

Future<T> financialQuery<T>(
  Future<T> Function() read, {
  Duration budget = const Duration(seconds: 20),
}) => Zone.current[_budgetKey] != null
    ? read()
    : runZoned(read, zoneValues: {_budgetKey: FinancialQueryBudget(budget)});
