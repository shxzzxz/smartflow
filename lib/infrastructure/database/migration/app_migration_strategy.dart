import 'package:drift/drift.dart';
import 'package:logging/logging.dart';

import '../../../core/persistence/persistence_baseline.dart';
import '../../../application/data_management/backup/migration/asset_view_organization_v20.dart';
import '../app_database.dart';
import '../builtin_data.dart';
import 'current_schema.dart';
import 'schema_versions.dart';

final _logger = Logger('infra.database');

/// Database schema compatibility starts at v60; the current version is
/// defined by `AppDatabase.schemaVersion`.
///
/// Databases predating the supported baseline are intentionally unsupported.
/// Schema changes must add immutable one-step migrations backed by Drift
/// snapshots.
MigrationStrategy buildMigrationStrategy(AppDatabase database) {
  return MigrationStrategy(
    onCreate: (migrator) async {
      _logger.info('Creating database schema at v${database.schemaVersion}.');
      await createCurrentSchema(database, migrator);
    },
    beforeOpen: (details) async {
      if (details.hadUpgrade) {
        _logger.info(
          'Database opened after upgrade: '
          'v${details.versionBefore} -> v${details.versionNow}.',
        );
      } else {
        _logger.fine('Database opened at v${details.versionNow}.');
      }
      // Built-in data uses current row mappers, not intermediate schemas.
      if (details.versionNow == database.schemaVersion) {
        await ensureBuiltinData(database);
      }
    },
    onUpgrade: (migrator, from, to) =>
        _upgrade(migrator, from, to, currentVersion: database.schemaVersion),
  );
}

