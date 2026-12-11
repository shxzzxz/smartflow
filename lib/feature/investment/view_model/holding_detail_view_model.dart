import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import '../../../app/investment_providers.dart';
import '../../../application/investment/investment_command_api.dart';
import '../../../application/investment/investment_query_api.dart';
import '../../shared/view_model/action_guard.dart';
import '../../shared/view_model/ui_action_outcome.dart';

class HoldingDetailState {
  const HoldingDetailState({
    this.detail,
    this.loading = true,
    this.refreshing = false,
    this.error,
  });
  final InvestmentHoldingDetail? detail;
  final bool loading;
  final bool refreshing;
  final String? error;
}

final holdingDetailViewModelProvider = NotifierProvider.autoDispose
    .family<HoldingDetailViewModel, HoldingDetailState, HoldingKey>(
      HoldingDetailViewModel.new,
    );

class HoldingDetailViewModel extends Notifier<HoldingDetailState> {
  HoldingDetailViewModel(this.key);
  final HoldingKey key;
  final _logger = Logger('feature.investment.holding');

  @override
  HoldingDetailState build() {
    final query = ref.watch(investmentHoldingQueryServiceProvider);
    final subscription = query
        .watch(key)
        .listen(
          (detail) {
            if (ref.mounted) {
              state = HoldingDetailState(
                detail: detail,
                loading: false,
                refreshing: state.refreshing,
              );
            }
          },
          onError: (Object e, StackTrace s) {
            _logger.severe('Investment holding query failed.', e, s);
            if (ref.mounted) {
              state = HoldingDetailState(
                detail: state.detail,
                loading: false,
                error: '持仓读取失败，请重试。',
              );
            }
          },
        );
    ref.onDispose(subscription.cancel);
    return const HoldingDetailState();
  }

  Future<void> refresh() async {
    if (state.refreshing) return;
    state = HoldingDetailState(
      detail: state.detail,
      loading: state.loading,
      refreshing: true,
    );
    final outcome = await guardUiAction(
      _logger,
      'Refresh holding quotes',
      () async {
        final query = ref.read(investmentHoldingQueryServiceProvider);
        await query.refresh(key);
        return query.read(key);
      },
    );
    if (!ref.mounted) return;
    state = switch (outcome) {
      UiActionSuccess(:final value) => HoldingDetailState(
        detail: value,
        loading: false,
      ),
      UiActionFailure(:final error) => HoldingDetailState(
        detail: state.detail,
        loading: false,
        error: error.message,
      ),
    };
  }

  Future<UiActionOutcome<void>> archiveHolding(bool archived) => guardUiAction(
    _logger,
    'Archive investment holding',
    () => ref
        .read(investmentHoldingAppServiceProvider)
        .setHoldingArchived(key, archived),
  );
  Future<UiActionOutcome<void>> deleteActivity(InvestmentActivity activity) =>
      guardUiAction(
        _logger,
        'Delete investment activity',
        () => ref
            .read(investmentHoldingAppServiceProvider)
            .deleteActivity(DeleteInvestmentActivityCommand(id: activity.id)),
      );
}
