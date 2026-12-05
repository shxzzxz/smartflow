import 'package:smartflow/application/shared/financial_data/benchmarks.dart';
import 'package:smartflow/domain/shared/financial_data/reference_rate.dart';
import 'package:smartflow/application/shared/financial_data/benchmark_source.dart';
export 'package:smartflow/application/shared/financial_data/benchmark_queries.dart';
export 'package:smartflow/application/shared/financial_data/benchmark_source.dart';

const _types = {
  BenchmarkSeries.lpr1y: InterestRateType.lprOneYear,
  BenchmarkSeries.lpr5y: InterestRateType.lprFiveYearPlus,
  BenchmarkSeries.shortLoan: InterestRateType.loanBenchmarkShortTerm,
  BenchmarkSeries.longLoan: InterestRateType.loanBenchmarkLongTerm,
};

abstract class CreditFixtureSource implements BenchmarkSource {
  String get key;
  @override
  DataProvider get provider =>
      DataProvider.values.firstWhere((v) => v.code == key);
  Set<InterestRateType> get creditTypes;
  Future<Map<InterestRateType, List<ReferenceRate>>> fetchCredit(
    List<InterestRateType> types, {
    required DateTime from,
    required DateTime through,
  });
  @override
  Set<BenchmarkSeries> get supportedTypes => {
    for (final e in _types.entries)
      if (creditTypes.contains(e.value)) e.key,
  };
  @override
  Future<Map<BenchmarkSeries, List<BenchmarkPoint>>> fetch(
    List<BenchmarkSeries> types, {
    required DateTime from,
    required DateTime through,
  }) async {
    final data = await fetchCredit(
      [for (final t in types) _types[t]!],
      from: from,
      through: through,
    );
    return {
      for (final t in types)
        if (data[_types[t]] case final rows?)
          t: [
            for (final r in rows)
              BenchmarkPoint(
                type: t,
                date: r.date,
                ratePpm: r.ratePpm,
                source: DataProvider.values.firstWhere(
                  (v) => v.code == r.source,
                ),
              ),
          ],
    };
  }
}
