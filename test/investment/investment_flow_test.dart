import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/app/investment_providers.dart';
import 'package:smartflow/app/provider.dart';
import 'package:smartflow/application/investment/investment_service.dart';
import 'package:smartflow/application/investment/quote_query.dart';
import 'package:smartflow/application/ledger/ledger_command_api.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/feature/transaction/view_model/transaction_form/transaction_account_options.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';
import 'package:smartflow/infrastructure/database/database_provider.dart';
import 'package:smartflow/infrastructure/data_management/backup/drift_backup_gateway.dart';
import '../helper/backup_workflow.dart';

void main() {
  test('基金可从零期初申购，清仓后的单独扣款只记一笔费用，备注可更正并随备份恢复', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    final account = await container
        .read(accountAppServiceProvider)
        .createAccount(
          CreateAccountCommand(
            name: '基金账户',
            type: AccountType.asset,
            subtype: AccountSubtype.investment,
            profileKey: 'investment.account',
            openingBalance: Money.parse('100'),
          ),
        );
    final service = container.read(investmentServiceProvider);
    const p = (id: 'fund', name: '基金', code: '161001', market: 'fund');
    const key = (product: 'fund', venue: InvestmentVenue.fund);
    InvestmentEvent event(
      String id,
      InvestmentKind kind,
      int day, {
      int quantity = 0,
      int amount = 0,
      int fee = 0,
      String? note,
    }) => (
      id: id,
      book: Book.dailyId,
      product: p.id,
      venue: key.venue,
      kind: kind,
      time: DateTime(2026, 1, day),
      quantity: quantity,
      amount: amount,
      fee: fee,
      note: note,
    );
    final opening = event('open', InvestmentKind.opening, 1);
    await service.save(account.id, p, opening);
    final initial = await service.watch(account.id).first;
    expect(initial.portfolio.holdings[key], (quantity: 0, cost: 0));
    expect(initial.portfolio.isCurrent(key), isTrue);
    expect(initial.balance, 10000);
    expect(
      await (db.select(
        db.transactions,
      )..where((t) => t.ownerId.equals('open'))).get(),
      isEmpty,
    );
    await expectLater(
      service.save(account.id, p, event('another', InvestmentKind.opening, 2)),
      throwsFormatException,
    );
    await expectLater(
      service.save(
        account.id,
        p,
        event('open', InvestmentKind.opening, 1, amount: 100),
        previous: opening,
      ),
      throwsFormatException,
    );
    await service.save(
      account.id,
      p,
      event('buy', InvestmentKind.buy, 2, quantity: 1000000, amount: 1000),
    );
    final bought = await service.watch(account.id).first;
    expect(bought.portfolio.holdings[key], (quantity: 1000000, cost: 1000));
    expect(bought.portfolio.isCurrent(key), isTrue);
    await service.save(
      account.id,
      p,
      event('sell', InvestmentKind.sell, 2, quantity: 1000000, amount: 1000),
    );
    final original = event('fee', InvestmentKind.holdingFee, 3, fee: 125);
    await service.save(account.id, p, original);
    final edited = event(
      'fee',
      InvestmentKind.holdingFee,
      3,
      fee: 125,
      note: '基金托管费',
    );
    await service.save(account.id, p, edited, previous: original);
    final state = await service.watch(account.id).first;
    expect(state.portfolio.holdings[key], (quantity: 0, cost: 0));
    expect(state.portfolio.isCurrent(key), isFalse);
    expect(state.balance, 9875);
    final tx = await (db.select(
      db.transactions,
    )..where((t) => t.ownerId.equals('fee'))).getSingle();
    expect(tx.note, edited.note);
    final cat =
        await (db.select(db.accounts)
              ..where((a) => a.systemKey.equalsValue(SystemKey.investmentCost)))
            .getSingle();
    final entries = await (db.select(
      db.entries,
    )..where((e) => e.transactionId.equals(tx.id))).get();
    expect(
      entries.map((e) => e.accountId),
      unorderedEquals([cat.id, account.id]),
    );
    expect(entries.map((e) => e.amountMinor), everyElement(125));
    final snapshot = await DriftBackupGateway(db).readSnapshot();
    final copy = AppDatabase(NativeDatabase.memory());
    addTearDown(copy.close);
    await replaceBackupSnapshot(DriftBackupGateway(copy), snapshot);
    expect(
      (await (copy.select(
        copy.investmentActivities,
      )..where((r) => r.id.equals('fee'))).getSingle()).note,
      '基金托管费',
    );
    expect(
      (await service.watchHoldingActivities(account.id, key).first).first,
      edited,
    );
    await service.remove(account.id, edited);
    expect((await service.watch(account.id).first).balance, 10000);
  });
  test('送转、配股、红利与补扣税；更正日期和删除不改变成交事实', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final c = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(() async {
      c.dispose();
      await db.close();
    });
    final account = await c
        .read(accountAppServiceProvider)
        .createAccount(
          CreateAccountCommand(
            name: '股票账户',
            type: AccountType.asset,
            subtype: AccountSubtype.investment,
            profileKey: 'investment.account',
            openingBalance: Money.parse('8000'),
          ),
        );
    final svc = c.read(investmentServiceProvider);
    const p = (id: 'p', name: '股票', code: '000001', market: 'sz');
    InvestmentEvent event(
      String id,
      InvestmentKind k,
      int day, {
      int shares = 0,
      int yuan = 0,
      int fee = 0,
    }) => (
      id: id,
      product: p.id,
      kind: k,
      venue: InvestmentVenue.mainland,
      book: Book.dailyId,
      time: DateTime(2025, 1, day),
      quantity: shares * 1000000,
      amount: yuan * 100,
      fee: fee * 100,
      note: null,
    );
    Future<InvestmentActivityRow> row(String id) => (db.select(
      db.investmentActivities,
    )..where((r) => r.id.equals(id))).getSingle();
    final open = event(
      'open',
      InvestmentKind.opening,
      1,
      shares: 1000,
      yuan: 10000,
    );
    final sale = event(
      'sale',
      InvestmentKind.sell,
      4,
      shares: 600,
      yuan: 7200,
      fee: 5,
    );
    final bonus = event('bonus', InvestmentKind.bonus, 2, shares: 200);
    await svc.save(account.id, p, open);
    await svc.save(account.id, p, sale);
    expect((await row('sale')).saleBasisMinor, 600000);
    final before = await svc.watch(account.id).first;
    Future<String> feePostingId() async =>
        (await db
                .customSelect(
                  "SELECT t.id FROM transactions t JOIN entries e ON e.transaction_id = t.id JOIN accounts a ON a.id = e.account_id WHERE t.owner_id = 'sale' AND a.system_key = ?",
                  variables: [Variable(SystemKey.investmentCost.name)],
                )
                .getSingle())
            .read<String>('id');
    final originalFee = await feePostingId();
    await svc.save(account.id, p, bonus);
    final after = await svc.watch(account.id).first;
    expect((await row('sale')).saleBasisMinor, 500000);
    expect(await feePostingId(), originalFee);
    expect(after.balance - before.balance, 100000);
    expect(
      after.balance - after.portfolio.cost,
      before.balance - before.portfolio.cost,
    );
    final later = event('bonus', InvestmentKind.bonus, 5, shares: 200);
    await svc.save(account.id, p, later, previous: bonus);
    expect((await row('sale')).saleBasisMinor, 600000);
    await svc.remove(account.id, later);
    expect((await row('sale')).costAfterMinor, 400000);
    await expectLater(
      svc.remove(account.id, open),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'conflicting sale',
          contains('sale'),
        ),
      ),
    );
    expect((await row('open')).costAfterMinor, 1000000);
    await svc.save(
      account.id,
      p,
      event('rights', InvestmentKind.rights, 5, shares: 100, yuan: 800, fee: 2),
    );
    await svc.save(
      account.id,
      p,
      event('div', InvestmentKind.dividend, 6, yuan: 100, fee: 10),
    );
    await svc.save(
      account.id,
      p,
      event('tax', InvestmentKind.holdingFee, 7, fee: 3),
    );
    final last = await row('tax');
    expect(last.quantityAfterMicros, 500000000);
    expect(last.costAfterMinor, 480000);
    expect((await svc.watch(account.id).first).balance - before.balance, 8500);
    expect((await row('sale')).amountMinor, 720000);
    expect((await row('sale')).feeMinor, 500);
  });
  test('transfers use cash, not the investment account book balance', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final c = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(() async {
      c.dispose();
      await db.close();
    });
    final accounts = c.read(accountAppServiceProvider);
    final investment = await accounts.createAccount(
      CreateAccountCommand(
        name: '投资',
        type: AccountType.asset,
        subtype: AccountSubtype.investment,
        profileKey: 'investment.account',
        openingBalance: Money.parse('2000'),
      ),
    );
    final fund = await accounts.createAccount(
      CreateAccountCommand(
        name: '银行卡',
        type: AccountType.asset,
        subtype: AccountSubtype.fund,
        profileKey: 'ledger.fund',
      ),
    );
    final options = TransactionAccountOptions.fromAccounts([fund, investment]);
    expect(options.transferAccounts, contains(investment));
    for (final items in [
      options.fundAccounts,
      options.settlementAccounts,
      options.expenseSettlementAccounts,
    ]) {
      expect(items, isNot(contains(investment)));
    }
    final service = c.read(investmentServiceProvider);
    const product = (id: 'p', name: '持仓', code: '000001', market: 'sz');
    final time = DateTime(2026, 1, 1);
    await service.save(investment.id, product, (
      id: 'open',
      book: Book.dailyId,
      product: 'p',
      venue: InvestmentVenue.mainland,
      kind: InvestmentKind.opening,
      time: time,
      quantity: 1000000,
      amount: 800000,
      fee: 0,
      note: null,
    ));
    final posting = c.read(transactionPostingAppServiceProvider);
    Future<PostedTransactionResult> transfer(
      String from,
      String to,
      String amount,
    ) => posting.createTransfer(
      CreateTransferCommand.simple(
        fromAccountId: from,
        toAccountId: to,
        amount: Money.parse(amount),
        occurredAt: time,
      ),
    );
    expect((await service.watch(investment.id).first).balance, 1000000);
    await expectLater(
      transfer(investment.id, fund.id, '5000'),
      throwsA(isA<BusinessException>()),
    );
    expect((await service.watch(investment.id).first).balance, 1000000);
    await transfer(investment.id, fund.id, '2000');
    expect((await service.watch(investment.id).first).balance, 800000);
    final incoming = await transfer(fund.id, investment.id, '100');
    await transfer(investment.id, fund.id, '100');
    await expectLater(
      c
          .read(transactionEditAppServiceProvider)
          .deleteTransaction(
            DeleteTransactionCommand(transactionId: incoming.transactionId),
          ),
      throwsA(isA<BusinessException>()),
    );
    expect((await service.watch(investment.id).first).balance, 800000);
  });
  test(
    'partial sale, retroactive cost correction, rollback and deletion reconcile to ledger',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final c = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(() async {
        c.dispose();
        await db.close();
      });
      final account = await c
          .read(accountAppServiceProvider)
          .createAccount(
            CreateAccountCommand(
              name: '投资',
              type: AccountType.asset,
              subtype: AccountSubtype.investment,
              profileKey: 'investment.account',
              openingBalance: Money.parse('1000'),
            ),
          );
      final service = c.read(investmentServiceProvider);
      const p = (id: 'p', name: '样本', code: '000001', market: 'sz');
      InvestmentEvent event(
        String id,
        InvestmentKind kind,
        int n,
        int amount,
        int fee,
        int day,
      ) => (
        id: id,
        book: Book.dailyId,
        product: 'p',
        venue: InvestmentVenue.mainland,
        kind: kind,
        time: DateTime(2025, 1, day),
        quantity: n * 1000000,
        amount: amount * 100,
        fee: fee * 100,
        note: null,
      );
      final opening = event('open', InvestmentKind.opening, 300, 3600, 0, 1);
      final sale = event('sale', InvestmentKind.sell, 100, 1500, 10, 2);
      await expectLater(
        service.save(account.id, (
          id: p.id,
          name: p.name,
          code: ' ',
          market: p.market,
        ), opening),
        throwsFormatException,
      );
      await service.save(account.id, p, opening);
      await expectLater(
        service.editProduct(
          account.id,
          p,
          name: p.name,
          code: ' ',
          market: p.market,
        ),
        throwsFormatException,
      );
      await service.save(account.id, p, sale);
      expect(
        (await service.watchHoldingActivities(account.id, (
          product: 'p',
          venue: InvestmentVenue.mainland,
        )).first).map((e) => e.id),
        ['sale', 'open'],
      );
      expect(
        await service.watchHoldingActivities(account.id, (
          product: 'p',
          venue: InvestmentVenue.fund,
        )).first,
        isEmpty,
      );
      var state = await service.watch(account.id).first;
      expect(state.portfolio.cost, 240000);
      expect(state.balance, 489000);
      Future<int> saleBasis() async => (await (db.select(
        db.investmentActivities,
      )..where((r) => r.id.equals('sale'))).getSingle()).saleBasisMinor;
      expect(await saleBasis(), 120000);
      await service.save(
        account.id,
        p,
        event('open', InvestmentKind.opening, 300, 3900, 0, 1),
        previous: opening,
      );
      state = await service.watch(account.id).first;
      expect(state.portfolio.cost, 260000);
      expect(await saleBasis(), 130000);
      expect(state.balance - state.portfolio.cost, 249000);
      final bad = event('bad', InvestmentKind.sell, 201, 200, 0, 3);
      await expectLater(
        service.save(account.id, p, bad),
        throwsFormatException,
      );
      expect(await db.select(db.investmentActivities).get(), hasLength(2));
      await service.remove(account.id, sale);
      state = await service.watch(account.id).first;
      expect(state.balance, 490000);
      expect(state.portfolio.cost, 390000);
      final source = DriftBackupGateway(db);
      final beforeEdit = await source.readSnapshot();
      await service.editProduct(
        account.id,
        p,
        name: '修正后的产品名称',
        code: '000002',
        market: 'sz',
      );
      final snapshot = await source.readSnapshot();
      expect(snapshot.rows('transactions'), beforeEdit.rows('transactions'));
      final restoredDb = AppDatabase(NativeDatabase.memory());
      final restored = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(restoredDb)],
      );
      addTearDown(() async {
        restored.dispose();
        await restoredDb.close();
      });
      await replaceBackupSnapshot(DriftBackupGateway(restoredDb), snapshot);
      final copy = await restored
          .read(investmentServiceProvider)
          .watch(account.id)
          .first;
      expect(copy.products['p']!.code, '000002');
      expect(copy.portfolio.cost, state.portfolio.cost);
      expect(copy.balance, state.balance);
      expect(copy.portfolio.holdings, state.portfolio.holdings);
    },
  );
  test(
    'reading never fetches, explicit overlapping refreshes coalesce, stale value survives data-source failure',
    () async {
      var now = DateTime.utc(2026, 1, 1);
      final source = _Source(() => now);
      final cache = QuoteQuery(
        [source],
        now: () => now,
        spacing: Duration.zero,
      );
      const key = (market: 'fund', code: '110011');
      expect(cache.cached(key), isNull);
      expect(source.calls, 0);
      await Future.wait([
        cache.getQuotes([key]).single,
        cache.getQuotes([key], forceRefresh: true).single,
      ]);
      expect(source.calls, 1);
      final first = cache.cached(key);
      expect(first!.price, Decimal.one);
      now = now.add(const Duration(minutes: 1));
      source.fail = true;
      final failed = await cache.getQuotes([key], forceRefresh: true).single;
      expect(failed.quote, first);
      expect(failed.failed, isTrue);
      expect(source.calls, 2);
      now = now.add(const Duration(days: 2));
      expect(cache.cached(key), isNull);
    },
  );
}

class _Source implements NavSource {
  _Source(this.now);
  final DateTime Function() now;
  int calls = 0;
  bool fail = false;
  @override
  String get name => 'source';
  @override
  String get limitGroup => name;
  @override
  Future<List<DailyPrice>> unitNavs(String code, DateRange range) async {
    calls++;
    if (fail) throw const FormatException('offline');
    return [(price: Decimal.one, day: quoteDay(now()))];
  }
}
