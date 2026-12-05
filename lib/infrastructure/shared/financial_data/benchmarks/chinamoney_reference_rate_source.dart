import '../../../../application/shared/financial_data/benchmark_source.dart';
import '../../../../application/shared/financial_data/benchmarks.dart';
import 'benchmark_rates.dart';
import 'rate_fields.dart';
import 'benchmark_history.dart';

class ChinamoneyReferenceRateSource implements BenchmarkSource {
  ChinamoneyReferenceRateSource({required ReferenceRateJsonGet get})
    : _rates = BenchmarkRates(get);
  final BenchmarkRates _rates;
  @override
  DataProvider get provider => DataProvider.chinamoney;
  @override
  int get order => 200;
  @override
  Set<BenchmarkSeries> get supportedTypes => const {
    BenchmarkSeries.lpr1y,
    BenchmarkSeries.lpr5y,
  };
  @override
  Future<Map<BenchmarkSeries, List<BenchmarkPoint>>> fetch(
    List<BenchmarkSeries> types, {
    required DateTime from,
    required DateTime through,
  }) async {
    if (types.any((t) => !supportedTypes.contains(t))) {
      throw ArgumentError('Unsupported rate type');
    }
    final start = DateTime.utc(from.year, from.month, from.day),
        end = DateTime.utc(through.year, through.month, through.day);
    if (start.isAfter(end)) throw ArgumentError('Invalid reference rate range');
    if (types.isEmpty) return {};
    final first = BenchmarkSeries.lpr1y.historyStart;
    final observations = await _rates.chinamoney(
      types,
      start.isBefore(first) ? first : start,
      end,
    );
    return benchmarkHistory(observations, types, start, provider);
  }
}
