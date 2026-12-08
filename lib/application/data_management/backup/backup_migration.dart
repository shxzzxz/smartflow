import 'backup_models.dart';
import 'migration/asset_view_organization_v20.dart';

/// Fixed, adjacent migrations from supported historical backup contracts.
abstract final class BackupMigration {
  static BackupSnapshot upgrade(
    BackupSnapshot snapshot, {
    required int fromVersion,
  }) {
    var upgraded = snapshot;
    for (
      var version = fromVersion;
      version < BackupManifest.currentBackupSchemaVersion;
      version++
    ) {
      upgraded = switch (version) {
        9 => _upgradeBackupV9ToV10(upgraded),
        10 => _upgradeBackupV10ToV11(upgraded),
        11 => upgraded,
        12 => _upgradeBackupV12ToV13(upgraded),
        13 => _upgradeBackupV13ToV14(upgraded),
        14 => _upgradeBackupV14ToV15(upgraded),
        15 => _upgradeBackupV15ToV16(upgraded),
        16 => _upgradeBackupV16ToV17(upgraded),
        17 => _upgradeBackupV17ToV18(upgraded),
        18 => _upgradeBackupV18ToV19(upgraded),
        19 => _upgradeBackupV19ToV20(upgraded),
        20 => _upgradeBackupV20ToV21(upgraded),
        21 => _upgradeBackupV21ToV22(upgraded),
        _ => throw BackupValidationException(
          '备份 backupSchemaVersion $version 到当前 '
          '${BackupManifest.currentBackupSchemaVersion} 的迁移尚未实现。',
        ),
      };
    }
    return upgraded;
  }

  static BackupSnapshot _upgradeBackupV21ToV22(BackupSnapshot snapshot) =>
      snapshot.copyWith(
        tables: {
          ...snapshot.tables,
          'commercial_insurances': [
            for (final row in snapshot.rows('commercial_insurances'))
              {
                ...row,
                'coverageCurrencyCode': row['coverageAmountMinor'] == null
                    ? null
                    : 'CNY',
                'premiumCurrencyCode': row['premiumAmountMinor'] == null
                    ? null
                    : 'CNY',
              },
          ],
          'social_contribution_records': [
            for (final row in snapshot.rows('social_contribution_records'))
              {
                ...row,
                'contributionBaseCurrencyCode':
                    row['contributionBaseMinor'] == null ? null : 'CNY',
                'contributionAmountCurrencyCode':
                    row['contributionAmountMinor'] == null ? null : 'CNY',
              },
          ],
        },
      );

  static BackupSnapshot _upgradeBackupV17ToV18(BackupSnapshot snapshot) {
    final tables = {...snapshot.tables};
    tables['books'] = [
      {
        'id': 'builtin-daily-book',
        'name': '日常账本',
        'sortOrder': 0,
        'createdAt': 0,
        'updatedAt': 0,
      },
    ];
    tables['transactions'] = [
      for (final row in snapshot.rows('transactions'))
        Map<String, Object?>.from(row)..['bookId'] = 'builtin-daily-book',
    ];
    return snapshot.copyWith(tables: tables);
  }

  static BackupSnapshot _upgradeBackupV18ToV19(BackupSnapshot snapshot) =>
      snapshot.copyWith(
        tables: {
          ...snapshot.tables,
          'asset_views': [
            {
              'id': 'builtin-asset-view-all',
              'name': '所有账户',
              'accountIdsJson': '[]',
              'blocksJson': '[]',
              'sortOrder': 0,
              'version': 0,
              'createdAt': 0,
              'updatedAt': 0,
            },
          ],
        },
      );

