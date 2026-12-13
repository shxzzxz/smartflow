import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/app/investment_providers.dart';
import 'package:smartflow/app/provider.dart';
import 'package:smartflow/application/investment/investment_api.dart';
import 'package:smartflow/application/data_management/backup/backup_models.dart';
import 'package:smartflow/application/shared/transaction_runner.dart';
import 'package:smartflow/application/ledger/ledger_command_api.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/domain/investment/port/investment_ledger_port.dart';
import 'package:smartflow/domain/investment/valobj/investment_ledger_facts.dart';
import 'package:smartflow/domain/investment/valobj/investment_posting.dart';
import 'package:smartflow/infrastructure/database/database_provider.dart';
import 'package:smartflow/infrastructure/investment/drift_investment_repository.dart';
import 'package:smartflow/infrastructure/data_management/backup/drift_backup_gateway.dart';
import '../../helper/test_app_database.dart';
import '../../helper/ledger_configuration_override.dart';

Money cash(int minor, [Currency c = Currency.cny]) =>
    Money(minorUnits: minor, currency: c);
BookingRates rates([Currency c = Currency.cny, String rate = '1']) =>
    BookingRates(Currency.cny, {c: BookingRates.decodeRate(rate)});

void main() {
  late ProviderContainer container;
  late InvestmentHoldingAppService service;
  late InvestmentPlatformAppService platforms;
  late DriftInvestmentRepository repository;
  late String platformId;
  late InvestmentProduct product;
  late HoldingKey key;
  setUp(() async {
    container = ProviderContainer(
      overrides: [testAppDatabaseOverride(), testLedgerConfigurationOverride()],
    );
    service = container.read(investmentHoldingAppServiceProvider);
    platforms = container.read(investmentPlatformAppServiceProvider);
    repository = DriftInvestmentRepository(container.read(appDatabaseProvider));
    platformId = await platforms.createPlatform(
      CreateInvestmentPlatformCommand(
        name: '测试券商',
        openingCash: {Currency.cny: cash(200000)},
        rates: rates(),
      ),
    );
    product = InvestmentProduct(
      id: 'stock',
      code: '600000',
      name: '测试股票',
      currency: Currency.cny,
      kind: InvestmentProductKind.stock,
    );
    key = (
      platformId: platformId,
      productId: product.id,
      venue: HoldingVenue.exchange,
    );
    await service.openHolding(
      OpenInvestmentHoldingCommand(
        platformId: platformId,
        product: draftProduct(product),
        venue: key.venue,
        activityId: 'opening',
        bookId: Book.dailyId,
        occurredAt: DateTime(2026, 1, 1),
        quantity: 0,
        cost: cash(0),
        rates: rates(),
      ),
    );
  });
  tearDown(() async {
    await container.read(appDatabaseProvider).close();
    container.dispose();
  });

  InvestmentActivityDraft activity(
    String id,
    InvestmentActivityKind kind,
    int quantity,
    int amount, {
    int fee = 0,
    int day = 2,
    InvestmentSettlement? settlement,
  }) => InvestmentActivityDraft(
    id: id,
    key: key,
    bookId: Book.dailyId,
    kind: kind,
    occurredAt: DateTime(2026, 1, day),
    quantity: quantity * 1000000,
    amount: cash(amount),
    fee: cash(fee),
    rates: rates(),
    settlement: settlement,
  );
  Future<InvestmentActivity> saveActivity(
    InvestmentActivityDraft input, {
    bool revise = false,
    InvestmentHoldingAppService? target,
  }) {
    final app = target ?? service;
    return revise
        ? app.reviseActivity(ReviseInvestmentActivityCommand(activity: input))
        : app.createActivity(CreateInvestmentActivityCommand(input));
  }

  Future<int> balance() async => (await repository.snapshot()).accounts
      .firstWhere(
        (a) => a.platformId == platformId && a.currency == Currency.cny,
      )
      .balance
      .minorUnits;
  Future<int> transactionCount() async =>
      (await container
              .read(appDatabaseProvider)
              .customSelect('SELECT COUNT(*) AS n FROM transactions')
              .getSingle())
          .read<int>('n');

  test(
    'explicit exchanges isolate products; revisions reject duplicates without changing facts',
    () async {
      final products = container.read(investmentProductAppServiceProvider);
      await products.reviseProduct(
        ReviseInvestmentProductCommand(
          id: product.id,
          code: product.code,
          name: product.name,
          exchange: SecurityExchange.sse,
        ),
      );
      expect(
        (await repository.product(product.id))!.exchange,
        SecurityExchange.sse,
      );
      expect(
        await repository.findProduct(
          product.code,
          product.currency,
          product.kind,
        ),
        isNull,
      );
      await service.openHolding(
        OpenInvestmentHoldingCommand(
          platformId: platformId,
          product: InvestmentProductDraft(
            id: 'other',
            code: product.code,
            name: '另一交易所产品',
            currency: product.currency,
            kind: product.kind,
            exchange: SecurityExchange.szse,
          ),
          venue: HoldingVenue.exchange,
          activityId: 'other-opening',
          bookId: Book.dailyId,
          occurredAt: DateTime(2026, 1, 1),
          quantity: 0,
          cost: cash(0),
          rates: rates(),
        ),
      );
      expect(
        (await repository.findProduct(
          product.code,
          product.currency,
          product.kind,
          exchange: SecurityExchange.szse,
        ))!.id,
        'other',
      );
      await expectLater(
        products.reviseProduct(
          ReviseInvestmentProductCommand(
            id: product.id,
            code: product.code,
            name: product.name,
            exchange: SecurityExchange.szse,
          ),
        ),
        throwsA(isA<BusinessException>()),
      );
      expect(
        (await repository.product(product.id))!.exchange,
        SecurityExchange.sse,
      );
      expect((await repository.activities(key)).single.id, 'opening');
      expect(await balance(), 200000);
    },
  );

  test(
    'holding stream and form initialization return current scoped facts',
    () async {
      final query = container.read(investmentHoldingQueryServiceProvider);
      final iterator = StreamIterator(query.watch(key));
      addTearDown(iterator.cancel);
      expect(
        await iterator.moveNext().timeout(const Duration(seconds: 5)),
        true,
      );
      expect(iterator.current!.activities.single.id, 'opening');
      await saveActivity(
        activity('buy', InvestmentActivityKind.buy, 10, 10000),
      );
      expect(
        await iterator.moveNext().timeout(const Duration(seconds: 5)),
        true,
      );
      expect(iterator.current!.holding.holding.cost, 10000);
      expect(iterator.current!.activities.map((a) => a.id), ['opening', 'buy']);

      final forms = container.read(investmentFormQueryServiceProvider);
      final edit = await forms.read(activityId: 'buy');
      expect(edit.snapshot.holdings.single.key, key);
      expect(edit.activity!.id, 'buy');
      expect(edit.readOnly, false);
      final platformForm = await forms.read(platformId: platformId);
      expect(platformForm.snapshot.holdings, isEmpty);
      expect(platformForm.snapshot.accounts.length, 3);
      await service.setHoldingArchived(key, true);
      expect((await forms.read(activityId: 'buy')).readOnly, true);
    },
  );

  test(
    'failed opening rolls back newly resolved product and leaves the platform unchanged',
    () async {
      final count = await transactionCount();
      await expectLater(
        service.openHolding(
          OpenInvestmentHoldingCommand(
            platformId: platformId,
            product: const InvestmentProductDraft(
              id: 'failed-product',
              code: '600001',
              name: '测试产品',
              currency: Currency.cny,
              kind: InvestmentProductKind.stock,
            ),
            venue: HoldingVenue.exchange,
            activityId: 'failed-opening',
            bookId: 'missing-book',
            occurredAt: DateTime(2026, 1, 1),
            quantity: 0,
            cost: cash(0),
            rates: rates(),
          ),
        ),
        throwsA(isA<BusinessException>()),
      );
      expect(await repository.product('failed-product'), isNull);
      expect(await repository.activity('failed-opening'), isNull);
      expect(await transactionCount(), count);
      expect(await balance(), 200000);
    },
  );

  test(
    'posting failure after ledger persistence rolls back both domains',
    () async {
      final failing = InvestmentHoldingAppService(
        repository: repository,
        projectionStore: repository,
        ledger: _FailAfterPosting(service.ledger),
        runner: service.runner,
        baseCurrency: Currency.cny,
      );
      final count = await transactionCount();
      await expectLater(
        failing.createActivity(
          CreateInvestmentActivityCommand(
            activity('failed-posting', InvestmentActivityKind.fee, 0, 500),
          ),
        ),
        throwsStateError,
      );
      expect(await repository.activity('failed-posting'), isNull);
      expect(await repository.projections('failed-posting'), isEmpty);
      expect(await transactionCount(), count);
      expect(await balance(), 200000);
    },
  );

  test(
    'statement reconciliation, historical changes, profit replacement, oversell rollback',
    () async {
      await saveActivity(
        activity('buy', InvestmentActivityKind.buy, 100, 100000, fee: 500),
      );
      expect(await balance(), 199500);
      await saveActivity(
        activity(
          'sell',
          InvestmentActivityKind.sell,
          40,
          52000,
          fee: 200,
          day: 3,
        ),
      );
      expect(await balance(), 211300);
      var holding = (await repository.snapshot()).holdings.single;
      expect((holding.quantity, holding.cost), (60000000, 60000));
      final feeId = (await repository.projections(
        'sell',
      )).firstWhere((p) => p.role == 'expense').transactionId;
      final profitId = (await repository.projections(
        'sell',
      )).firstWhere((p) => p.role == 'profit').transactionId;
      await saveActivity(
        activity('buy', InvestmentActivityKind.buy, 100, 110000, fee: 500),
        revise: true,
      );
      expect(await balance(), 207300);
      holding = (await repository.snapshot()).holdings.single;
      expect(holding.cost, 66000);
      final sell = (await repository.activity('sell'))!;
      expect(sell.carriedCost, 44000);
      expect(
        (await repository.projections(
          'sell',
        )).firstWhere((p) => p.role == 'expense').transactionId,
        feeId,
      );
      expect(
        (await repository.projections(
          'sell',
        )).firstWhere((p) => p.role == 'profit').transactionId,
        isNot(profitId),
      );
      final count = await transactionCount();
      await expectLater(
        saveActivity(
          activity('buy', InvestmentActivityKind.buy, 30, 110000, fee: 500),
          revise: true,
        ),
        throwsA(isA<InvestmentOversellException>()),
      );
      expect(await balance(), 207300);
      expect(await transactionCount(), count);
      expect((await repository.activity('buy'))!.quantity, 100000000);
      await saveActivity(
        activity('buy', InvestmentActivityKind.buy, 100, 150000, fee: 500),
        revise: true,
      );
      final profit = (await repository.projections(
        'sell',
      )).firstWhere((p) => p.role == 'profit');
      final transaction = await container
          .read(ledgerRepositoryProvider)
          .findCompleteById(profit.transactionId);
      expect(transaction!.businessPurpose, BusinessPurpose.dailyExpense);
      expect(transaction.primaryAmount.minorUnits, 8000);
      await expectLater(
        service.deleteActivity(DeleteInvestmentActivityCommand(id: 'buy')),
        throwsA(isA<InvestmentOversellException>()),
      );
    },
  );

  test(
    'dividends, rights, bonus, fees after closing and repurchase allow negative cash',
    () async {
      await saveActivity(
        activity('buy', InvestmentActivityKind.buy, 100, 300000),
      );
      await saveActivity(
        activity(
          'rights',
          InvestmentActivityKind.rights,
          10,
          20000,
          fee: 100,
          day: 3,
        ),
      );
      await saveActivity(
        activity('bonus', InvestmentActivityKind.bonus, 10, 0, day: 4),
      );
      await saveActivity(
        activity(
          'dividend',
          InvestmentActivityKind.dividend,
          0,
          1000,
          fee: 200,
          day: 5,
        ),
      );
      expect((await repository.snapshot()).holdings.single.cost, 320000);
      await saveActivity(
        activity('close', InvestmentActivityKind.sell, 120, 100000, day: 6),
      );
      expect((await repository.snapshot()).holdings.single.cost, 0);
      await saveActivity(
        activity('tax', InvestmentActivityKind.fee, 0, 500, day: 7),
      );
      await saveActivity(
        activity('again', InvestmentActivityKind.buy, 10, 1000, day: 8),
      );
      expect((await repository.snapshot()).holdings.single.quantity, 10000000);
      expect(await balance(), -19800);
    },
  );

  test(
    'idempotent create, current-fact edits, archived platform and product, restore all accounts',
    () async {
      final input = activity(
        'buy',
        InvestmentActivityKind.buy,
        100,
        100000,
        fee: 500,
      );
      await saveActivity(input);
      final count = await transactionCount();
      await saveActivity(input);
      expect(await transactionCount(), count);
      await saveActivity(
        activity('buy', InvestmentActivityKind.buy, 100, 110000, fee: 500),
        revise: true,
      );
      await saveActivity(
        activity('buy', InvestmentActivityKind.buy, 100, 120000, fee: 500),
        revise: true,
      );
      expect((await repository.activity('buy'))!.amount.minorUnits, 120000);
      expect(await transactionCount(), count);
      await expectLater(saveActivity(input), throwsA(isA<BusinessException>()));
      await service.setHoldingArchived(key, true);
      await expectLater(
        saveActivity(activity('fee', InvestmentActivityKind.fee, 0, 5)),
        throwsA(isA<BusinessException>()),
      );
      await service.setHoldingArchived(key, false);
      final accounts = (await repository.snapshot()).accounts;
      await container
          .read(accountAppServiceProvider)
          .archiveAccount(ArchiveAccountCommand(id: accounts.last.id));
      await platforms.setPlatformArchived(platformId, true);
      expect(
        (await repository.snapshot()).accounts.every((a) => a.archived),
        true,
      );
      await platforms.setPlatformArchived(platformId, false);
      expect(
        (await repository.snapshot()).accounts.every((a) => !a.archived),
        true,
      );
    },
  );

  test(
    'cross-currency settlement preserves two principals, historical rates and backup IDs',
    () async {
      final card = await container
          .read(accountAppServiceProvider)
          .createAccount(
            CreateAccountCommand(
              bookingRates: rates(),
              name: '人民币卡',
              type: AccountType.asset,
              subtype: AccountSubtype.fund,
              profileKey: 'ledger.fund',
              openingBalance: cash(1000000),
            ),
          );
      final usdProduct = InvestmentProduct(
        id: 'usd',
        code: 'TEST',
        name: '测试美股',
        currency: Currency.usd,
        kind: InvestmentProductKind.stock,
      );
      final opening = await service.openHolding(
        OpenInvestmentHoldingCommand(
          platformId: platformId,
          product: draftProduct(usdProduct),
          venue: HoldingVenue.exchange,
          activityId: 'usd-opening',
          bookId: Book.dailyId,
          occurredAt: DateTime(2026, 1, 1),
          quantity: 0,
          cost: cash(0, Currency.usd),
          rates: rates(Currency.usd, '7'),
        ),
      );
      final input = InvestmentActivityDraft(
        id: 'usd-buy',
        key: opening.key,
        bookId: Book.dailyId,
        kind: InvestmentActivityKind.buy,
        occurredAt: DateTime(2026, 1, 2),
        quantity: 100000000,
        amount: cash(100000, Currency.usd),
        fee: cash(500, Currency.usd),
        rates: rates(Currency.usd, '7'),
        settlement: InvestmentSettlement(
          accountId: card.id,
          externalAmount: cash(703500),
          platformAmount: cash(100500, Currency.usd),
          rates: rates(Currency.usd, '7'),
        ),
      );
      await saveActivity(input);
      expect(
        (await container
                .read(accountQueryServiceProvider)
                .findAccountById(card.id))!
            .balance
            .minorUnits,
        296500,
      );
      final usdAccount = (await repository.snapshot()).accounts.firstWhere(
        (a) => a.currency == Currency.usd,
      );
      expect(usdAccount.balance.minorUnits, 100000);
      final feeProjection = (await repository.projections(
        input.id,
      )).firstWhere((p) => p.role == 'expense');
      expect(
        (await container
                .read(ledgerRepositoryProvider)
                .findCompleteById(feeProjection.transactionId))!
            .baseAmount
            .minorUnits,
        3500,
      );
      final gateway = DriftBackupGateway(
        container.read(appDatabaseProvider),
        baseCurrency: Currency.cny,
      );
      await container
          .read(investmentProductAppServiceProvider)
          .reviseProduct(
            ReviseInvestmentProductCommand(
              id: product.id,
              code: product.code,
              name: product.name,
              exchange: SecurityExchange.sse,
            ),
          );
      final snapshot = await gateway.readSnapshot();
      final replacement = await gateway.prepareSnapshot(snapshot);
      final projectionIds = (await repository.projections(
        input.id,
      )).map((p) => p.transactionId).toSet();
      await service.deleteActivity(
        DeleteInvestmentActivityCommand(id: input.id),
      );
      expect(await repository.activity(input.id), isNull);
      await container
          .read(transactionRunnerProvider)
          .run(() => replacement.apply(BackupTables.all.toSet()));
      expect(
        (await repository.product(product.id))!.exchange,
        SecurityExchange.sse,
      );
      expect(
        (await repository.projections(
          input.id,
        )).map((p) => p.transactionId).toSet(),
        projectionIds,
      );
      expect(
        (await repository.snapshot()).holdings
            .firstWhere((h) => h.key == opening.key)
            .cost,
        100000,
      );
      final loaded = (await repository.activity(input.id))!;
      expect(loaded.settlement!.externalAmount.minorUnits, 703500);
      expect(loaded.settlement!.platformAmount.minorUnits, 100500);
      expect(loaded.settlement!.rates.rateFor(Currency.usd).toString(), '7');
      await service.deleteActivity(
        DeleteInvestmentActivityCommand(id: input.id),
      );
      expect(
        (await container
                .read(accountQueryServiceProvider)
                .findAccountById(card.id))!
            .balance
            .minorUnits,
        1000000,
      );
      expect(
        (await repository.snapshot()).accounts
            .firstWhere((a) => a.currency == Currency.usd)
            .balance
            .minorUnits,
        0,
      );
    },
  );

  test(
    'opening corrections preserve cash and reject nonexistent books even without ledger postings',
    () async {
      final original = await repository.activity('opening');
      final corrected = InvestmentActivityDraft(
        id: 'opening',
        key: key,
        bookId: Book.dailyId,
        kind: InvestmentActivityKind.opening,
        occurredAt: original!.occurredAt,
        quantity: 100000000,
        amount: cash(100000),
        fee: cash(0),
        rates: rates(),
      );
      await saveActivity(corrected, revise: true);
      expect(await balance(), 300000);
      expect((await repository.snapshot()).holdings.single.cost, 100000);
      final current = (await repository.activity('opening'))!;
      await saveActivity(
        InvestmentActivityDraft(
          id: current.id,
          key: key,
          bookId: current.bookId,
          kind: current.kind,
          occurredAt: current.occurredAt,
          quantity: 100000000,
          amount: cash(120000),
          fee: cash(0),
          rates: rates(),
        ),
        revise: true,
      );
      expect(await balance(), 320000);
      expect((await repository.snapshot()).holdings.single.cost, 120000);
      await expectLater(
        saveActivity(
          InvestmentActivityDraft(
            id: 'bad-book',
            key: key,
            bookId: 'missing',
            kind: InvestmentActivityKind.bonus,
            occurredAt: DateTime(2026, 1, 2),
            quantity: 1000000,
            amount: cash(0),
            fee: cash(0),
            rates: rates(),
          ),
        ),
        throwsA(isA<BusinessException>()),
      );
      expect(await repository.activity('bad-book'), isNull);
    },
  );

  test(
    'outer failure after ledger persistence rolls back both domains',
    () async {
      final failing = InvestmentHoldingAppService(
        repository: repository,
        projectionStore: repository,
        ledger: service.ledger,
        runner: _FailAfterBody(service.runner),
        baseCurrency: Currency.cny,
      );
      final count = await transactionCount();
      await expectLater(
        saveActivity(
          activity('failed-fee', InvestmentActivityKind.fee, 0, 500),
          target: failing,
        ),
        throwsStateError,
      );
      expect(await repository.activity('failed-fee'), null);
      expect(await transactionCount(), count);
      expect(await balance(), 200000);
    },
  );
}

