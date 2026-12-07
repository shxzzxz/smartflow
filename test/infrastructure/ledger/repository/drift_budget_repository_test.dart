import 'package:smartflow/core/money/currency.dart';
import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/ledger/budget/query/budget_query_service.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/time/month_key.dart';
import 'package:smartflow/domain/ledger/entity/budget.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_enum.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_budget_query_source.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_budget_repository.dart';

import '../../../helper/test_app_database.dart';

void main() {
  test('persists total and category budgets with month-local order', () async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final repository = DriftBudgetRepository(
      database,
      baseCurrency: Currency.usd,
    );
    final month = MonthKey(year: 2026, month: 8);

    await repository.save(
      Budget(
        id: 'total',
        month: month,
        amount: const Money(minorUnits: 200000, currency: Currency.usd),
        sortOrder: 0,
      ),
    );
    await repository.save(
      Budget(
        id: 'food',
        month: month,
        categoryId: 'food-category',
        amount: const Money(minorUnits: 100000, currency: Currency.usd),
        sortOrder: 1,
      ),
    );

    final saved = await repository.findByMonth(month);
    expect(saved.map((item) => item.id), ['total', 'food']);
    expect(
      saved.map((item) => item.amount.currency),
      everyElement(Currency.usd),
    );
    expect(
      (await repository.findById('food'))?.amount,
      const Money(minorUnits: 100000, currency: Currency.usd),
    );
    expect(
      (await repository.findByMonthAndCategory(month, null))?.amount,
      const Money(minorUnits: 200000, currency: Currency.usd),
    );
  });

  test(
    'budget query includes stats-excluded expense but excludes budget-excluded expense',
    () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await database.batch((batch) {
        batch.insertAll(database.accounts, [
          AccountsCompanion.insert(
            id: 'cash',
            name: '现金',
            accountType: AccountType.asset,
          ),
          AccountsCompanion.insert(
            id: 'food',
            name: '餐饮',
            accountType: AccountType.expense,
          ),
          AccountsCompanion.insert(
            id: 'lunch',
            name: '午餐',
            accountType: AccountType.expense,
            parentId: const Value('food'),
          ),
        ]);
        batch.insertAll(database.budgets, [
          BudgetsCompanion.insert(
            id: 'total-budget',
            monthKey: 202608,
            amountMinor: 200000,
          ),
          BudgetsCompanion.insert(
            id: 'lunch-budget',
            monthKey: 202608,
            accountId: const Value('lunch'),
            amountMinor: 50000,
            sortOrder: const Value(1),
          ),
        ]);
      });
      await _insertExpense(database, id: 'included', amount: 10000);
      await _insertExpense(
        database,
        id: 'previous-month',
        amount: 7000,
        occurredAt: DateTime(2026, 7, 5),
      );
      await _insertExpense(
        database,
        id: 'previous-year',
        amount: 9000,
        occurredAt: DateTime(2025, 8, 5),
      );
      await _insertExpense(
        database,
        id: 'stats-excluded',
        amount: 3000,
        excludedFromStats: true,
      );
      await _insertExpense(
        database,
        id: 'budget-excluded',
        amount: 5000,
        excludedFromBudget: true,
      );

      final snapshot = await DriftBudgetQuerySource(
        database,
      ).watchMonth(MonthKey(year: 2026, month: 8)).first;

      expect(snapshot.budgets, hasLength(2));
      expect(
        snapshot.categories.map((item) => item.id),
        containsAll(['food', 'lunch']),
      );
      expect(
        snapshot.dailyUsage
            .where((item) => item.categoryId == 'lunch')
            .fold<int>(0, (sum, item) => sum + item.amountMinor),
        13000,
      );
      expect(
        snapshot.previousMonthDailyUsage
            .where((item) => item.categoryId == 'lunch')
            .fold<int>(0, (sum, item) => sum + item.amountMinor),
        7000,
      );
      expect(
        snapshot.previousYearDailyUsage
            .where((item) => item.categoryId == 'lunch')
            .fold<int>(0, (sum, item) => sum + item.amountMinor),
        9000,
      );
    },
  );

  test(
    'parent category budget includes system-category interest from debt repayment',
    () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final interest =
          await (database.select(database.accounts)..where(
                (row) => row.systemKey.equalsValue(SystemKey.interestExpense),
              ))
              .getSingle();
      final otherId = interest.parentId!;
      await database.batch((batch) {
        batch.insertAll(database.accounts, [
          AccountsCompanion.insert(
            id: 'test-cash',
            name: '现金',
            accountType: AccountType.asset,
          ),
          AccountsCompanion.insert(
            id: 'test-loan',
            name: '借款',
            accountType: AccountType.liability,
          ),
        ]);
        batch.insertAll(database.budgets, [
          BudgetsCompanion.insert(
            id: 'total-budget',
            monthKey: 202608,
            amountMinor: 200000,
          ),
          BudgetsCompanion.insert(
            id: 'other-budget',
            monthKey: 202608,
            accountId: Value(otherId),
            amountMinor: 100000,
            sortOrder: const Value(1),
          ),
          BudgetsCompanion.insert(
            id: 'interest-budget',
            monthKey: 202608,
            accountId: Value(interest.id),
            amountMinor: 20000,
            sortOrder: const Value(2),
          ),
        ]);
      });
      await _insertDebtRepayment(
        database,
        id: 'repayment',
        principal: 10000,
        interest: 1234,
        interestAccountId: interest.id,
      );

      final source = DriftBudgetQuerySource(database);
      final snapshot = await source
          .watchMonth(MonthKey(year: 2026, month: 8))
          .first;
      expect(snapshot.categories.map((item) => item.id), contains(interest.id));
      expect(
        snapshot.dailyUsage
            .singleWhere((item) => item.categoryId == interest.id)
            .amountMinor,
        1234,
      );

      final report = await BudgetQueryServiceImpl(
        source,

        baseCurrency: Currency.cny,
      ).watchMonthlyReport(MonthKey(year: 2026, month: 8)).first;
      expect(report.totalBudget?.spent.minorUnits, 1234);
      final group = report.categoryGroups.single;
      expect(group.name, '其他');
      expect(group.rootBudget?.spent.minorUnits, 1234);
      expect(group.childBudgets.single.name, '利息');
      expect(group.childBudgets.single.spent.minorUnits, 1234);
    },
  );
}

