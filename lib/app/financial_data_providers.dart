import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../application/shared/financial_data/benchmark_queries.dart';
import '../application/shared/financial_data/reference_rate_app_service.dart';
import '../application/shared/financial_data/task/reference_rates_task.dart';
import '../infrastructure/database/database_provider.dart';
import '../infrastructure/shared/financial_data/benchmarks/chinamoney_reference_rate_source.dart';
import '../infrastructure/shared/financial_data/benchmarks/eastmoney_reference_rate_source.dart';
import '../infrastructure/shared/financial_data/financial_data_client.dart';
import '../infrastructure/shared/financial_data/local/drift_reference_rate_repository.dart';
import 'provider.dart' show transactionRunnerProvider;

final financialDataClientProvider = Provider((ref) => FinancialDataClient());

final referenceRateAppServiceProvider = Provider((ref) {
  final read = ref.watch(financialDataClientProvider).getJson;
  return ReferenceRateAppService(
    repository: DriftReferenceRateRepository(ref.watch(appDatabaseProvider)),
    benchmarks: BenchmarkQueries([
      EastmoneyReferenceRateSource(get: read),
      ChinamoneyReferenceRateSource(get: read),
    ]),
    runner: ref.watch(transactionRunnerProvider),
  );
});
final referenceRatesTaskProvider = Provider(
  (ref) => ReferenceRatesTask(ref.watch(referenceRateAppServiceProvider)),
);