  static BackupSnapshot _upgradeBackupV9ToV10(BackupSnapshot snapshot) {
    final tables = {...snapshot.tables};
    tables['commercial_insurances'] = [
      for (final row in snapshot.rows('commercial_insurances'))
        Map<String, Object?>.from(row)
          ..putIfAbsent('premiumTermCount', () => null)
          ..remove('coverageAmountNote')
          ..remove('premiumNote')
          ..update(
            'premiumFrequency',
            (value) =>
                value == 'quarterly' || value == 'semiAnnual' ? 'other' : value,
            ifAbsent: () => null,
          ),
    ];
    tables['coverage_responsibilities'] = [
      for (final row in snapshot.rows('coverage_responsibilities'))
        Map<String, Object?>.from(row)
          ..update('kind', (value) => value == 'custom' ? 'other' : value),
    ];
    if (snapshot.rows('social_insurances').isEmpty &&
        snapshot.rows('social_contribution_records').isEmpty) {
      tables['social_insurances'] = [
        for (final row in snapshot.rows('social_medical_insurances'))
          _socialInsuranceRowFromLegacy(row, 'medical'),
        for (final row in snapshot.rows('social_pension_insurances'))
          _socialInsuranceRowFromLegacy(row, 'pension'),
      ];
      tables['social_contribution_records'] = [
        for (final row in snapshot.rows('social_medical_contribution_records'))
          _socialContributionRowFromLegacy(
            row,
            legacyIdKey: 'socialMedicalInsuranceId',
          ),
        for (final row in snapshot.rows('social_pension_contribution_records'))
          _socialContributionRowFromLegacy(
            row,
            legacyIdKey: 'socialPensionInsuranceId',
          ),
      ];
    }
    for (final table in BackupTables.insuranceV9.where(
      (table) => table.startsWith('social_'),
    )) {
      tables.remove(table);
    }
    return snapshot.copyWith(tables: tables);
  }

  static BackupSnapshot _upgradeBackupV10ToV11(BackupSnapshot snapshot) {
    return snapshot.copyWith(
      tables: {
        ...snapshot.tables,
        'account_reconciliation_snapshots': const <BackupJson>[],
      },
    );
  }

  static BackupSnapshot _upgradeBackupV12ToV13(BackupSnapshot snapshot) {
    return snapshot.copyWith(
      tables: {
        ...snapshot.tables,
        'commercial_insurances': [
          for (final row in snapshot.rows('commercial_insurances'))
            Map<String, Object?>.from(row)
              ..putIfAbsent('coverageAmountDescription', () => null)
              ..putIfAbsent('coverageSummary', () => null)
              ..putIfAbsent('coverageHighlights', () => null),
        ],
        'social_contribution_records': [
          for (final row in snapshot.rows('social_contribution_records'))
            Map<String, Object?>.from(row)
              ..['period'] = row['yearMonth']
              ..remove('yearMonth')
              ..putIfAbsent('contributionAmountMinor', () => null)
              ..putIfAbsent('note', () => null),
        ],
      },
    );
  }

  static BackupSnapshot _upgradeBackupV13ToV14(BackupSnapshot snapshot) {
    return snapshot.copyWith(
      tables: {
        ...snapshot.tables,
        'coverage_responsibilities': [
          for (final row in snapshot.rows('coverage_responsibilities'))
            Map<String, Object?>.from(row)
              ..putIfAbsent('description', () => null)
              ..update(
                'kind',
                (value) => switch (value) {
                  'criticalIllness' || 'accident' || 'life' => 'other',
                  _ => value,
                },
              ),
        ],
      },
    );
  }

  static BackupSnapshot _upgradeBackupV14ToV15(BackupSnapshot snapshot) {
    return snapshot.copyWith(
      tables: {
        ...snapshot.tables,
        'commercial_insurances': [
          for (final row in snapshot.rows('commercial_insurances'))
            Map<String, Object?>.from(row)
              ..putIfAbsent('policyholderName', () => null)
              ..putIfAbsent('beneficiaryDescription', () => null)
              ..putIfAbsent('waitingPeriodDescription', () => null)
              ..putIfAbsent('preExistingConditionDescription', () => null)
              ..putIfAbsent('exclusionsDescription', () => null),
        ],
      },
    );
  }

  static BackupSnapshot _upgradeBackupV15ToV16(BackupSnapshot snapshot) {
    return snapshot.copyWith(
      tables: {
        ...snapshot.tables,
        'commercial_insurances': [
          for (final row in snapshot.rows('commercial_insurances'))
            _upgradeExclusionsV15ToV16(row),
        ],
      },
    );
  }

  static BackupJson _upgradeExclusionsV15ToV16(BackupJson row) {
    String? text(String key) {
      final value = row[key];
      if (value == null) return null;
      if (value is! String) {
        throw BackupValidationException('commercial_insurances.$key 不是有效的文本。');
      }
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }

    final legacy = text('preExistingConditionDescription');
    final exclusions = text('exclusionsDescription');
    final merged = legacy == null || legacy == exclusions
        ? exclusions
        : exclusions == null
        ? legacy
        : '$legacy\n$exclusions';
    return Map<String, Object?>.from(row)
      ..remove('preExistingConditionDescription')
      ..['exclusionsDescription'] = merged;
  }

