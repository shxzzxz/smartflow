import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import '../../../app/investment_providers.dart';
import '../../../application/investment/investment_query_api.dart';
import '../../shared/view_model/action_guard.dart';
import '../../shared/view_model/ui_action_outcome.dart';

final investmentPlatformsViewModelProvider =
    NotifierProvider.autoDispose<
      InvestmentPlatformsViewModel,
      AsyncValue<List<InvestmentPlatformSummary>>
    >(InvestmentPlatformsViewModel.new);

class InvestmentPlatformsViewModel
    extends Notifier<AsyncValue<List<InvestmentPlatformSummary>>> {
  final _logger = Logger('feature.investment.platforms');

  @override
  AsyncValue<List<InvestmentPlatformSummary>> build() {
    final subscription = ref
        .watch(investmentPlatformQueryServiceProvider)
        .watch()
        .listen(
          (platforms) {
            if (ref.mounted) state = AsyncData(platforms);
          },
          onError: (Object e, StackTrace s) {
            _logger.severe('Investment platforms query failed.', e, s);
            if (ref.mounted) state = AsyncError(e, s);
          },
        );
    ref.onDispose(subscription.cancel);
    return const AsyncLoading();
  }

  Future<UiActionOutcome<void>> archivePlatform(String id, bool archived) =>
      guardUiAction(
        _logger,
        'Archive investment platform',
        () => ref
            .read(investmentPlatformAppServiceProvider)
            .setPlatformArchived(id, archived),
      );
}
