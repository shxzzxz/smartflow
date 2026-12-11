import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/ledger/valobj/ledger_enum.dart';
import '../../domain/ledger/entity/book.dart';
import '../../domain/analytics/entity/asset_view.dart';
import '../../domain/credit/entity/installment_product.dart';
import 'dart:convert';
import '../../domain/analytics/valobj/initial_asset_view_groups.dart';
import '../../shared/account_profile/account_profile_kind.dart';
import '../credit/initial_installment_products.dart';
import '../credit/repository/drift_installment_product_repository.dart';
import 'app_database.dart';

const builtinDataVersionKey = 'builtin_data_version';
const currentBuiltinDataVersion = 22;

const _accountIconStyleSettingKey = 'settings.account_icon_style';
const _categoryIconStyleSettingKey = 'settings.category_icon_style';
const _defaultIconGroupId = 'rounded-line';

const _uuid = Uuid();

Future<void> ensureBuiltinData(AppDatabase database) async {
  if (await _readBuiltinDataVersion(database) >= currentBuiltinDataVersion) {
    return;
  }

  await database.transaction(() async {
    // 多连接可能同时通过版本检查，取得写锁后再次确认，避免重复初始化。
    final version = await _readBuiltinDataVersion(database);
    if (version >= currentBuiltinDataVersion) {
      return;
    }

    if (version >= 1 && version < 8) {
      await _renameInterestAndFeeSystemKeys(database);
    }
    if (version < 1) {
      await _seedBuiltinAccounts(database);
    }
    if (version < 2) {
      await _upgradeBuiltinIcons(database);
    }
    if (version < 3) {
      await _upgradeBuiltinIncomeIcons(database);
    }
    if (version < 5) {
      await _upgradeDiscountIncome(database);
    }
    if (version < 6) {
      await _seedGhostAccount(database);
    }
    if (version < 7) {
      await _renameOpeningBalanceAccount(database);
    }
    if (version < 10) {
      await _seedReceivableAndPayableCategories(database);
    }

    // 旧 schema 的迁移中也会调用本方法，此时产品表可能尚未创建。
    // 保留版本 10，待 beforeOpen 在完整 schema 上补齐产品。
    final productTables = await database
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' "
          "AND name IN ('installment_products', 'installment_product_stage_configs')",
        )
        .get();
    if (productTables.length < 2) {
      await _writeBuiltinDataVersion(database, 10);
      return;
    }
    if (version < 12) {
      final repository = DriftInstallmentProductRepository(database);
      for (final initial in initialInstallmentProducts) {
        if (version >= 11 &&
            initial.id != 'builtin-loan-equal-principal' &&
            initial.id != 'builtin-loan-interest-first') {
          continue;
        }
        if (await repository.find(initial.id) != null) continue;
        await repository.save(
          InstallmentProduct(
            id: initial.id,
            name: initial.name,
            stages: initial.stages,
            createdAt: DateTime.now(),
          ),
        );
      }
    }
    if (version >= 11 && version < 12) {
      // 已有合同保留原产品快照，旧模板退出选择列表。
      await (database.update(database.installmentProducts)..where(
            (row) => row.id.equals('builtin-loan-interest-then-installment'),
          ))
          .write(const InstallmentProductsCompanion(archived: Value(true)));
    }
    if (version < 13) {
      await _renameAdvanceCompensationIncome(database);
    }
    if (version < 14) {
      await _seedDefaultAmortizationAccounts(database);
    }
    if (version < 15) {
      await _upgradeCategoryIconsV15(database);
    }
    if (version < 16) {
      await _upgradeIconReferencesV16(database);
    }
    if (version < 17) {
      await _seedHaircutAndBeautyCategories(database);
    }
    if (version < 18) {
      // Migration verification can open a historical schema without books.
      final bookTables = await database
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'books'",
          )
          .get();
      if (bookTables.isEmpty) {
        await _writeBuiltinDataVersion(database, 17);
        return;
      }
      await database
          .into(database.books)
          .insert(
            BooksCompanion.insert(id: Book.dailyId, name: Book.dailyName),
            mode: InsertMode.insertOrIgnore,
          );
    }
    if (version < 20) {
      final columns = await database
          .customSelect("PRAGMA table_info('asset_views')")
          .get();
      if (columns.isEmpty) {
        await _writeBuiltinDataVersion(database, 18);
        return;
      }
      if (!columns.any(
        (column) => column.read<String>('name') == 'groups_json',
      )) {
        await database.customStatement(
          "INSERT OR IGNORE INTO asset_views (id, name) VALUES ('builtin-asset-view-all', '所有账户')",
        );
        await _writeBuiltinDataVersion(database, 19);
        return;
      }
      await _seedDefaultAssetView(database);
    }
    if (version < 21) {
      final tables = await database
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'investment_platforms'",
          )
          .get();
      if (tables.isEmpty) {
        await _writeBuiltinDataVersion(database, 20);
        return;
      }
    }
    if (version < 22) {
      await _seedInvestmentCategories(database);
    }
    await _writeBuiltinDataVersion(database, currentBuiltinDataVersion);
  });
}

