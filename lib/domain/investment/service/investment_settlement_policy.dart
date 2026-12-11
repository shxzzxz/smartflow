import '../../../core/error/app_exception.dart';
import '../../../core/money/booking_rates.dart';
import '../../../core/money/currency.dart';
import '../entity/investment_activity.dart';
import '../valobj/investment_error_code.dart';
import '../valobj/investment_ledger_facts.dart';

class InvestmentSettlementPolicy {
  const InvestmentSettlementPolicy();

  void ensureRates(BookingRates rates, Currency baseCurrency) {
    if (rates.baseCurrency != baseCurrency) {
      invalidInvestment('入账汇率的目标币种必须是本位币。');
    }
  }

  void ensureAvailable(
    InvestmentActivity activity,
    InvestmentLedgerFacts facts, {
    required String? settlementPlatformId,
  }) {
    if (settlementPlatformId != null &&
        settlementPlatformId != activity.key.platformId) {
      invalidInvestment('投资账户结算仅支持本平台的其他币种账户。');
    }
    if (!facts.bookExists) invalidInvestment('请选择有效账本。');
    final account = facts.account;
    if (account == null ||
        account.currency != activity.amount.currency ||
        !account.investmentSettlement) {
      throw BusinessException(InvestmentErrorCode.unavailable);
    }
    if (activity.settlement case final settlement?) {
      final external = facts.externalAccount;
      if (settlement.accountId == account.id ||
          external == null ||
          external.currency != settlement.externalAmount.currency ||
          !(external.fundSettlement || external.investmentSettlement)) {
        invalidInvestment('请选择可用的外部资金账户或本平台其他币种的投资账户。');
      }
    }
  }
}
