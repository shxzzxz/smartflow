import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import '../../../app/investment_providers.dart';
import '../../../application/investment/investment_query_api.dart';
import '../../shared/view_model/action_guard.dart';
import '../../shared/view_model/ui_action_outcome.dart';

class InvestmentPageState {
  const InvestmentPageState({
    this.portfolio,
    this.loading = true,
    this.refreshing = false,
    this.error,
  });
  final InvestmentPortfolio? portfolio;
  final bool loading;
  final bool refreshing;
  final String? error;
}

final investmentViewModelProvider =
    NotifierProvider.autoDispose<InvestmentViewModel, InvestmentPageState>(
      InvestmentViewModel.new,
    );

class InvestmentViewModel extends Notifier<InvestmentPageState> {
  final _logger = Logger('feature.investment');
  @override
  InvestmentPageState build() {
    final query = ref.watch(investmentPortfolioQueryServiceProvider);
    final subscription = query.watch().listen(
      (portfolio) {
        if (ref.mounted) {
          state = InvestmentPageState(
            portfolio: portfolio,
            loading: false,
            refreshing: state.refreshing,
          );
        }
      },
      onError: (Object e, StackTrace s) {
        _logger.severe('Investment snapshot stream failed.', e, s);
        if (ref.mounted) {
          state = InvestmentPageState(
            portfolio: state.portfolio,
            loading: false,
            error: '账户读取失败，请重试。',
          );
        }
      },
    );
    ref.onDispose(subscription.cancel);
    return const InvestmentPageState();
  }

  Future<void> load() async {
    try {
      final value = await ref
          .read(investmentPortfolioQueryServiceProvider)
          .read();
      if (ref.mounted) {
        state = InvestmentPageState(
          portfolio: value,
          loading: false,
          refreshing: state.refreshing,
        );
      }
    } on Exception catch (e, s) {
      _logger.severe('Investment snapshot failed.', e, s);
      if (ref.mounted) {
        state = InvestmentPageState(
          portfolio: state.portfolio,
          loading: false,
          error: '账户读取失败，请重试。',
        );
      }
    }
  }

  Future<void> refresh() async {
    if (state.refreshing) return;
    state = InvestmentPageState(
      portfolio: state.portfolio,
      loading: state.loading,
      refreshing: true,
    );
    final outcome = await guardUiAction(
      _logger,
      'Refresh investment quotes',
      () => ref.read(investmentPortfolioQueryServiceProvider).refresh(),
    );
    if (!ref.mounted) return;
    state = InvestmentPageState(
      portfolio: state.portfolio,
      loading: false,
      error: outcome is UiActionFailure ? '行情暂不可用，保留已有报价。' : null,
    );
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