  static BackupSnapshot _upgradeBackupV16ToV17(BackupSnapshot snapshot) {
    const legacyPresets = {'blue', 'green', 'orange', 'pink', 'purple', 'teal'};
    return snapshot.copyWith(
      tables: {
        ...snapshot.tables,
        'insured_people': [
          for (final row in snapshot.rows('insured_people'))
            if (legacyPresets.contains(row['avatarPreset']))
              {
                ...row,
                'avatarPreset': switch ((row['relationship'], row['gender'])) {
                  ('parent', 'male') => 'father',
                  ('parent', 'female') => 'mother',
                  ('child', 'male') => 'son',
                  ('child', 'female') => 'daughter',
                  (_, 'female') => 'female',
                  _ => 'male',
                },
              }
            else
              row,
        ],
      },
    );
  }

  static BackupJson _socialInsuranceRowFromLegacy(BackupJson row, String type) {
    return Map<String, Object?>.from(row)..['insuranceType'] = type;
  }

  static BackupJson _socialContributionRowFromLegacy(
    BackupJson row, {
    required String legacyIdKey,
  }) {
    return Map<String, Object?>.from(row)
      ..['socialInsuranceId'] = row[legacyIdKey]
      ..remove(legacyIdKey);
  }

  static BackupSnapshot _upgradeBackupV19ToV20(BackupSnapshot snapshot) {
    try {
      final converted = upgradeAssetViewOrganizationV20(
        accounts: snapshot.rows('accounts'),
        groups: snapshot.rows('account_groups'),
        views: snapshot.rows('asset_views'),
      );
      return snapshot.copyWith(
        tables: {
          ...snapshot.tables,
          'accounts': converted.accounts,
          'asset_views': converted.views,
        }..remove('account_groups'),
      );
    } on FormatException {
      throw const BackupValidationException('旧资产视图配置无法升级。');
    }
  }

  static BackupSnapshot _upgradeBackupV20ToV21(BackupSnapshot snapshot) {
    return snapshot.copyWith(
      tables: {
        ...snapshot.tables,
        for (final table in [
          'accounts',
          'amortization_plans',
          'transactions',
          'transaction_lines',
          'entries',
        ])
          table: [
            for (final row in snapshot.rows(table))
              {
                ...row,
                'currencyCode': 'CNY',
                if (table == 'transactions')
                  'baseAmountMinor': row['primaryAmountMinor'],
                if (table == 'transaction_lines' || table == 'entries')
                  'baseAmountMinor': row['amountMinor'],
              },
          ],
        'transaction_booking_rates': [
          for (final tx in snapshot.rows('transactions'))
            {'transactionId': tx['id'], 'currencyCode': 'CNY', 'rate': '1'},
        ],
      },
    );
  }

  // Frozen table membership of the release v9 contract.
  static const _v9Tables = <String>{
    'accounts',
    'transactions',
    'transaction_lines',
    'entries',
    'tags',
    'transaction_tags',
    'counterparties',
    'budgets',
    'credit_liability_accounts',
    'bills',
    'bill_items',
    'bill_generation_suppressions',
    'installment_products',
    'installment_product_stage_configs',
    'installment_stage_configs',
    'installment_contracts',
    'installment_schedules',
    'installment_refund_reductions',
    'reference_rates',
    'installment_repricing_records',
    'installment_repricing_configs',
    'installment_interest_adjustments',
    'repayments',
    'repayment_items',
    'import_entity_mappings',
    'import_batches',
    'import_batch_items',
    'advance_cases',
    'amortization_plans',
    'amortization_periods',
    'amortization_refunds',
    'amortization_terminations',
    'amortization_allocations',
    'insured_people',
    'commercial_insurances',
    'commercial_insurance_insured_people',
    'coverage_responsibilities',
    'responsibility_points',
    'insurance_attachments',
    'account_groups',
    'social_medical_insurances',
    'social_medical_contribution_records',
    'social_pension_insurances',
    'social_pension_contribution_records',
  };

  static Set<String> requiredTablesFor(int version) {
    if (version == BackupManifest.currentBackupSchemaVersion) {
      return BackupTables.all.toSet();
    }
    final tables = {..._v9Tables};
    if (version >= 10) {
      tables.removeAll(const [
        'social_medical_insurances',
        'social_medical_contribution_records',
        'social_pension_insurances',
        'social_pension_contribution_records',
      ]);
      tables.addAll(const ['social_insurances', 'social_contribution_records']);
    }
    if (version >= 11) tables.add('account_reconciliation_snapshots');
    if (version >= 18) tables.add('books');
    if (version >= 19) tables.add('asset_views');
    if (version >= 20) tables.remove('account_groups');
    return tables;
  }
}