Future<void> _seedInvestmentCategories(AppDatabase database) async {
  for (final group in const [
    (
      name: '投资收益',
      type: AccountType.income,
      icon: 'builtin:category:rounded-line:funds-line',
      children: [
        (key: SystemKey.capitalGain, name: '资本利得'),
        (key: SystemKey.investmentDividend, name: '分红派息'),
      ],
    ),
    (
      name: '投资理财',
      type: AccountType.expense,
      icon: 'builtin:category:rounded-line:funds-line',
      children: [
        (key: SystemKey.capitalLoss, name: '资本损失'),
        (key: SystemKey.investmentExpense, name: '投资费用'),
      ],
    ),
  ]) {
    final parentId =
        await _findParentId(database, name: group.name, type: group.type) ??
        await _ensureCategory(
          database,
          _BuiltinCategory(
            name: group.name,
            type: group.type,
            iconKey: group.icon,
          ),
        );
    for (final (index, child) in group.children.indexed) {
      await database
          .into(database.accounts)
          .insert(
            AccountsCompanion.insert(
              id: 'builtin-${child.key.name}',
              name: child.name,
              accountType: group.type,
              parentId: Value(parentId),
              sortOrder: Value((index + 1) * 10),
              systemKey: Value(child.key),
              source: const Value(AccountSource.builtin),
            ),
            mode: InsertMode.insertOrIgnore,
          );
      await (database.update(database.accounts)
            ..where((row) => row.systemKey.equalsValue(child.key)))
          .write(AccountsCompanion(parentId: Value(parentId)));
    }
  }
}

Future<void> _seedDefaultAssetView(AppDatabase database) async {
  final existing = await (database.select(
    database.assetViews,
  )..where((row) => row.id.equals(AssetView.defaultId))).getSingleOrNull();
  if (existing != null) return;
  final accounts =
      await (database.select(database.accounts)
            ..where(
              (row) => row.accountType.isInValues({
                AccountType.asset,
                AccountType.liability,
              }),
            )
            ..orderBy([
              (row) => OrderingTerm.asc(row.name),
              (row) => OrderingTerm.asc(row.id),
            ]))
          .get();
  final view = configureAssetViewAccounts(
    id: AssetView.defaultId,
    name: AssetView.defaultName,
    accountIds: accounts.map((account) => account.id),
    profiles: {
      for (final account in accounts)
        account.id: accountProfileKindForAccountType(
          type: account.accountType,
          subtype: account.accountSubtype,
          profileKey: account.accountProfileKey,
        ),
    },
  );
  await database
      .into(database.assetViews)
      .insert(
        AssetViewsCompanion.insert(
          id: view.id,
          name: view.name,
          accountIdsJson: Value(jsonEncode(view.accountIds)),
          groupsJson: Value(
            jsonEncode([
              for (final group in view.groups)
                {'id': group.id, 'name': group.name},
            ]),
          ),
          accountGroupIdsJson: Value(jsonEncode(view.accountGroupIds)),
        ),
        mode: InsertMode.insertOrIgnore,
      );
}

