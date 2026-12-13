import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/data_management/backup/backup_migration.dart';
import 'package:smartflow/application/data_management/backup/backup_models.dart';

void main() {
  test(
    'backup v23 to v24 preserves product facts without inferring exchange',
    () {
      final product = {
        'id': 'p',
        'code': '600000',
        'name': '浦发银行',
        'currencyCode': 'CNY',
        'kind': 'stock',
      };
      final upgraded = BackupMigration.upgrade(
        BackupSnapshot(
          tables: {
            'investment_products': [product],
          },
          preferences: {},
        ),
        fromVersion: 23,
      );
      expect(upgraded.rows('investment_products'), [
        {...product, 'exchange': null},
      ]);
      expect(product.containsKey('exchange'), false);
    },
  );
  test(
    'backup v22 to v23 migrates product, holding and activity relations',
    () {
      final snapshot = BackupSnapshot(
        tables: {
          'investment_products': [
            {
              'id': 'product-1',
              'market': 'sh',
              'code': '600000',
              'name': '浦发银行',
              'currencyCode': 'CNY',
              'kind': 'stock',
            },
          ],
          'investment_platform_products': [
            {
              'platformId': 'platform-1',
              'productId': 'product-1',
              'archived': true,
            },
          ],
          'investment_holdings': [
            {
              'platformId': 'platform-1',
              'productId': 'product-1',
              'venue': 'exchange',
              'quantity': 123000000,
              'cost': 456789,
            },
          ],
          'investment_activities': [
            {
              'id': 'activity-1',
              'platformId': 'platform-1',
              'productId': 'product-1',
              'venue': 'exchange',
              'bookId': 'book-1',
              'kind': 'opening',
              'occurredAt': 1700000000000,
              'quantity': 123000000,
              'amountMinor': 456789,
              'feeMinor': 0,
              'currencyCode': 'CNY',
              'ratesJson': '{"CNY":"1"}',
              'settlementJson': null,
              'note': null,
              'version': 4,
              'carriedCost': 456789,
            },
          ],
          'investment_projections': [
            {
              'activityId': 'activity-1',
              'role': 'openingAdjustment',
              'transactionId': 'transaction-1',
              'signature': 'sig-1',
            },
          ],
        },
        preferences: {'baseCurrency': 'CNY'},
      );

      final upgraded = BackupMigration.upgrade(snapshot, fromVersion: 22);

      expect(upgraded.rows('investment_products'), [
        {
          'id': 'product-1',
          'code': '600000',
          'name': '浦发银行',
          'currencyCode': 'CNY',
          'kind': 'stock',
          'exchange': null,
        },
      ]);
      expect(upgraded.rows('investment_platform_products'), isEmpty);
      expect(upgraded.rows('investment_holdings'), [
        {
          'platformId': 'platform-1',
          'productId': 'product-1',
          'venue': 'exchange',
          'quantity': 123000000,
          'cost': 456789,
          'id': '10:platform-19:product-1:exchange',
          'currencyCode': 'CNY',
          'archived': true,
        },
      ]);
      expect(upgraded.rows('investment_activities'), [
        {
          'id': 'activity-1',
          'bookId': 'book-1',
          'kind': 'opening',
          'occurredAt': 1700000000000,
          'quantity': 123000000,
          'amountMinor': 456789,
          'feeMinor': 0,
          'currencyCode': 'CNY',
          'ratesJson': '{"CNY":"1"}',
          'settlementJson': null,
          'note': null,
          'version': 4,
          'carriedCost': 456789,
          'holdingId': '10:platform-19:product-1:exchange',
        },
      ]);
      expect(
        upgraded.rows('investment_projections'),
        snapshot.rows('investment_projections'),
      );
      expect(upgraded.preferences, snapshot.preferences);
    },
  );
}
