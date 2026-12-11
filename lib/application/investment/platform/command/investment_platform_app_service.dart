import '../../../shared/transaction_runner.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/id/id_generator.dart';
import '../../../../core/money/currency.dart';
import '../../../../core/money/money.dart';
import '../../../../domain/investment/entity/investment_platform.dart';
import '../../../../domain/investment/valobj/investment_error_code.dart';
import '../../../../domain/investment/port/investment_repository.dart';
import '../../../../domain/investment/port/investment_ledger_port.dart';
import '../../../../domain/investment/service/investment_settlement_policy.dart';

import 'investment_platform_command.dart';

class InvestmentPlatformAppService {
  const InvestmentPlatformAppService({
    required this.repository,
    required this.ledger,
    required this.runner,
    required this.ids,
    required this.baseCurrency,
  });
  final InvestmentRepository repository;
  final InvestmentLedgerPort ledger;
  final TransactionRunner runner;
  final IdGenerator ids;
  final Currency baseCurrency;
  static const _settlement = InvestmentSettlementPolicy();
  Future<String> createPlatform(CreateInvestmentPlatformCommand command) =>
      runner.run(() async {
        final name = command.name;
        final openingCash = command.openingCash;
        final rates = command.rates;
        _settlement.ensureRates(rates, baseCurrency);
        var platform = InvestmentPlatform.create(id: ids.newId(), name: name);
        for (final currency in {
          ...InvestmentPlatform.defaultCurrencies,
          ...openingCash.keys,
        }) {
          final cash = openingCash[currency] ?? Money.zero(currency);
          InvestmentPlatform.ensureOpeningCash(currency, cash);
          final id = await ledger.createAccount(
            platform.name,
            currency,
            cash,
            rates,
          );
          platform = platform.addAccount(id, currency, cash);
        }
        await repository.savePlatform(platform);
        return platform.id;
      });

  Future<void> addAccount(AddInvestmentAccountCommand command) =>
      runner.run(() async {
        final platformId = command.platformId;
        final currency = command.currency;
        final openingCash = command.openingCash;
        final rates = command.rates;
        final platform = await _platform(platformId);
        platform.ensureActive();
        if (platform.hasAccount(currency)) return;
        InvestmentPlatform.ensureOpeningCash(currency, openingCash);
        _settlement.ensureRates(rates, baseCurrency);
        final id = await ledger.createAccount(
          platform.name,
          currency,
          openingCash,
          rates,
        );
        await repository.savePlatform(
          platform.addAccount(id, currency, openingCash),
        );
      });

  Future<void> setPlatformArchived(String platformId, bool archived) =>
      runner.run(() async {
        final platform = await _platform(platformId);
        final updated = platform.setArchived(archived);
        for (final account in platform.accounts.where(
          (a) => a.archived != archived,
        )) {
          await ledger.setArchived(account.id, archived);
        }
        await repository.savePlatform(updated);
      });

  Future<void> renamePlatform(String platformId, String name) =>
      runner.run(() async {
        final platform = await _platform(platformId);
        platform.ensureActive();
        final trimmedName = name.trim();
        if (trimmedName.isEmpty) invalidInvestment();
        await repository.savePlatform(
          InvestmentPlatform(
            id: platform.id,
            name: trimmedName,
            archived: platform.archived,
            accounts: platform.accounts,
          ),
        );
      });

  Future<InvestmentPlatform> _platform(String id) async {
    final platform = await repository.platform(id);
    if (platform == null) {
      throw BusinessException(InvestmentErrorCode.unavailable);
    }
    return platform;
  }
}
