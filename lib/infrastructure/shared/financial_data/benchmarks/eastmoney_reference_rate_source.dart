import '../../../../application/shared/financial_data/benchmark_source.dart';
import '../../../../application/shared/financial_data/benchmarks.dart';
import 'benchmark_rates.dart';
import 'rate_fields.dart';
import 'benchmark_history.dart';

class EastmoneyReferenceRateSource implements BenchmarkSource {
  EastmoneyReferenceRateSource({required ReferenceRateJsonGet get})
    : _rates = BenchmarkRates(get);
  final BenchmarkRates _rates;

  @override
  DataProvider get provider => DataProvider.eastmoney;

  @override
  int get order => 100;

  @override
  Set<BenchmarkSeries> get supportedTypes => BenchmarkSeries.values.toSet();

  @override
  Future<Map<BenchmarkSeries, List<BenchmarkPoint>>> fetch(
    List<BenchmarkSeries> types, {
    required DateTime from,
    required DateTime through,
  }) async {
    final start = DateTime.utc(from.year, from.month, from.day),
        end = DateTime.utc(through.year, through.month, through.day);
    if (start.isAfter(end)) throw ArgumentError('Invalid reference rate range');
    final series = types.toSet();
    if (series.isEmpty) return {};
    final lprStart = BenchmarkSeries.lpr1y.historyStart;
    final fetchStart = types.any((type) => !type.isLpr)
        ? BenchmarkSeries.shortLoan.historyStart
        : (start.isBefore(lprStart) ? lprStart : start);
    final observations = fetchStart.isAfter(end)
        ? <BenchmarkObservation>[]
        : await _rates.eastmoney(series, fetchStart, end);
    return benchmarkHistory(observations, types, start, provider);
  }
}
