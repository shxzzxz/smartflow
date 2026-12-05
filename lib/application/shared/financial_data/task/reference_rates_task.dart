import '../../task/app_task.dart';
import '../reference_rate_app_service.dart';

class ReferenceRatesTask implements AppTask {
  const ReferenceRatesTask(this.service);
  final ReferenceRateAppService service;

  @override
  String get key => 'financial_data.reference_rates';
  @override
  TaskRunPolicy get runPolicy =>
      TaskRunPolicy.oncePerWindow(const Duration(days: 1));
  @override
  Future<AppTaskResult> run(DateTime now) async {
    final result = await service
        .refreshHistory(InterestRateType.referenceTypes, through: now)
        .last;
    return result.failures.values.any(
          (v) => v != ReferenceRateMissingReason.noHistory,
        )
        ? const AppTaskResult.retryLater()
        : const AppTaskResult.completed();
  }
}
