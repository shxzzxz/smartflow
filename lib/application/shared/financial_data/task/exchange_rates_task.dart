import '../../task/app_task.dart';
import '../exchange_rate_app_service.dart';

class ExchangeRatesTask implements AppTask {
  const ExchangeRatesTask(this.service);
  final ExchangeRateAppService service;

  @override
  String get key => 'financial_data.exchange_rates';
  @override
  TaskRunPolicy get runPolicy =>
      TaskRunPolicy.oncePerWindow(const Duration(days: 1));
  @override
  Future<AppTaskResult> run(DateTime now) async {
    await service.refresh(now);
    return const AppTaskResult.completed();
  }
}
