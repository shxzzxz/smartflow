import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_enum.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';
import 'package:smartflow/infrastructure/database/builtin_data.dart';
import 'package:smartflow/domain/analytics/entity/asset_view.dart';
import 'package:smartflow/domain/analytics/valobj/initial_asset_view_groups.dart';
import 'package:smartflow/infrastructure/analytics/repository/drift_asset_view_repository.dart';
import 'package:smartflow/shared/account_profile/account_profile_kind.dart';
import 'package:smartflow/infrastructure/credit/repository/drift_installment_product_repository.dart';
import 'package:smartflow/domain/credit/entity/installment_product.dart';
import 'package:smartflow/domain/credit/valobj/installment_enums.dart';
import 'package:smartflow/domain/credit/valobj/installment_stage_rule.dart';

import '../../helper/test_app_database.dart';

void main() {
  test(
    'investment categories are second-level children on fresh databases and v21 upgrades',
    () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final keys = [
        SystemKey.capitalGain,
        SystemKey.capitalLoss,
        SystemKey.investmentDividend,
        SystemKey.investmentExpense,
      ];
      Future<void> checkParents() async {
        final children = await (database.select(
          database.accounts,
        )..where((row) => row.systemKey.isInValues(keys))).get();
        expect(children, hasLength(4));
        for (final child in children) {
          final parent = await (database.select(
            database.accounts,
          )..where((row) => row.id.equals(child.parentId!))).getSingle();
          expect(
            parent.name,
            child.accountType == AccountType.income ? '投资收益' : '投资理财',
          );
          expect(parent.accountType, child.accountType);
          expect(parent.parentId, isNull);
          expect(parent.systemKey, isNull);
        }
      }

      await checkParents();
      final ids =
          (await (database.select(
                database.accounts,
              )..where((row) => row.systemKey.isInValues(keys))).get())
              .map((row) => row.id)
              .toSet();
      await (database.update(database.accounts)
            ..where((row) => row.systemKey.isInValues(keys)))
          .write(const AccountsCompanion(parentId: Value(null)));
      await (database.update(database.appMetadata)
            ..where((row) => row.key.equals(builtinDataVersionKey)))
          .write(const AppMetadataCompanion(value: Value('21')));
      await ensureBuiltinData(database);
      await checkParents();
      expect(
        (await (database.select(
              database.accounts,
            )..where((row) => row.systemKey.isInValues(keys))).get())
            .map((row) => row.id)
            .toSet(),
        ids,
      );
    },
  );
  test('seeds haircut and beauty as ordinary children of home life', () async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final home =
        await (database.select(database.accounts)..where(
              (row) =>
                  row.name.equals('居家生活') &
                  row.accountType.equalsValue(AccountType.expense),
            ))
            .getSingle();
    final children =
        await (database.select(database.accounts)..where(
              (row) =>
                  row.parentId.equals(home.id) & row.name.isIn(['理发', '美容']),
            ))
            .get();
    expect(children.map((child) => child.name).toSet(), {'理发', '美容'});
    expect(
      children.every(
        (child) =>
            child.accountType == AccountType.expense &&
            child.systemKey == null &&
            child.source == AccountSource.builtin,
      ),
      isTrue,
    );
    expect(
      await (database.select(
        database.accounts,
      )..where((row) => row.name.equals('个人护理'))).get(),
      isEmpty,
    );
  });

  test(
    'v16 upgrade reuses existing children and does not recreate later deletions',
    () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final home = await (database.select(
        database.accounts,
      )..where((row) => row.name.equals('居家生活'))).getSingle();
      final haircut =
          await (database.select(database.accounts)..where(
                (row) => row.parentId.equals(home.id) & row.name.equals('理发'),
              ))
              .getSingle();
      await (database.update(
        database.accounts,
      )..where((row) => row.id.equals(haircut.id))).write(
        const AccountsCompanion(
          source: Value(AccountSource.user),
          sortOrder: Value(900),
        ),
      );
      await (database.delete(database.accounts)..where(
            (row) => row.parentId.equals(home.id) & row.name.equals('美容'),
          ))
          .go();
      await (database.update(database.appMetadata)
            ..where((row) => row.key.equals(builtinDataVersionKey)))
          .write(const AppMetadataCompanion(value: Value('16')));
      await ensureBuiltinData(database);
      final reused = await (database.select(
        database.accounts,
      )..where((row) => row.id.equals(haircut.id))).getSingle();
      expect(reused.source, AccountSource.user);
      expect(reused.sortOrder, 900);
      final beauty =
          await (database.select(database.accounts)..where(
                (row) => row.parentId.equals(home.id) & row.name.equals('美容'),
              ))
              .getSingle();
      expect(beauty.sortOrder, greaterThan(reused.sortOrder));
      expect(beauty.iconKey, 'builtin:category:rounded-line:skincare');
      await (database.delete(
        database.accounts,
      )..where((row) => row.id.equals(beauty.id))).go();
      await ensureBuiltinData(database);
      expect(
        await (database.select(
          database.accounts,
        )..where((row) => row.id.equals(beauty.id))).get(),
        isEmpty,
      );
      expect(
        await (database.select(database.accounts)..where(
              (row) => row.parentId.equals(home.id) & row.name.equals('美容'),
            ))
            .get(),
        isEmpty,
      );
    },
  );

  test('v16 upgrade does not restore a deleted home-life parent', () async {
    final database = createTestDatabase();
    addTearDown(database.close);
    final home = await (database.select(
      database.accounts,
    )..where((row) => row.name.equals('居家生活'))).getSingle();
    await (database.delete(
      database.accounts,
    )..where((row) => row.parentId.equals(home.id))).go();
    await (database.delete(
      database.accounts,
    )..where((row) => row.id.equals(home.id))).go();
    await (database.update(database.appMetadata)
          ..where((row) => row.key.equals(builtinDataVersionKey)))
        .write(const AppMetadataCompanion(value: Value('16')));
    await ensureBuiltinData(database);
    expect(
      await (database.select(
        database.accounts,
      )..where((row) => row.name.isIn(['居家生活', '理发', '美容']))).get(),
      isEmpty,
    );
  });

  test('seeds default prepaid and deferred income accounts', () async {
    final database = createTestDatabase();
    addTearDown(database.close);

    final prepaid =
        await (database.select(database.accounts)..where(
              (row) => row.accountProfileKey.equals(
                AccountProfileKind.prepaidExpense.key,
              ),
            ))
            .getSingle();
    final deferred =
        await (database.select(database.accounts)..where(
              (row) => row.accountProfileKey.equals(
                AccountProfileKind.deferredIncome.key,
              ),
            ))
            .getSingle();

    final view = (await DriftAssetViewRepository(
      database,
    ).findView(AssetView.defaultId))!;
    expect(view.accountIds, containsAll([prepaid.id, deferred.id]));
    expect(prepaid.name, '通用预付');
    expect(prepaid.accountType, AccountType.asset);
    expect(prepaid.accountSubtype, AccountSubtype.prepaidExpense);
    expect(
      view.groupIdFor(prepaid.id),
      initialAssetViewGroupIdForProfile(AccountProfileKind.prepaidExpense),
    );
    expect(prepaid.source, AccountSource.builtin);

    expect(deferred.name, '通用预收');
    expect(deferred.accountType, AccountType.liability);
    expect(deferred.accountSubtype, AccountSubtype.deferredIncome);
    expect(
      view.groupIdFor(deferred.id),
      initialAssetViewGroupIdForProfile(AccountProfileKind.deferredIncome),
    );
    expect(deferred.source, AccountSource.builtin);
  });

  test(
    'v13 upgrade adds missing default accounts and preserves view configuration',
    () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final repository = DriftAssetViewRepository(database);
      final original = (await repository.findView(AssetView.defaultId))!;
      final prepaidGroupId = initialAssetViewGroupIdForProfile(
        AccountProfileKind.prepaidExpense,
      );
      final deferredGroupId = initialAssetViewGroupIdForProfile(
        AccountProfileKind.deferredIncome,
      );
      await repository.save(
        original
            .renameGroup(prepaidGroupId, '我的预付')
            .deleteGroup(deferredGroupId),
      );
      await (database.delete(database.accounts)..where(
            (row) => row.accountProfileKey.isIn([
              AccountProfileKind.prepaidExpense.key,
              AccountProfileKind.deferredIncome.key,
            ]),
          ))
          .go();
      await (database.update(database.appMetadata)
            ..where((row) => row.key.equals(builtinDataVersionKey)))
          .write(const AppMetadataCompanion(value: Value('13')));
      await ensureBuiltinData(database);
      final view = (await repository.findView(AssetView.defaultId))!;
      expect(
        view.groups.firstWhere((group) => group.id == prepaidGroupId).name,
        '我的预付',
      );
      expect(view.groups.any((group) => group.id == deferredGroupId), isFalse);
      expect(view.accountIds, original.accountIds);
      final accounts =
          await (database.select(database.accounts)
                ..where(
                  (row) => row.accountProfileKey.isIn([
                    AccountProfileKind.prepaidExpense.key,
                    AccountProfileKind.deferredIncome.key,
                  ]),
                )
                ..orderBy([(row) => OrderingTerm.asc(row.name)]))
              .get();
      expect(accounts.map((account) => account.name), ['通用预付', '通用预收']);
      expect(view.groupIdFor(accounts.first.id), prepaidGroupId);
      expect(view.groupIdFor(accounts.last.id), isNull);
    },
  );

  test(
    'v13 upgrade reuses existing deferral accounts when creating the default view',
    () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      const prepaidGroupId = 'builtin-account-group-prepaid-expense';
      const deferredGroupId = 'builtin-account-group-deferred-income';

      await (database.delete(database.accounts)..where(
            (row) =>
                row.accountProfileKey.equals(
                  AccountProfileKind.prepaidExpense.key,
                ) |
                row.accountProfileKey.equals(
                  AccountProfileKind.deferredIncome.key,
                ),
          ))
          .go();
      await database
          .into(database.accounts)
          .insert(
            AccountsCompanion.insert(
              id: 'existing-prepaid',
              name: '我的预付',
              accountType: AccountType.asset,
              accountSubtype: const Value(AccountSubtype.prepaidExpense),
              accountProfileKey: Value(AccountProfileKind.prepaidExpense.key),
            ),
          );
      await database.delete(database.assetViews).go();
      await (database.update(database.appMetadata)
            ..where((row) => row.key.equals(builtinDataVersionKey)))
          .write(const AppMetadataCompanion(value: Value('13')));

      await ensureBuiltinData(database);

      final prepaidAccounts =
          await (database.select(database.accounts)..where(
                (row) => row.accountProfileKey.equals(
                  AccountProfileKind.prepaidExpense.key,
                ),
              ))
              .get();
      expect(prepaidAccounts, hasLength(1));
      expect(prepaidAccounts.single.id, 'existing-prepaid');
      final view = (await DriftAssetViewRepository(
        database,
      ).findView(AssetView.defaultId))!;
      expect(view.groupIdFor(prepaidAccounts.single.id), prepaidGroupId);

      final deferred =
          await (database.select(database.accounts)..where(
                (row) => row.accountProfileKey.equals(
                  AccountProfileKind.deferredIncome.key,
                ),
              ))
              .getSingle();
      expect(deferred.name, '通用预收');
      expect(view.groupIdFor(deferred.id), deferredGroupId);
    },
  );

  test(
    'v11 template upgrade retires old combination and preserves existing edits',
    () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final repository = DriftInstallmentProductRepository(database);
      final base = (await repository.find('builtin-loan-equal-installment'))!;
      await repository.save(
        InstallmentProduct(
          id: 'builtin-loan-interest-then-installment',
          name: '先息后本转等额本息',
          stages: const [
            InstallmentStageRule.repayment(
              id: 'retired-template-stage',
              method: InstallmentRepaymentMethod.interestFirst,
              intervalMonths: 1,
              ratePeriod: InterestRatePeriod.annual,
              accrual: InterestAccrualMethod.monthly,
            ),
          ],
          createdAt: DateTime(2026),
        ),
      );
      await (database.update(database.installmentProducts)
            ..where((p) => p.id.equals(base.id)))
          .write(const InstallmentProductsCompanion(name: Value('我的模板')));
      await repository.delete('builtin-loan-equal-principal');
      await repository.delete('builtin-loan-interest-first');
      await (database.update(database.appMetadata)
            ..where((row) => row.key.equals(builtinDataVersionKey)))
          .write(const AppMetadataCompanion(value: Value('11')));
      await ensureBuiltinData(database);
      expect((await repository.find(base.id))!.name, '我的模板');
      expect(
        (await repository.find(
          'builtin-loan-interest-then-installment',
        ))!.archived,
        isTrue,
      );
      expect(
        (await repository.find('builtin-loan-equal-principal'))!.name,
        '等额本金',
      );
      expect(
        (await repository.find('builtin-loan-interest-first'))!.name,
        '先息后本',
      );
    },
  );
  test(
    'seeds ordinary loan products once without per-loan parameters',
    () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      final repository = DriftInstallmentProductRepository(database);
      final products = await repository.list();
      expect(
        products.map((p) => p.name),
        unorderedEquals(['等额本息', '等额本金', '一次性手续费', '先息后本', '国家助学贷款']),
      );
      for (final product in products) {
        product.validate();
      }
      final stages = await database
          .select(database.installmentProductStageConfigs)
          .get();
      expect(stages, hasLength(7));
      expect(
        stages.map((stage) => stage.productId).toSet(),
        products.map((product) => product.id).toSet(),
      );
      expect(
        await database.select(database.installmentStageConfigs).get(),
        isEmpty,
      );
      await repository.delete(products.first.id);
      await ensureBuiltinData(database);
      expect(await repository.find(products.first.id), isNull);
      expect(await repository.list(), hasLength(4));
    },
  );
  test(
    'default view initializes existing receivable and payable profile groups',
    () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await database
          .into(database.accounts)
          .insert(
            AccountsCompanion.insert(
              id: 'receivable',
              name: 'Receivable',
              accountType: AccountType.asset,
              accountSubtype: const Value(AccountSubtype.receivable),
              accountProfileKey: const Value('ledger.receivable'),
            ),
          );
      await database
          .into(database.accounts)
          .insert(
            AccountsCompanion.insert(
              id: 'payable',
              name: 'Payable',
              accountType: AccountType.liability,
              accountSubtype: const Value(AccountSubtype.payable),
              accountProfileKey: const Value('ledger.payable'),
            ),
          );
      await (database.update(database.appMetadata)
            ..where((row) => row.key.equals(builtinDataVersionKey)))
          .write(const AppMetadataCompanion(value: Value('9')));

      await database.delete(database.assetViews).go();
      await ensureBuiltinData(database);
      await ensureBuiltinData(database);

      final receivable = await (database.select(
        database.accounts,
      )..where((row) => row.id.equals('receivable'))).getSingle();
      final payable = await (database.select(
        database.accounts,
      )..where((row) => row.id.equals('payable'))).getSingle();
      final view = (await DriftAssetViewRepository(
        database,
      ).findView(AssetView.defaultId))!;
      expect(view.accountIds, containsAll([receivable.id, payable.id]));
      expect(
        view.groupIdFor(receivable.id),
        initialAssetViewGroupIdForProfile(AccountProfileKind.receivable),
      );
      expect(
        view.groupIdFor(payable.id),
        initialAssetViewGroupIdForProfile(AccountProfileKind.payable),
      );
    },
  );

  test('v12 renames advance compensation classification', () async {
    final database = createTestDatabase();
    addTearDown(database.close);
    await database.customStatement(
      "UPDATE accounts SET name = '垫付补偿收入' "
      "WHERE system_key = 'advanceCompensationIncome'",
    );
    await (database.update(database.appMetadata)
          ..where((row) => row.key.equals(builtinDataVersionKey)))
        .write(const AppMetadataCompanion(value: Value('12')));

    await ensureBuiltinData(database);

    final name = await database
        .customSelect(
          "SELECT name FROM accounts "
          "WHERE system_key = 'advanceCompensationIncome'",
        )
        .getSingle();
    expect(name.read<String>('name'), '垫付补偿');
  });

  test('v14 upgrade repairs built-in category icon mappings', () async {
    final database = createTestDatabase();
    addTearDown(database.close);
    const mappings = [
      (
        name: '早餐',
        type: AccountType.expense,
        oldIcon: 'cup-line',
        icon: 'breakfast',
      ),
      (
        name: '食材生鲜',
        type: AccountType.expense,
        oldIcon: 'cabbage',
        icon: 'fresh-food',
      ),
      (
        name: '日用品',
        type: AccountType.expense,
        oldIcon: 'shopping',
        icon: 'daily-supplies',
      ),
      (
        name: '水电燃',
        type: AccountType.expense,
        oldIcon: 'flashlight-line',
        icon: 'electricity-bill',
      ),
      (
        name: '通讯',
        type: AccountType.expense,
        oldIcon: 'phone',
        icon: 'sim-card',
      ),
      (
        name: '文化教育',
        type: AccountType.expense,
        oldIcon: 'book',
        icon: 'education',
      ),
      (
        name: '休闲娱乐',
        type: AccountType.expense,
        oldIcon: 'gamepad-line',
        icon: 'leisure',
      ),
      (
        name: '工作',
        type: AccountType.income,
        oldIcon: 'briefcase-line',
        icon: 'briefcase',
      ),
      (
        name: '工资',
        type: AccountType.income,
        oldIcon: 'wallet-3-line',
        icon: 'salary',
      ),
      (
        name: '借出',
        type: AccountType.expense,
        oldIcon: 'logout-box-r-line',
        icon: 'lend-out',
      ),
      (
        name: '借入',
        type: AccountType.income,
        oldIcon: 'hand-coin-line',
        icon: 'borrow-in',
      ),
    ];

    for (final mapping in mappings) {
      await (database.update(database.accounts)..where(
            (row) =>
                row.name.equals(mapping.name) &
                row.accountType.equalsValue(mapping.type) &
                row.source.equalsValue(AccountSource.builtin),
          ))
          .write(AccountsCompanion(iconKey: Value(mapping.oldIcon)));
    }
    await (database.update(database.appMetadata)
          ..where((row) => row.key.equals(builtinDataVersionKey)))
        .write(const AppMetadataCompanion(value: Value('14')));

    await ensureBuiltinData(database);

    for (final mapping in mappings) {
      final account =
          await (database.select(database.accounts)..where(
                (row) =>
                    row.name.equals(mapping.name) &
                    row.accountType.equalsValue(mapping.type),
              ))
              .getSingle();
      expect(
        account.iconKey,
        'builtin:category:rounded-line:${mapping.icon}',
        reason: '${mapping.name} should use ${mapping.icon}',
      );
    }
    final version = await (database.select(
      database.appMetadata,
    )..where((row) => row.key.equals(builtinDataVersionKey))).getSingle();
    expect(version.value, currentBuiltinDataVersion.toString());
  });

  test(
    'v15 upgrade normalizes icon refs and removes icon style settings',
    () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await database.batch((batch) {
        batch.insertAllOnConflictUpdate(database.appMetadata, [
          AppMetadataCompanion.insert(
            key: 'settings.account_icon_style',
            value: 'soft-duotone',
          ),
          AppMetadataCompanion.insert(
            key: 'settings.category_icon_style',
            value: 'color-shape',
          ),
        ]);
        batch.insertAll(database.accounts, [
          AccountsCompanion.insert(
            id: 'icon-generic',
            name: '资金',
            accountType: AccountType.asset,
            iconKey: const Value('bank-card'),
          ),
          AccountsCompanion.insert(
            id: 'icon-brand',
            name: '支付宝',
            accountType: AccountType.asset,
            iconKey: const Value('alipay'),
          ),
          AccountsCompanion.insert(
            id: 'icon-category',
            name: '餐饮',
            accountType: AccountType.expense,
            iconKey: const Value('meal'),
          ),
          AccountsCompanion.insert(
            id: 'icon-exact',
            name: '自定义',
            accountType: AccountType.asset,
            iconKey: const Value('user:account:mine:custom'),
          ),
        ]);
      });
      await (database.update(database.appMetadata)
            ..where((row) => row.key.equals(builtinDataVersionKey)))
          .write(const AppMetadataCompanion(value: Value('15')));

      await ensureBuiltinData(database);

      expect(
        await _accountIcon(database, 'icon-generic'),
        'builtin:account:soft-duotone:bank-card',
      );
      expect(
        await _accountIcon(database, 'icon-brand'),
        'builtin:account:brand:alipay',
      );
      expect(
        await _accountIcon(database, 'icon-category'),
        'builtin:category:color-shape:meal',
      );
      expect(
        await _accountIcon(database, 'icon-exact'),
        'user:account:mine:custom',
      );
      expect(
        await (database.select(database.appMetadata)..where(
              (row) => row.key.isIn([
                'settings.account_icon_style',
                'settings.category_icon_style',
              ]),
            ))
            .get(),
        isEmpty,
      );
    },
  );
}

Future<String?> _accountIcon(AppDatabase database, String id) async {
  final row = await (database.select(
    database.accounts,
  )..where((account) => account.id.equals(id))).getSingle();
  return row.iconKey;
}
