import '../../../../application/shared/financial_data/benchmarks.dart';
import 'benchmark_rates.dart';

Map<BenchmarkSeries, List<BenchmarkPoint>> benchmarkHistory(
  List<BenchmarkObservation> observations,
  Iterable<BenchmarkSeries> types,
  DateTime start,
  DataProvider source,
) {
  final histories = <BenchmarkSeries, List<BenchmarkPoint>>{};
  for (final type in types) {
    final history = histories[type] = [];
    int? previous;
    for (final row in observations) {
      if (row.date.isBefore(type.historyStart)) continue;
      final rate = row.ppm[type];
      if (rate == null) {
        histories.remove(type);
        break;
      }
      // Benchmark observations repeat on LPR publication dates. Only changes
      // are new benchmark records; the predecessor can predate the query.
      if (!row.date.isBefore(start) && (type.isLpr || rate != previous)) {
        history.add(
          BenchmarkPoint(
            type: type,
            date: row.date,
            ratePpm: rate,
            source: source,
          ),
        );
      }
      previous = rate;
    }
  }
  return histories;
}