Future<void> _insertExpense(
  AppDatabase database, {
  required String id,
  required int amount,
  DateTime? occurredAt,
  bool excludedFromStats = false,
  bool excludedFromBudget = false,
}) async {
  final effectiveOccurredAt = occurredAt ?? DateTime(2026, 8, 5);
  await database
      .into(database.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: id,
          businessPurpose: BusinessPurpose.dailyExpense,
          occurredAt: effectiveOccurredAt,
          postedAt: effectiveOccurredAt,
          primaryAmountMinor: amount,
          baseAmountMinor: amount,
          isExcludedFromStats: Value(excludedFromStats),
          isExcludedFromBudget: Value(excludedFromBudget),
          sourceKind: SourceKind.manual,
        ),
      );
  await database.batch((batch) {
    batch.insertAll(database.entries, [
      EntriesCompanion.insert(
        id: '$id-expense',
        transactionId: id,
        accountId: 'lunch',
        direction: EntryDirection.debit,
        amountMinor: amount,
        baseAmountMinor: amount,
      ),
      EntriesCompanion.insert(
        id: '$id-cash',
        transactionId: id,
        accountId: 'cash',
        direction: EntryDirection.credit,
        amountMinor: amount,
        baseAmountMinor: amount,
      ),
    ]);
  });
}

Future<void> _insertDebtRepayment(
  AppDatabase database, {
  required String id,
  required int principal,
  required int interest,
  required String interestAccountId,
}) async {
  final occurredAt = DateTime(2026, 8, 5);
  await database
      .into(database.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: id,
          businessPurpose: BusinessPurpose.debtRepayment,
          occurredAt: occurredAt,
          postedAt: occurredAt,
          primaryAmountMinor: principal + interest,
          baseAmountMinor: principal + interest,
          sourceKind: SourceKind.manual,
        ),
      );
  await database.batch((batch) {
    batch.insertAll(database.entries, [
      EntriesCompanion.insert(
        id: '$id-principal',
        transactionId: id,
        accountId: 'test-loan',
        direction: EntryDirection.debit,
        amountMinor: principal,
        baseAmountMinor: principal,
      ),
      EntriesCompanion.insert(
        id: '$id-interest',
        transactionId: id,
        accountId: interestAccountId,
        direction: EntryDirection.debit,
        amountMinor: interest,
        baseAmountMinor: interest,
      ),
      EntriesCompanion.insert(
        id: '$id-cash',
        transactionId: id,
        accountId: 'test-cash',
        direction: EntryDirection.credit,
        amountMinor: principal + interest,
        baseAmountMinor: principal + interest,
      ),
    ]);
  });
}
