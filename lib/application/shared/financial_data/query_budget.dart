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
  Duration get remaining => limit - watch.elapsed;
  void check([Duration wait = Duration.zero]) {
    if (remaining <= wait) throw TimeoutException('Financial query deadline');
  }
}

Future<T> financialQuery<T>(
  Future<T> Function() read, {
  Duration budget = const Duration(seconds: 20),
}) => Zone.current[_budgetKey] != null
    ? read()
    : runZoned(read, zoneValues: {_budgetKey: FinancialQueryBudget(budget)});
