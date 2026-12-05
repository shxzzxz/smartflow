import 'package:logging/logging.dart';
import 'benchmarks.dart';
import 'benchmark_source.dart';
import 'query_budget.dart';

class BenchmarkQueries {
  BenchmarkQueries(List<BenchmarkSource> sources)
    : _sources = List.of(sources)
        ..sort(
          (a, b) => a.order != b.order
              ? a.order.compareTo(b.order)
              : a.provider.code.compareTo(b.provider.code),
        );
  final List<BenchmarkSource> _sources;

  bool supports(DataProvider provider, BenchmarkSeries series) => _sources.any(
    (s) => s.provider == provider && s.supportedTypes.contains(series),
  );

  Future<Map<BenchmarkSeries, BenchmarkResult>> benchmarkRateHistory(
    Map<BenchmarkSeries, DateTime> starts,
    DateTime through,
    Map<BenchmarkSeries, Map<DateTime, int>> known, {
    DataProvider? only,
  }) => financialQuery(() async {
    final remaining = starts.keys.toSet();
    final results = <BenchmarkSeries, BenchmarkResult>{};
    final incomplete = <BenchmarkSeries>{}, conflicts = <BenchmarkSeries>{};
    for (final source in _sources) {
      if (only != null && source.provider != only) continue;
      final types = remaining.where(source.supportedTypes.contains).toList();
      if (types.isEmpty) continue;
      final from = types
          .map((t) => starts[t]!)
          .reduce((a, b) => a.isBefore(b) ? a : b);
      final Map<BenchmarkSeries, List<BenchmarkPoint>> histories;
      try {
        histories = await source.fetch(types, from: from, through: through);
      } on Exception catch (e, st) {
        _warn(source.provider.code, e, st);
        incomplete.addAll(types);
        continue;
      }
      for (final type in types) {
        final rows = histories[type];
        if (rows == null) {
          incomplete.add(type);
          continue;
        }
        final dates = <DateTime>{};
        final prior = known[type] ?? {};
        final anchor = prior.keys
            .where((d) => !d.isAfter(through) && !d.isBefore(from))
            .fold<DateTime?>(
              null,
              (a, b) => a == null || a.isBefore(b) ? b : a,
            );
        try {
          for (final r in rows) {
            if (r.type != type ||
                r.source != source.provider ||
                r.ratePpm < 0 ||
                !r.date.isUtc ||
                r.date != DateTime.utc(r.date.year, r.date.month, r.date.day) ||
                r.date.isBefore(from) ||
                r.date.isBefore(type.historyStart) ||
                r.date.isAfter(through) ||
                !dates.add(r.date)) {
              throw const FormatException('Invalid benchmark history');
            }
          }
          if (anchor != null && !dates.contains(anchor)) {
            throw const FormatException('Missing benchmark anchor');
          }
          if (rows.any(
            (r) => prior.containsKey(r.date) && prior[r.date] != r.ratePpm,
          )) {
            conflicts.add(type);
            throw const FormatException('Conflicting benchmark observations');
          }
        } on FormatException catch (e, st) {
          _warn(source.provider.code, e, st);
          incomplete.add(type);
          continue;
        }
        if (rows.isEmpty) {
          results[type] = (rows: [], issue: BenchmarkIssue.noHistory);
          continue;
        }
        results[type] = (rows: rows, issue: null);
        remaining.remove(type);
      }
    }
    for (final type in remaining) {
      results[type] = (
        rows: [],
        issue: conflicts.contains(type)
            ? BenchmarkIssue.conflict
            : incomplete.contains(type)
            ? BenchmarkIssue.unavailable
            : results[type]?.issue ?? BenchmarkIssue.unavailable,
      );
    }
    return results;
  });

  void _warn(String source, Exception e, StackTrace stack) {
    Logger('financial_data.benchmarks').warning(
      'Benchmark history rejected from $source',
      e is FormatException && e.source != null ? FormatException(e.message) : e,
      stack,
    );
  }
}