Future<void> _upgrade(
  Migrator migrator,
  int from,
  int to, {
  required int currentVersion,
}) async {
  if (from < PersistenceBaseline.databaseSchemaVersion || to > currentVersion) {
    _logger.severe(
      'Rejected unsupported database schema upgrade: v$from -> v$to.',
    );
    throw UnsupportedError(
      'Database schema v$from is no longer supported. '
      'This build supports '
      'v${PersistenceBaseline.databaseSchemaVersion} through v$currentVersion.',
    );
  }

  await migrator.database.transaction(() async {
    await stepByStep(
      from60To61: (migration, schema) async {
        await migration.alterTable(
          TableMigration(
            schema.commercialInsurances,
            newColumns: [schema.commercialInsurances.premiumTermCount],
            columnTransformer: {
              schema.commercialInsurances.premiumTermCount: const Constant(
                null,
              ),
            },
          ),
        );
        await migration.database.customStatement(
          "UPDATE commercial_insurances "
          "SET premium_frequency = 'other' "
          "WHERE premium_frequency IN ('quarterly', 'semiAnnual')",
        );
        await migration.database.customStatement(
          "UPDATE coverage_responsibilities "
          "SET kind = 'other' "
          "WHERE kind = 'custom'",
        );

        await migration.createTable(schema.socialInsurances);
        await migration.createTable(schema.socialContributionRecords);
        await migration.database.customStatement(
          'INSERT INTO social_insurances '
          '(id, insured_person_id, region, insurance_type, participant_type, '
          'created_at, updated_at) '
          "SELECT id, insured_person_id, region, 'medical', participant_type, "
          'created_at, updated_at '
          'FROM social_medical_insurances',
        );
        await migration.database.customStatement(
          'INSERT INTO social_insurances '
          '(id, insured_person_id, region, insurance_type, participant_type, '
          'created_at, updated_at) '
          "SELECT id, insured_person_id, region, 'pension', participant_type, "
          'created_at, updated_at '
          'FROM social_pension_insurances',
        );
        await migration.database.customStatement(
          'INSERT INTO social_contribution_records '
          '(social_insurance_id, year_month, contribution_base_minor) '
          'SELECT social_medical_insurance_id, year_month, '
          'contribution_base_minor '
          'FROM social_medical_contribution_records',
        );
        await migration.database.customStatement(
          'INSERT INTO social_contribution_records '
          '(social_insurance_id, year_month, contribution_base_minor) '
          'SELECT social_pension_insurance_id, year_month, '
          'contribution_base_minor '
          'FROM social_pension_contribution_records',
        );
        await migration.database.customStatement(
          'CREATE INDEX social_insurances_person_idx '
          'ON social_insurances (insured_person_id)',
        );
        await migration.database.customStatement(
          'DROP TABLE social_medical_contribution_records',
        );
        await migration.database.customStatement(
          'DROP TABLE social_pension_contribution_records',
        );
        await migration.database.customStatement(
          'DROP TABLE social_medical_insurances',
        );
        await migration.database.customStatement(
          'DROP TABLE social_pension_insurances',
        );
      },
      from61To62: (migration, schema) async {
        await migration.createTable(schema.accountReconciliationSnapshots);
      },
      from62To63: (migration, schema) async {
        await migration.addColumn(
          schema.commercialInsurances,
          schema.commercialInsurances.coverageAmountDescription,
        );
        await migration.addColumn(
          schema.commercialInsurances,
          schema.commercialInsurances.coverageSummary,
        );
        await migration.addColumn(
          schema.commercialInsurances,
          schema.commercialInsurances.coverageHighlights,
        );
        await migration.alterTable(
          TableMigration(
            schema.socialContributionRecords,
            newColumns: [
              schema.socialContributionRecords.period,
              schema.socialContributionRecords.contributionAmountMinor,
              schema.socialContributionRecords.note,
            ],
            columnTransformer: {
              schema.socialContributionRecords.period: const CustomExpression(
                'year_month',
              ),
              schema.socialContributionRecords.contributionAmountMinor:
                  const Constant(null),
              schema.socialContributionRecords.note: const Constant(null),
            },
          ),
        );
      },
      from63To64: (migration, schema) async {
        await migration.addColumn(
          schema.coverageResponsibilities,
          schema.coverageResponsibilities.description,
        );
        await migration.database.customStatement(
          "UPDATE coverage_responsibilities "
          "SET kind = 'other' "
          "WHERE kind IN ('criticalIllness', 'accident', 'life')",
        );
      },
      from64To65: (migration, schema) async {
        for (final column in [
          schema.commercialInsurances.policyholderName,
          schema.commercialInsurances.beneficiaryDescription,
          schema.commercialInsurances.waitingPeriodDescription,
          schema.commercialInsurances.preExistingConditionDescription,
          schema.commercialInsurances.exclusionsDescription,
        ]) {
          await migration.addColumn(schema.commercialInsurances, column);
        }
      },
      from65To66: (migration, schema) async {
        await migration.alterTable(
          TableMigration(
            schema.commercialInsurances,
            columnTransformer: {
              schema.commercialInsurances.exclusionsDescription:
                  const CustomExpression('''
CASE
  WHEN NULLIF(TRIM(pre_existing_condition_description,
    char(9) || char(10) || char(11) || char(12) || char(13) || ' '), '') IS NULL
    THEN NULLIF(TRIM(exclusions_description,
      char(9) || char(10) || char(11) || char(12) || char(13) || ' '), '')
  WHEN NULLIF(TRIM(exclusions_description,
    char(9) || char(10) || char(11) || char(12) || char(13) || ' '), '') IS NULL
    THEN TRIM(pre_existing_condition_description,
      char(9) || char(10) || char(11) || char(12) || char(13) || ' ')
  WHEN TRIM(pre_existing_condition_description,
    char(9) || char(10) || char(11) || char(12) || char(13) || ' ') =
    TRIM(exclusions_description,
      char(9) || char(10) || char(11) || char(12) || char(13) || ' ')
    THEN TRIM(exclusions_description,
      char(9) || char(10) || char(11) || char(12) || char(13) || ' ')
  ELSE TRIM(pre_existing_condition_description,
    char(9) || char(10) || char(11) || char(12) || char(13) || ' ') ||
    char(10) || TRIM(exclusions_description,
      char(9) || char(10) || char(11) || char(12) || char(13) || ' ')
END
'''),
            },
          ),
        );
      },
      from66To67: (migration, schema) async {
        await migration.alterTable(
          TableMigration(
            schema.insuredPeople,
            columnTransformer: {
              schema.insuredPeople.avatarPreset: const CustomExpression('''
CASE
  WHEN avatar_preset IN ('blue', 'green', 'orange', 'pink', 'purple', 'teal') THEN
    CASE
      WHEN relationship = 'parent' AND gender = 'male' THEN 'father'
      WHEN relationship = 'parent' AND gender = 'female' THEN 'mother'
      WHEN relationship = 'child' AND gender = 'male' THEN 'son'
      WHEN relationship = 'child' AND gender = 'female' THEN 'daughter'
      WHEN gender = 'female' THEN 'female'
      ELSE 'male'
    END
  ELSE avatar_preset
END
'''),
            },
          ),
        );
      },
      from67To68: (migration, schema) async {
        await migration.createTable(schema.books);
        await migration.addColumn(
          schema.transactions,
          schema.transactions.bookId,
        );
        await migration.database.customStatement(
          "INSERT INTO books (id, name, sort_order) "
          "VALUES ('builtin-daily-book', '日常账本', 0)",
        );
        await migration.database.customStatement(
          'CREATE INDEX transactions_book_occurred_idx '
          'ON transactions (book_id, occurred_at DESC, id DESC)',
        );
      },
      from68To69: (migration, schema) async {
        await migration.createTable(schema.assetViews);
        await migration.database.customStatement(
          "INSERT INTO asset_views (id, name) VALUES ('builtin-asset-view-all', '所有账户')",
        );
      },
      from69To70: (migration, schema) async {
        final accounts = await migration.database
            .customSelect(
              'SELECT id, name, account_type AS accountType, group_id AS groupId, '
              'sort_order AS sortOrder FROM accounts',
            )
            .get();
        final groups = await migration.database
            .customSelect(
              'SELECT id, name, sort_order AS sortOrder FROM account_groups',
            )
            .get();
        final views = await migration.database
            .customSelect(
              'SELECT id, name, account_ids_json AS accountIdsJson, '
              'sort_order AS sortOrder, version, created_at AS createdAt, '
              'updated_at AS updatedAt FROM asset_views',
            )
            .get();
        final converted = upgradeAssetViewOrganizationV20(
          accounts: accounts.map((row) => row.data),
          groups: groups.map((row) => row.data),
          views: views.map((row) => row.data),
        );
        await migration.alterTable(
          TableMigration(
            schema.assetViews,
            newColumns: [
              schema.assetViews.groupsJson,
              schema.assetViews.accountGroupIdsJson,
            ],
          ),
        );
        for (final view in converted.views) {
          await migration.database.customStatement(
            'INSERT OR REPLACE INTO asset_views '
            '(id, name, account_ids_json, groups_json, account_group_ids_json, '
            'sort_order, version, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
            [
              view['id'],
              view['name'],
              view['accountIdsJson'],
              view['groupsJson'],
              view['accountGroupIdsJson'],
              view['sortOrder'],
              view['version'],
              view['createdAt'],
              view['updatedAt'],
            ],
          );
        }
        await migration.alterTable(TableMigration(schema.accounts));
        await migration.database.customStatement(
          "UPDATE accounts SET sort_order = 0 WHERE account_type IN ('asset', 'liability')",
        );
        await migration.deleteTable('account_groups');
      },
      from70To71: (migration, schema) async {
        // All pre-multicurrency amounts are CNY minor units. Preserve the
        // recorded facts and balances; no posting or currency conversion runs.
        await migration.addColumn(
          schema.accounts,
          schema.accounts.currencyCode,
        );
        await migration.addColumn(
          schema.amortizationPlans,
          schema.amortizationPlans.currencyCode,
        );
        await migration.alterTable(
          TableMigration(
            schema.transactions,
            newColumns: [schema.transactions.currencyCode],
            columnTransformer: {
              schema.transactions.baseAmountMinor: const CustomExpression(
                'primary_amount_minor',
              ),
            },
          ),
        );
        await migration.alterTable(
          TableMigration(
            schema.transactionLines,
            newColumns: [schema.transactionLines.currencyCode],
            columnTransformer: {
              schema.transactionLines.baseAmountMinor: const CustomExpression(
                'amount_minor',
              ),
            },
          ),
        );
        await migration.alterTable(
          TableMigration(
            schema.entries,
            newColumns: [schema.entries.currencyCode],
            columnTransformer: {
              schema.entries.baseAmountMinor: const CustomExpression(
                'amount_minor',
              ),
            },
          ),
        );
        await migration.createTable(schema.transactionBookingRates);
        await migration.database.customStatement(
          "INSERT INTO transaction_booking_rates (transaction_id, currency_code, rate) SELECT id, 'CNY', '1' FROM transactions",
        );
        // Nullable insurance amounts gain a currency only when an amount
        // exists, including zero, so the final pair constraints hold on copy.
        await migration.alterTable(
          TableMigration(
            schema.commercialInsurances,
            newColumns: [
              schema.commercialInsurances.coverageCurrencyCode,
              schema.commercialInsurances.premiumCurrencyCode,
            ],
            columnTransformer: {
              schema
                  .commercialInsurances
                  .coverageCurrencyCode: const CustomExpression(
                "CASE WHEN coverage_amount_minor IS NOT NULL THEN 'CNY' END",
              ),
              schema.commercialInsurances.premiumCurrencyCode:
                  const CustomExpression(
                    "CASE WHEN premium_amount_minor IS NOT NULL THEN 'CNY' END",
                  ),
            },
          ),
        );
        await migration.alterTable(
          TableMigration(
            schema.socialContributionRecords,
            newColumns: [
              schema.socialContributionRecords.contributionBaseCurrencyCode,
              schema.socialContributionRecords.contributionAmountCurrencyCode,
            ],
            columnTransformer: {
              schema
                  .socialContributionRecords
                  .contributionBaseCurrencyCode: const CustomExpression(
                "CASE WHEN contribution_base_minor IS NOT NULL THEN 'CNY' END",
              ),
              schema
                  .socialContributionRecords
                  .contributionAmountCurrencyCode: const CustomExpression(
                "CASE WHEN contribution_amount_minor IS NOT NULL THEN 'CNY' END",
              ),
            },
          ),
        );
        await migration.database.customStatement(
          "INSERT INTO app_metadata (key, value) "
          "VALUES ('ledger.base_currency', 'CNY')",
        );
      },
      from71To72: (migration, schema) async {
        await migration.createTable(schema.investmentPlatforms);
        await migration.createTable(schema.investmentPlatformAccounts);
        await migration.createTable(schema.investmentProducts);
        await migration.createTable(schema.investmentPlatformProducts);
        await migration.createTable(schema.investmentHoldings);
        await migration.createTable(schema.investmentActivities);
        await migration.createTable(schema.investmentProjections);
        await migration.database.customStatement(
          'CREATE INDEX investment_activities_holding_order ON investment_activities '
          '(platform_id, product_id, venue, occurred_at, id)',
        );
      },
      from72To73: (migration, schema) async {
        await migration.database.customStatement(
          'CREATE TABLE investment_products_v72 AS '
          'SELECT id, code, name, currency_code, kind '
          'FROM investment_products',
        );
        await migration.database.customStatement(
          'CREATE TABLE investment_holdings_v72 AS '
          'SELECT * FROM investment_holdings',
        );
        await migration.database.customStatement(
          'CREATE TABLE investment_activities_v72 AS '
          'SELECT * FROM investment_activities',
        );
        await migration.database.customStatement(
          'CREATE TABLE investment_platform_products_v72 AS '
          'SELECT * FROM investment_platform_products',
        );
        await migration.deleteTable('investment_activities');
        await migration.deleteTable('investment_holdings');
        await migration.deleteTable('investment_platform_products');
        await migration.deleteTable('investment_products');
        await migration.createTable(schema.investmentProducts);
        await migration.createTable(schema.investmentHoldings);
        await migration.createTable(schema.investmentActivities);
        await migration.database.customStatement(
          'INSERT INTO investment_products '
          '(id, code, name, currency_code, kind) '
          'SELECT id, code, name, currency_code, kind '
          'FROM investment_products_v72',
        );
        await migration.database.customStatement('''
INSERT INTO investment_holdings
  (id, platform_id, product_id, venue, quantity, cost, currency_code, archived)
SELECT
  CAST(length(h.platform_id) AS TEXT) || ':' || h.platform_id ||
  CAST(length(h.product_id) AS TEXT) || ':' || h.product_id || ':' || h.venue,
  h.platform_id, h.product_id, h.venue, h.quantity, h.cost,
  p.currency_code, COALESCE(link.archived, 0)
FROM investment_holdings_v72 h
JOIN investment_products_v72 p ON p.id = h.product_id
LEFT JOIN investment_platform_products_v72 link
  ON link.platform_id = h.platform_id AND link.product_id = h.product_id
''');
        await migration.database.customStatement('''
INSERT INTO investment_activities
  (id, holding_id, book_id, kind, occurred_at, quantity, amount_minor,
   fee_minor, currency_code, rates_json, settlement_json, note, version,
   carried_cost)
SELECT
  a.id,
  CAST(length(a.platform_id) AS TEXT) || ':' || a.platform_id ||
  CAST(length(a.product_id) AS TEXT) || ':' || a.product_id || ':' || a.venue,
  a.book_id, a.kind, a.occurred_at, a.quantity, a.amount_minor, a.fee_minor,
  a.currency_code, a.rates_json, a.settlement_json, a.note, a.version,
  a.carried_cost
FROM investment_activities_v72 a
''');
        await migration.database.customStatement(
          'DROP TABLE investment_products_v72',
        );
        await migration.database.customStatement(
          'DROP TABLE investment_holdings_v72',
        );
        await migration.database.customStatement(
          'DROP TABLE investment_activities_v72',
        );
        await migration.database.customStatement(
          'DROP TABLE investment_platform_products_v72',
        );
        await migration.database.customStatement(
          'CREATE INDEX investment_activities_holding_order '
          'ON investment_activities (holding_id, occurred_at, id)',
        );
      },
      from73To74: (migration, schema) async {
        await migration.alterTable(
          TableMigration(
            schema.investmentProducts,
            newColumns: [schema.investmentProducts.exchange],
            columnTransformer: {
              schema.investmentProducts.exchange: const Constant(null),
            },
          ),
        );
      },
    )(migrator, from, to);
  });
}
