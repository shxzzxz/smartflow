import 'package:smartflow/core/money/currency.dart';
import '../../../../helper/booking_context_fixtures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/intake/import/import_models.dart';
import 'package:smartflow/domain/intake/import/service/import_target_compatibility.dart';

void main() {
  test('ordinary transfers require fund accounts on both sides', () {
    final requirements = ImportTargetCompatibilityPolicy.requirementsForDraft(
      ImportTransferDraft(
        bookingRates: testBookingRates(),
        amount: Money.parse('1', currency: Currency.cny),
        fromAccount: const ImportAccountReference.source(
          sourceEntityKey: 'account:from',
          displayName: 'From',
        ),
        toAccount: const ImportAccountReference.source(
          sourceEntityKey: 'account:to',
          displayName: 'To',
        ),
        occurredAt: DateTime(2026, 1, 1),
      ),
    ).toList(growable: false);

    expect(requirements.map((requirement) => requirement.sourceEntityKey), [
      'account:from',
      'account:to',
    ]);
    expect(
      requirements.every(
        (requirement) =>
            requirement.descriptors.length == 1 &&
            requirement.descriptors.contains(
              ImportTargetDescriptor.fundAccount,
            ),
      ),
      isTrue,
    );
  });

  test('source constraints narrow liability targets to loans', () {
    const loanEntity = ImportSourceEntity(
      source: ImportSource.yimu,
      kind: ImportEntityKind.account,
      sourceEntityKey: 'account:loan',
      displayName: 'Loan',
      allowedTargetDescriptors: {ImportTargetDescriptor.loanAccount},
    );

    expect(
      ImportTargetCompatibilityPolicy.supportsEntity(
        loanEntity,
        ImportTargetDescriptor.loanAccount,
      ),
      isTrue,
    );
    expect(
      ImportTargetCompatibilityPolicy.supportsEntity(
        loanEntity,
        ImportTargetDescriptor.creditAccount,
      ),
      isFalse,
    );
  });

  test('ordinary expense settlement accepts a payable account', () {
    const payable = ImportSourceEntity(
      source: ImportSource.jd,
      kind: ImportEntityKind.account,
      sourceEntityKey: 'account:先享后付',
      displayName: '先享后付',
      allowedTargetDescriptors: {ImportTargetDescriptor.payableAccount},
    );
    final requirements = ImportTargetCompatibilityPolicy.requirementsForDraft(
      ImportExpenseDraft(
        bookingRates: testBookingRates(),
        amount: Money.parse('10', currency: Currency.cny),
        paidFrom: const ImportAccountReference.source(
          sourceEntityKey: 'account:先享后付',
          displayName: '先享后付',
        ),
        category: const ImportCategoryReference(
          sourceEntityKey: 'category:expense:其他',
          path: '其他',
          kind: ImportCategoryKind.expense,
        ),
        occurredAt: DateTime(2026, 1, 1),
      ),
    ).toList(growable: false);

    expect(
      requirements
          .singleWhere(
            (requirement) => requirement.sourceEntityKey == 'account:先享后付',
          )
          .descriptors,
      contains(ImportTargetDescriptor.payableAccount),
    );
    expect(
      ImportTargetCompatibilityPolicy.supportsEntity(
        payable,
        ImportTargetDescriptor.payableAccount,
      ),
      isTrue,
    );
  });
}