Future<void> _seedHaircutAndBeautyCategories(AppDatabase database) async {
  final parent =
      await (database.select(database.accounts)..where(
            (row) =>
                row.accountType.equalsValue(AccountType.expense) &
                row.parentId.isNull() &
                row.archivedAt.isNull() &
                row.name.equals('居家生活'),
          ))
          .getSingleOrNull();
  if (parent == null) return;
  final children =
      await (database.select(database.accounts)..where(
            (row) =>
                row.parentId.equals(parent.id) &
                row.accountType.equalsValue(AccountType.expense),
          ))
          .get();
  var order = children.fold<int>(
    0,
    (current, child) => child.sortOrder > current ? child.sortOrder : current,
  );
  for (final entry in const {'理发': 'haircut', '美容': 'skincare'}.entries) {
    if (children.any((child) => child.name == entry.key)) continue;
    order += 10;
    await _ensureCategory(
      database,
      _BuiltinCategory(
        name: entry.key,
        type: AccountType.expense,
        parentId: parent.id,
        iconKey: 'builtin:category:rounded-line:${entry.value}',
        sortOrder: order,
      ),
    );
  }
}

Future<void> _renameAdvanceCompensationIncome(AppDatabase database) async {
  await database.customStatement(
    "UPDATE accounts SET name = '垫付补偿' "
    "WHERE system_key = 'advanceCompensationIncome'",
  );
}

Future<void> _seedReceivableAndPayableCategories(AppDatabase database) async {
  final otherIncome = await _findBuiltinAccount(
    database,
    name: '其他',
    type: AccountType.income,
  );
  final otherExpense = await _findBuiltinAccount(
    database,
    name: '其他',
    type: AccountType.expense,
  );
  await _ensureCategory(
    database,
    _BuiltinCategory(
      name: '利息收入',
      type: AccountType.income,
      parentId: otherIncome?.id,
      iconKey: 'money-cny-circle-line',
      sortOrder: 40,
      systemKey: SystemKey.interestIncome,
    ),
  );
  await _ensureCategory(
    database,
    _BuiltinCategory(
      name: '债务减免',
      type: AccountType.income,
      parentId: otherIncome?.id,
      iconKey: 'hand-coin-line',
      sortOrder: 50,
      systemKey: SystemKey.debtReliefIncome,
    ),
  );
  await _ensureCategory(
    database,
    _BuiltinCategory(
      name: '坏账损失',
      type: AccountType.expense,
      parentId: otherExpense?.id,
      iconKey: 'close-circle-line',
      sortOrder: 50,
      systemKey: SystemKey.badDebtExpense,
    ),
  );
}

