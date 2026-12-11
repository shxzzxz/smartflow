import '../../../../domain/investment/valobj/investment_enum.dart';
import '../../../../domain/investment/valobj/investment_error_code.dart';
import '../../../../domain/ledger/valobj/account_usage.dart';
import 'investment_form_data.dart';
import 'port/investment_form_source.dart';

class InvestmentFormQueryService {
  const InvestmentFormQueryService(this.source);
  final InvestmentFormSource source;

  Future<InvestmentFormData> read({
    String? activityId,
    String? platformId,
    String? productId,
    HoldingVenue? venue,
  }) async {
    final facts = await source.formData(
      activityId: activityId,
      platformId: platformId,
      productId: productId,
      venue: venue,
    );
    final activity = facts.activity;
    if (activityId != null && activity == null) invalidInvestment('投资活动不存在。');
    final selectedPlatform = activity?.key.platformId ?? platformId;
    final holding = activity == null
        ? null
        : facts.snapshot.holdings
              .where((h) => h.key == activity.key)
              .firstOrNull;
    final platform = facts.snapshot.platforms
        .where((p) => p.id == selectedPlatform)
        .firstOrNull;
    return InvestmentFormData(
      snapshot: facts.snapshot,
      activity: activity,
      readOnly:
          activity != null &&
          (holding == null ||
              holding.archived ||
              platform == null ||
              platform.archived),
      accounts: List.unmodifiable(
        facts.accounts.where(
          (a) =>
              accountMatchesUsage(a, AccountUsage.fund) ||
              facts.snapshot.accounts.any(
                (i) =>
                    i.id == a.id &&
                    i.platformId == selectedPlatform &&
                    !i.archived,
              ),
        ),
      ),
    );
  }
}