class _FailAfterBody implements TransactionRunner {
  _FailAfterBody(this.delegate);
  final TransactionRunner delegate;
  @override
  Future<T> run<T>(Future<T> Function() body) => delegate.run(() async {
    await body();
    throw StateError('Injected failure after ledger and holding persistence.');
  });
}

class _FailAfterPosting implements InvestmentLedgerPort {
  const _FailAfterPosting(this.delegate);
  final InvestmentLedgerPort delegate;
  @override
  Future<String> createAccount(
    String name,
    Currency currency,
    Money cash,
    BookingRates rates,
  ) => delegate.createAccount(name, currency, cash, rates);
  @override
  Future<void> setArchived(String id, bool archived) =>
      delegate.setArchived(id, archived);
  @override
  Future<InvestmentLedgerFacts> settlementFacts({
    required String bookId,
    required String accountId,
    String? externalAccountId,
  }) => delegate.settlementFacts(
    bookId: bookId,
    accountId: accountId,
    externalAccountId: externalAccountId,
  );
  @override
  Future<void> delete(String id) => delegate.delete(id);
  @override
  Future<String> post(InvestmentPosting posting) async {
    await delegate.post(posting);
    throw StateError('Injected failure after ledger persistence.');
  }
}

InvestmentProductDraft draftProduct(InvestmentProduct p) =>
    InvestmentProductDraft(
      id: p.id,
      code: p.code,
      name: p.name,
      currency: p.currency,
      kind: p.kind,
    );