Future<void> _seedDefaultAmortizationAccounts(AppDatabase database) async {
  const definitions = [
    (
      id: 'builtin-prepaid-expense-account',
      name: '通用预付',
      profile: AccountProfileKind.prepaidExpense,
    ),
    (
      id: 'builtin-deferred-income-account',
      name: '通用预收',
      profile: AccountProfileKind.deferredIncome,
    ),
  ];
  for (final definition in definitions) {
    final profile = definition.profile;
    final existing =
        await (database.select(database.accounts)
              ..where(
                (account) => account.accountProfileKey.equals(profile.key),
              )
              ..limit(1))
            .getSingleOrNull();
    if (existing != null) continue;

    final now = DateTime.now();
    await database
        .into(database.accounts)
        .insert(
          AccountsCompanion.insert(
            id: definition.id,
            name: definition.name,
            accountType: profile.accountType,
            accountSubtype: Value(profile.accountSubtype),
            accountProfileKey: Value(profile.key),
            iconKey: Value(profile.iconKey),
            source: const Value(AccountSource.builtin),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }
}

Future<void> _renameInterestAndFeeSystemKeys(AppDatabase database) async {
  await database.customStatement(
    "UPDATE accounts SET system_key = 'interestExpense' "
    "WHERE system_key = 'debtInterestExpense'",
  );
  await database.customStatement(
    "UPDATE accounts SET system_key = 'feeExpense' "
    "WHERE system_key = 'debtFeeExpense'",
  );
}

Future<void> _renameOpeningBalanceAccount(AppDatabase database) async {
  await (database.update(database.accounts)..where(
        (account) => account.systemKey.equalsValue(SystemKey.openingBalance),
      ))
      .write(
        AccountsCompanion(
          name: const Value('系统期初余额'),
          updatedAt: Value(DateTime.now()),
        ),
      );
}

Future<int> _readBuiltinDataVersion(AppDatabase database) async {
  final row =
      await (database.select(database.appMetadata)
            ..where((metadata) => metadata.key.equals(builtinDataVersionKey)))
          .getSingleOrNull();
  return int.tryParse(row?.value ?? '') ?? 0;
}

Future<void> _writeBuiltinDataVersion(AppDatabase database, int version) async {
  await database
      .into(database.appMetadata)
      .insert(
        AppMetadataCompanion.insert(
          key: builtinDataVersionKey,
          value: version.toString(),
          updatedAt: Value(DateTime.now()),
        ),
        mode: InsertMode.insertOrReplace,
      );
}

Future<void> _upgradeBuiltinIcons(AppDatabase database) async {
  await _updateCategoryIcon(
    database,
    name: '人情社交',
    type: AccountType.expense,
    iconKey: 'team-line',
  );
  await _updateCategoryIcon(
    database,
    name: '请客吃饭',
    type: AccountType.expense,
    parentName: '人情社交',
    iconKey: 'service-bell-line',
  );
  await _updateCategoryIcon(
    database,
    name: '茶饮',
    type: AccountType.expense,
    parentName: '食品餐饮',
    iconKey: 'drinks-line',
  );
  await _updateCategoryIcon(
    database,
    name: '早餐',
    type: AccountType.expense,
    parentName: '食品餐饮',
    iconKey: 'cup-line',
  );
  await _updateCategoryIcon(
    database,
    name: '午餐',
    type: AccountType.expense,
    parentName: '食品餐饮',
    iconKey: 'bowl-line',
  );
  await _updateCategoryIcon(
    database,
    name: '食材生鲜',
    type: AccountType.expense,
    parentName: '食品餐饮',
    iconKey: 'cabbage',
  );
  await _updateCategoryIcon(
    database,
    name: '粮油调味',
    type: AccountType.expense,
    parentName: '食品餐饮',
    iconKey: 'rice',
  );
  await _updateCategoryIcon(
    database,
    name: '衣物',
    type: AccountType.expense,
    parentName: '购物消费',
    iconKey: 't-shirt-line',
  );
  await _updateCategoryIcon(
    database,
    name: '房租',
    type: AccountType.expense,
    parentName: '居家生活',
    iconKey: 'home-office-line',
  );
  await _updateCategoryIcon(
    database,
    name: '水电燃',
    type: AccountType.expense,
    parentName: '居家生活',
    iconKey: 'flashlight-line',
  );
  await _updateCategoryIcon(
    database,
    name: '物业',
    type: AccountType.expense,
    parentName: '居家生活',
    iconKey: 'building-2-line',
  );
  await _updateCategoryIcon(
    database,
    name: '出行交通',
    type: AccountType.expense,
    iconKey: 'traffic-light-line',
  );
  await _updateCategoryIcon(
    database,
    name: '公交',
    type: AccountType.expense,
    parentName: '出行交通',
    iconKey: 'bus-2-line',
  );
  await _updateCategoryIcon(
    database,
    name: '休闲娱乐',
    type: AccountType.expense,
    iconKey: 'gamepad-line',
  );
  await _updateCategoryIcon(
    database,
    name: '棋牌桌游',
    type: AccountType.expense,
    parentName: '休闲娱乐',
    iconKey: 'dice-5-line',
  );
  await _updateCategoryIcon(
    database,
    name: '通讯',
    type: AccountType.expense,
    iconKey: 'phone',
  );
  await _updateCategoryIcon(
    database,
    name: '其他',
    type: AccountType.expense,
    iconKey: 'more-line',
  );
  await _updateCategoryIcon(
    database,
    name: '慈善捐助',
    type: AccountType.expense,
    parentName: '其他',
    iconKey: 'hand-heart-line',
  );
  await _updateCategoryIcon(
    database,
    name: '利息',
    type: AccountType.expense,
    systemKey: SystemKey.interestExpense,
    iconKey: 'money-cny-circle-line',
  );
  await _updateCategoryIcon(
    database,
    name: '手续费',
    type: AccountType.expense,
    systemKey: SystemKey.feeExpense,
    iconKey: 'swap-box-line',
  );
}

Future<void> _upgradeBuiltinIncomeIcons(AppDatabase database) async {
  await _updateCategoryIcon(
    database,
    name: '借出',
    type: AccountType.expense,
    parentName: '其他',
    iconKey: 'logout-box-r-line',
  );
  await _updateCategoryIcon(
    database,
    name: '工作',
    type: AccountType.income,
    iconKey: 'briefcase-line',
  );
  await _updateCategoryIcon(
    database,
    name: '工资',
    type: AccountType.income,
    parentName: '工作',
    iconKey: 'wallet-3-line',
  );
  await _updateCategoryIcon(
    database,
    name: '奖金',
    type: AccountType.income,
    parentName: '工作',
    iconKey: 'trophy-line',
  );
  await _updateCategoryIcon(
    database,
    name: '兼职',
    type: AccountType.income,
    iconKey: 'rest-time-line',
  );
  await _updateCategoryIcon(
    database,
    name: '投资收益',
    type: AccountType.income,
    iconKey: 'funds-line',
  );
  await _updateCategoryIcon(
    database,
    name: '其他',
    type: AccountType.income,
    iconKey: 'more-2-line',
  );
  await _updateCategoryIcon(
    database,
    name: '借入',
    type: AccountType.income,
    parentName: '其他',
    iconKey: 'hand-coin-line',
  );
  await _updateCategoryIcon(
    database,
    name: '垫付补偿',
    type: AccountType.income,
    systemKey: SystemKey.advanceCompensationIncome,
    iconKey: 'currency-line',
  );
}

Future<void> _upgradeCategoryIconsV15(AppDatabase database) async {
  await _updateCategoryIcon(
    database,
    name: '早餐',
    type: AccountType.expense,
    parentName: '食品餐饮',
    iconKey: 'breakfast',
  );
  await _updateCategoryIcon(
    database,
    name: '食材生鲜',
    type: AccountType.expense,
    parentName: '食品餐饮',
    iconKey: 'fresh-food',
  );
  await _updateCategoryIcon(
    database,
    name: '日用品',
    type: AccountType.expense,
    parentName: '购物消费',
    iconKey: 'daily-supplies',
  );
  await _updateCategoryIcon(
    database,
    name: '水电燃',
    type: AccountType.expense,
    parentName: '居家生活',
    iconKey: 'electricity-bill',
  );
  await _updateCategoryIcon(
    database,
    name: '通讯',
    type: AccountType.expense,
    iconKey: 'sim-card',
  );
  await _updateCategoryIcon(
    database,
    name: '文化教育',
    type: AccountType.expense,
    iconKey: 'education',
  );
  await _updateCategoryIcon(
    database,
    name: '休闲娱乐',
    type: AccountType.expense,
    iconKey: 'leisure',
  );
  await _updateCategoryIcon(
    database,
    name: '工作',
    type: AccountType.income,
    iconKey: 'briefcase',
  );
  await _updateCategoryIcon(
    database,
    name: '工资',
    type: AccountType.income,
    parentName: '工作',
    iconKey: 'salary',
  );
  await _updateCategoryIcon(
    database,
    name: '借出',
    type: AccountType.expense,
    parentName: '其他',
    iconKey: 'lend-out',
  );
  await _updateCategoryIcon(
    database,
    name: '借入',
    type: AccountType.income,
    parentName: '其他',
    iconKey: 'borrow-in',
  );
}

Future<void> _upgradeIconReferencesV16(AppDatabase database) async {
  final settings =
      await (database.select(database.appMetadata)..where(
            (row) => row.key.isIn([
              _accountIconStyleSettingKey,
              _categoryIconStyleSettingKey,
            ]),
          ))
          .get();
  final settingValues = {for (final row in settings) row.key: row.value};
  final accountGroupId = _nonEmptyOr(
    settingValues[_accountIconStyleSettingKey],
    _defaultIconGroupId,
  );
  final categoryGroupId = _nonEmptyOr(
    settingValues[_categoryIconStyleSettingKey],
    _defaultIconGroupId,
  );
  final rows = await (database.select(
    database.accounts,
  )..where((row) => row.iconKey.isNotNull())).get();

  for (final row in rows) {
    final iconKey = row.iconKey?.trim();
    if (iconKey == null || iconKey.isEmpty || _isIconReference(iconKey)) {
      continue;
    }
    final isCategory =
        row.accountType == AccountType.income ||
        row.accountType == AccountType.expense;
    final groupId = isCategory
        ? categoryGroupId
        : _brandAccountIconKeys.contains(iconKey)
        ? 'brand'
        : accountGroupId;
    final type = isCategory ? 'category' : 'account';
    await (database.update(
      database.accounts,
    )..where((account) => account.id.equals(row.id))).write(
      AccountsCompanion(
        iconKey: Value('builtin:$type:$groupId:$iconKey'),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  await (database.delete(database.appMetadata)..where(
        (row) => row.key.isIn([
          _accountIconStyleSettingKey,
          _categoryIconStyleSettingKey,
        ]),
      ))
      .go();
}

String _nonEmptyOr(String? value, String fallback) {
  final normalized = value?.trim();
  return normalized == null || normalized.isEmpty ? fallback : normalized;
}

bool _isIconReference(String value) => value.split(':').length == 4;

const _brandAccountIconKeys = <String>{
  'alipay',
  'wechat_pay',
  'icbc',
  'ccb',
  'cmb_credit_card',
  'boc_debit_card',
  'abc',
  'bocom',
  'psbc',
  'citic',
  'ceb',
  'cmbc',
  'cib',
  'spdb',
  'pab',
  'cgb',
  'huabei',
  'jiebei',
  'jd_baitiao',
  'jd',
  'meituan',
  'duxiaoman',
  'china_development_bank',
  'douyin_change',
  'douyin_pay_later',
  'fangxin_loan',
  '360_jietiao',
  'jd_jintiao',
  'xiaohongshu',
};

Future<void> _upgradeDiscountIncome(AppDatabase database) async {
  final other = await _findBuiltinAccount(
    database,
    name: '其他',
    type: AccountType.income,
  );
  await _ensureCategory(
    database,
    _BuiltinCategory(
      name: '优惠',
      type: AccountType.income,
      parentId: other?.id,
      iconKey: 'coupon-3-line',
      sortOrder: 30,
      systemKey: SystemKey.discountIncome,
    ),
  );
}

Future<void> _seedGhostAccount(AppDatabase database) async {
  await _ensureSystemAccount(
    database,
    const _BuiltinAccount(
      name: '幽灵账户',
      type: AccountType.equity,
      systemKey: SystemKey.ghostAccount,
      iconKey: 'ghost-line',
    ),
  );
}

Future<void> _updateCategoryIcon(
  AppDatabase database, {
  required String name,
  required AccountType type,
  required String iconKey,
  String? parentName,
  SystemKey? systemKey,
}) async {
  final parentId = parentName == null
      ? null
      : await _findParentId(database, name: parentName, type: type);
  if (parentName != null && parentId == null) {
    return;
  }

  await (database.update(database.accounts)..where((account) {
        final identity = systemKey == null
            ? account.name.equals(name) &
                  (parentId == null
                      ? account.parentId.isNull()
                      : account.parentId.equals(parentId))
            : account.systemKey.equalsValue(systemKey);
        return identity &
            account.accountType.equalsValue(type) &
            account.source.equalsValue(AccountSource.builtin);
      }))
      .write(
        AccountsCompanion(
          iconKey: Value(iconKey),
          updatedAt: Value(DateTime.now()),
        ),
      );
}

Future<String?> _findParentId(
  AppDatabase database, {
  required String name,
  required AccountType type,
}) async {
  final row =
      await (database.select(database.accounts)..where(
            (account) =>
                account.name.equals(name) &
                account.accountType.equalsValue(type) &
                account.parentId.isNull(),
          ))
          .getSingleOrNull();
  return row?.id;
}

Future<void> _seedBuiltinAccounts(AppDatabase database) async {
  await _ensureCategoryTree(database, _expenseCategories);
  await _ensureCategoryTree(database, _incomeCategories);
  await _ensureSystemAccount(
    database,
    const _BuiltinAccount(
      name: '系统期初余额',
      type: AccountType.equity,
      systemKey: SystemKey.openingBalance,
      iconKey: 'transfer',
    ),
  );
  await _seedGhostAccount(database);
}

Future<void> _ensureCategoryTree(
  AppDatabase database,
  List<_BuiltinCategory> roots,
) async {
  for (final root in roots) {
    final parentId = await _ensureCategory(database, root);
    for (final child in root.children) {
      await _ensureCategory(
        database,
        child.copyWith(type: root.type, parentId: parentId),
      );
    }
  }
}

Future<String> _ensureCategory(
  AppDatabase database,
  _BuiltinCategory category,
) async {
  final existing = await _findBuiltinAccount(
    database,
    name: category.name,
    type: category.type!,
    parentId: category.parentId,
    systemKey: category.systemKey,
  );
  if (existing != null) {
    await _markBuiltinSource(database, existing.id);
    return existing.id;
  }

  final id = _uuid.v7();
  final now = DateTime.now();
  await database
      .into(database.accounts)
      .insert(
        AccountsCompanion.insert(
          id: id,
          name: category.name,
          accountType: category.type!,
          parentId: Value(category.parentId),
          iconKey: Value(category.iconKey),
          sortOrder: Value(category.sortOrder),
          systemKey: Value(category.systemKey),
          source: const Value(AccountSource.builtin),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
  return id;
}

Future<void> _ensureSystemAccount(
  AppDatabase database,
  _BuiltinAccount account,
) async {
  final existing = await _findBuiltinAccount(
    database,
    name: account.name,
    type: account.type,
    systemKey: account.systemKey,
  );
  if (existing != null) {
    await _markBuiltinSource(database, existing.id);
    return;
  }

  final now = DateTime.now();
  await database
      .into(database.accounts)
      .insert(
        AccountsCompanion.insert(
          id: _uuid.v7(),
          name: account.name,
          accountType: account.type,
          iconKey: Value(account.iconKey),
          systemKey: Value(account.systemKey),
          source: const Value(AccountSource.builtin),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
}

Future<AccountRow?> _findBuiltinAccount(
  AppDatabase database, {
  required String name,
  required AccountType type,
  String? parentId,
  SystemKey? systemKey,
}) {
  return (database.select(database.accounts)..where((account) {
        final identity = systemKey == null
            ? account.name.equals(name) &
                  (parentId == null
                      ? account.parentId.isNull()
                      : account.parentId.equals(parentId))
            : account.systemKey.equalsValue(systemKey);
        return identity & account.accountType.equalsValue(type);
      }))
      .getSingleOrNull();
}

Future<void> _markBuiltinSource(AppDatabase database, String accountId) async {
  await (database.update(
    database.accounts,
  )..where((account) => account.id.equals(accountId))).write(
    AccountsCompanion(
      source: const Value(AccountSource.builtin),
      updatedAt: Value(DateTime.now()),
    ),
  );
}

class _BuiltinAccount {
  const _BuiltinAccount({
    required this.name,
    required this.type,
    required this.systemKey,
    this.iconKey,
  });

  final String name;
  final AccountType type;
  final SystemKey systemKey;
  final String? iconKey;
}

class _BuiltinCategory {
  const _BuiltinCategory({
    required this.name,
    this.type,
    this.parentId,
    this.iconKey,
    this.sortOrder = 0,
    this.systemKey,
    this.children = const [],
  });

  final String name;
  final AccountType? type;
  final String? parentId;
  final String? iconKey;
  final int sortOrder;
  final SystemKey? systemKey;
  final List<_BuiltinCategory> children;

  _BuiltinCategory copyWith({AccountType? type, String? parentId}) {
    return _BuiltinCategory(
      name: name,
      type: type ?? this.type,
      parentId: parentId ?? this.parentId,
      iconKey: iconKey,
      sortOrder: sortOrder,
      systemKey: systemKey,
      children: children,
    );
  }
}

const _expenseCategories = [
  _BuiltinCategory(
    name: '人情社交',
    type: AccountType.expense,
    iconKey: 'team-line',
    sortOrder: 10,
    children: [
      _BuiltinCategory(
        name: '请客吃饭',
        iconKey: 'service-bell-line',
        sortOrder: 10,
      ),
      _BuiltinCategory(name: '送礼人情', iconKey: 'gift', sortOrder: 20),
    ],
  ),
  _BuiltinCategory(
    name: '食品餐饮',
    type: AccountType.expense,
    iconKey: 'meal',
    sortOrder: 20,
    children: [
      _BuiltinCategory(name: '茶饮', iconKey: 'drinks-line', sortOrder: 10),
      _BuiltinCategory(name: '早餐', iconKey: 'breakfast', sortOrder: 20),
      _BuiltinCategory(name: '午餐', iconKey: 'bowl-line', sortOrder: 30),
      _BuiltinCategory(name: '晚餐', iconKey: 'dinner', sortOrder: 40),
      _BuiltinCategory(name: '酒水', iconKey: 'drink', sortOrder: 50),
      _BuiltinCategory(name: '休闲零食', iconKey: 'snack', sortOrder: 60),
      _BuiltinCategory(name: '食材生鲜', iconKey: 'fresh-food', sortOrder: 70),
      _BuiltinCategory(name: '粮油调味', iconKey: 'rice', sortOrder: 80),
    ],
  ),
  _BuiltinCategory(
    name: '购物消费',
    type: AccountType.expense,
    iconKey: 'shopping',
    sortOrder: 30,
    children: [
      _BuiltinCategory(name: '日用品', iconKey: 'daily-supplies', sortOrder: 10),
      _BuiltinCategory(name: '衣物', iconKey: 't-shirt-line', sortOrder: 20),
      _BuiltinCategory(name: '手机数码', iconKey: 'phone', sortOrder: 30),
    ],
  ),
  _BuiltinCategory(
    name: '居家生活',
    type: AccountType.expense,
    iconKey: 'home',
    sortOrder: 40,
    children: [
      _BuiltinCategory(name: '房租', iconKey: 'home-office-line', sortOrder: 10),
      _BuiltinCategory(name: '水电燃', iconKey: 'electricity-bill', sortOrder: 20),
      _BuiltinCategory(name: '物业', iconKey: 'building-2-line', sortOrder: 30),
    ],
  ),
  _BuiltinCategory(
    name: '出行交通',
    type: AccountType.expense,
    iconKey: 'traffic-light-line',
    sortOrder: 50,
    children: [
      _BuiltinCategory(name: '地铁', iconKey: 'metro', sortOrder: 10),
      _BuiltinCategory(name: '打车', iconKey: 'taxi', sortOrder: 20),
      _BuiltinCategory(name: '公交', iconKey: 'bus-2-line', sortOrder: 30),
    ],
  ),
  _BuiltinCategory(
    name: '休闲娱乐',
    type: AccountType.expense,
    iconKey: 'leisure',
    sortOrder: 60,
    children: [
      _BuiltinCategory(name: '电影', iconKey: 'movie', sortOrder: 10),
      _BuiltinCategory(name: '棋牌桌游', iconKey: 'dice-5-line', sortOrder: 20),
    ],
  ),
  _BuiltinCategory(
    name: '文化教育',
    type: AccountType.expense,
    iconKey: 'education',
    sortOrder: 70,
  ),
  _BuiltinCategory(
    name: '健康医疗',
    type: AccountType.expense,
    iconKey: 'health',
    sortOrder: 80,
  ),
  _BuiltinCategory(
    name: '通讯',
    type: AccountType.expense,
    iconKey: 'sim-card',
    sortOrder: 90,
  ),
  _BuiltinCategory(
    name: '其他',
    type: AccountType.expense,
    iconKey: 'more-line',
    sortOrder: 100,
    children: [
      _BuiltinCategory(name: '慈善捐助', iconKey: 'hand-heart-line', sortOrder: 10),
      _BuiltinCategory(
        name: '利息',
        iconKey: 'money-cny-circle-line',
        sortOrder: 20,
        systemKey: SystemKey.interestExpense,
      ),
      _BuiltinCategory(
        name: '手续费',
        iconKey: 'swap-box-line',
        sortOrder: 30,
        systemKey: SystemKey.feeExpense,
      ),
      _BuiltinCategory(name: '借出', iconKey: 'lend-out', sortOrder: 40),
    ],
  ),
];

const _incomeCategories = [
  _BuiltinCategory(
    name: '工作',
    type: AccountType.income,
    iconKey: 'briefcase',
    sortOrder: 10,
    children: [
      _BuiltinCategory(name: '工资', iconKey: 'salary', sortOrder: 10),
      _BuiltinCategory(name: '奖金', iconKey: 'trophy-line', sortOrder: 20),
    ],
  ),
  _BuiltinCategory(
    name: '兼职',
    type: AccountType.income,
    iconKey: 'rest-time-line',
    sortOrder: 20,
  ),
  _BuiltinCategory(
    name: '投资收益',
    type: AccountType.income,
    iconKey: 'funds-line',
    sortOrder: 30,
  ),
  _BuiltinCategory(
    name: '其他',
    type: AccountType.income,
    iconKey: 'more-2-line',
    sortOrder: 40,
    children: [
      _BuiltinCategory(name: '借入', iconKey: 'borrow-in', sortOrder: 10),
      _BuiltinCategory(
        name: '垫付补偿',
        iconKey: 'currency-line',
        sortOrder: 20,
        systemKey: SystemKey.advanceCompensationIncome,
      ),
      _BuiltinCategory(
        name: '优惠',
        iconKey: 'coupon-3-line',
        sortOrder: 30,
        systemKey: SystemKey.discountIncome,
      ),
    ],
  ),
];
