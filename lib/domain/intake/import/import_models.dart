import 'dart:typed_data';

import '../../../core/money/booking_rates.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/patch/patch.dart';

/// A supported external import source. Each source owns its file semantics;
/// adding a source must not change the behavior of another source.
enum ImportSource { yimu, alipay, wechat, jd }

enum ImportEntityKind { account, category }

enum ImportCategoryKind { income, expense }

/// SmartFlow target semantics used consistently by mapping, review, and
/// target creation. Account descriptors express product profiles, not merely
/// ledger asset/liability roles.
enum ImportTargetDescriptor {
  incomeCategory,
  expenseCategory,
  fundAccount,
  advanceAccount,
  receivableAccount,
  prepaidExpenseAccount,
  payableAccount,
  deferredIncomeAccount,
  creditAccount,
  loanAccount,
  ghostAccount,
  unsupported,
}

enum ImportOperationKind {
  expense,
  income,
  transfer,
  refund,
  advance,
  advanceCollection,
  advanceSettlement,
  repayment,
  interestExpense,
  borrowing,
  lending,
  receivableCollection,
  openingBalance,
}

enum ImportIssueSeverity { fatal, blocking, warning }

/// Source-neutral description of one logical file type in an import bundle.
class ImportSourceFileType {
  const ImportSourceFileType({
    required this.source,
    required this.key,
    required this.label,
  });

  final ImportSource source;
  final String key;
  final String label;

  @override
  bool operator ==(Object other) {
    return other is ImportSourceFileType &&
        other.source == source &&
        other.key == key;
  }

  @override
  int get hashCode => Object.hash(source, key);
}

/// Alias used by callers that describe parser problems as "problems".
typedef ImportProblemSeverity = ImportIssueSeverity;

class ImportIssue {
  const ImportIssue({
    required this.code,
    required this.message,
    required this.severity,
    this.rowNumber,
    this.fileType,
  });

  final String code;
  final String message;
  final ImportIssueSeverity severity;
  final int? rowNumber;
  final ImportSourceFileType? fileType;

  bool get isFatal => severity == ImportIssueSeverity.fatal;
  bool get isBlocking => severity == ImportIssueSeverity.blocking;
  bool get isWarning => severity == ImportIssueSeverity.warning;
}

class ImportFilePayload {
  ImportFilePayload({required this.name, required Uint8List bytes})
    : bytes = Uint8List.fromList(bytes);

  final String name;
  final Uint8List bytes;
}

class ImportBundle {
  ImportBundle({required Iterable<ImportFilePayload> files})
    : files = List.unmodifiable(files);

  final List<ImportFilePayload> files;
}

class ImportFileParseResult {
  ImportFileParseResult({
    required this.fileIndex,
    required this.fileName,
    this.fileType,
    Iterable<ImportIssue> fatalIssues = const [],
  }) : fatalIssues = List.unmodifiable(fatalIssues);

  final int fileIndex;
  final String fileName;
  final ImportSourceFileType? fileType;
  final List<ImportIssue> fatalIssues;

  bool get hasFatalIssues => fatalIssues.isNotEmpty;
}

class ImportSourceEntity {
  const ImportSourceEntity({
    required this.source,
    required this.kind,
    required this.sourceEntityKey,
    required this.displayName,
    this.categoryKind,
    this.currency,
    this.isReviewPlaceholder = false,
    this.allowedTargetDescriptors = const {},
    this.preferredTargetDescriptor,
    this.hasTargetDescriptorConflict = false,
    this.hasCurrencyConflict = false,
  });

  final ImportSource source;
  final ImportEntityKind kind;
  final String sourceEntityKey;
  final String displayName;
  final ImportCategoryKind? categoryKind;
  final Currency? currency;

  final bool isReviewPlaceholder;
  final Set<ImportTargetDescriptor> allowedTargetDescriptors;
  final ImportTargetDescriptor? preferredTargetDescriptor;

  /// True when independent source facts imposed incompatible target
  /// descriptor constraints for the same stable source key.
  ///
  /// An empty [allowedTargetDescriptors] normally means "no extra source
  /// constraint". This flag keeps that state distinct from an empty
  /// intersection, which must block the affected mapping until the source
  /// conflict is resolved.
  final bool hasTargetDescriptorConflict;
  final bool hasCurrencyConflict;

  bool get isMissingAccountPlaceholder =>
      kind == ImportEntityKind.account && isReviewPlaceholder;

  ImportSourceEntity copyWith({
    ImportSource? source,
    ImportEntityKind? kind,
    String? sourceEntityKey,
    String? displayName,
    Object? categoryKind = _entitySentinel,
    Object? currency = _entitySentinel,
    bool? isReviewPlaceholder,
    Set<ImportTargetDescriptor>? allowedTargetDescriptors,
    Object? preferredTargetDescriptor = _entitySentinel,
    bool? hasTargetDescriptorConflict,
    bool? hasCurrencyConflict,
  }) {
    return ImportSourceEntity(
      source: source ?? this.source,
      kind: kind ?? this.kind,
      sourceEntityKey: sourceEntityKey ?? this.sourceEntityKey,
      displayName: displayName ?? this.displayName,
      categoryKind: categoryKind == _entitySentinel
          ? this.categoryKind
          : categoryKind as ImportCategoryKind?,
      currency: currency == _entitySentinel
          ? this.currency
          : currency as Currency?,
      isReviewPlaceholder: isReviewPlaceholder ?? this.isReviewPlaceholder,
      allowedTargetDescriptors:
          allowedTargetDescriptors ?? this.allowedTargetDescriptors,
      preferredTargetDescriptor: preferredTargetDescriptor == _entitySentinel
          ? this.preferredTargetDescriptor
          : preferredTargetDescriptor as ImportTargetDescriptor?,
      hasTargetDescriptorConflict:
          hasTargetDescriptorConflict ?? this.hasTargetDescriptorConflict,
      hasCurrencyConflict: hasCurrencyConflict ?? this.hasCurrencyConflict,
    );
  }
}

const Object _entitySentinel = Object();

class ImportAccountReference {
  const ImportAccountReference._({
    required this.sourceEntityKey,
    required this.displayName,
    required this.isExplicitNone,
    required this.isUnresolved,
  });

  const ImportAccountReference.source({
    required String sourceEntityKey,
    required String displayName,
  }) : this._(
         sourceEntityKey: sourceEntityKey,
         displayName: displayName,
         isExplicitNone: false,
         isUnresolved: false,
       );

  const ImportAccountReference.explicitNone()
    : this._(
        sourceEntityKey: null,
        displayName: null,
        isExplicitNone: true,
        isUnresolved: false,
      );

  const ImportAccountReference.unresolved({
    String? sourceEntityKey,
    String? displayName,
  }) : this._(
         sourceEntityKey: sourceEntityKey,
         displayName: displayName,
         isExplicitNone: false,
         isUnresolved: true,
       );

  final String? sourceEntityKey;
  final String? displayName;
  final bool isExplicitNone;
  final bool isUnresolved;

  bool get needsMapping => sourceEntityKey != null;
}

class ImportCategoryReference {
  const ImportCategoryReference({
    required String sourceEntityKey,
    required this.path,
    required this.kind,
  }) : sourceEntityKey = sourceEntityKey,
       candidateKey = null,
       matchingText = '';

  /// A per-record category candidate with no persistent source identity.
  const ImportCategoryReference.inferred({
    required String candidateKey,
    required this.matchingText,
    required this.kind,
  }) : sourceEntityKey = null,
       path = '',
       candidateKey = candidateKey;

  final String? sourceEntityKey;
  final String path;
  final ImportCategoryKind kind;
  final String? candidateKey;
  final String matchingText;

  bool get isInferred => candidateKey != null;
  String get referenceKey => sourceEntityKey ?? candidateKey!;
}

sealed class ImportTransactionDraft {
  const ImportTransactionDraft({
    required this.amount,
    required this.occurredAt,
    required this.bookingRates,
    DateTime? postedAt,
    this.note,
    this.isExcludedFromStats = false,
    this.isExcludedFromBudget = false,
  }) : postedAt = postedAt ?? occurredAt;

  final Money amount;
  final BookingRates bookingRates;
  final DateTime occurredAt;
  final DateTime postedAt;
  final String? note;
  final bool isExcludedFromStats;
  final bool isExcludedFromBudget;

  ImportOperationKind get operationKind;

  Iterable<String> get sourceEntityKeys;

  ImportCategoryReference? get categoryReference => switch (this) {
    ImportExpenseDraft draft => draft.category,
    ImportIncomeDraft draft => draft.category,
    ImportAdvanceDraft draft => draft.category,
    _ => null,
  };
}

class ImportExpenseDraft extends ImportTransactionDraft {
  const ImportExpenseDraft({
    required super.amount,
    required this.paidFrom,
    required this.category,
    required super.occurredAt,
    super.postedAt,
    required super.bookingRates,
    super.note,
    super.isExcludedFromStats,
    super.isExcludedFromBudget,
  });

  final ImportAccountReference paidFrom;
  final ImportCategoryReference category;

  @override
  ImportOperationKind get operationKind => ImportOperationKind.expense;

  @override
  Iterable<String> get sourceEntityKeys => [
    if (paidFrom.sourceEntityKey != null) paidFrom.sourceEntityKey!,
    if (category.sourceEntityKey != null) category.sourceEntityKey!,
  ];
}

class ImportIncomeDraft extends ImportTransactionDraft {
  const ImportIncomeDraft({
    required super.amount,
    required this.receiveAccount,
    required this.category,
    required super.occurredAt,
    super.postedAt,
    required super.bookingRates,
    super.note,
    super.isExcludedFromStats,
    super.isExcludedFromBudget,
  });

  final ImportAccountReference receiveAccount;
  final ImportCategoryReference category;

  @override
  ImportOperationKind get operationKind => ImportOperationKind.income;

  @override
  Iterable<String> get sourceEntityKeys => [
    if (receiveAccount.sourceEntityKey != null) receiveAccount.sourceEntityKey!,
    if (category.sourceEntityKey != null) category.sourceEntityKey!,
  ];
}

class ImportRefundDraft extends ImportTransactionDraft {
  const ImportRefundDraft({
    required super.amount,
    required this.refundTo,
    required super.occurredAt,
    super.postedAt,
    required super.bookingRates,
    super.note,
  });

  final ImportAccountReference refundTo;

  @override
  ImportOperationKind get operationKind => ImportOperationKind.refund;

  @override
  Iterable<String> get sourceEntityKeys => [
    if (refundTo.sourceEntityKey != null) refundTo.sourceEntityKey!,
  ];
}

class ImportAdvanceDraft extends ImportTransactionDraft {
  const ImportAdvanceDraft({
    required super.amount,
    required this.receivableAccount,
    required this.paidFrom,
    required this.category,
    required super.occurredAt,
    super.postedAt,
    required super.bookingRates,
    super.note,
    super.isExcludedFromStats,
    super.isExcludedFromBudget,
  });

  final ImportAccountReference receivableAccount;
  final ImportAccountReference paidFrom;
  final ImportCategoryReference category;

  @override
  ImportOperationKind get operationKind => ImportOperationKind.advance;

  @override
  Iterable<String> get sourceEntityKeys => [
    if (receivableAccount.sourceEntityKey != null)
      receivableAccount.sourceEntityKey!,
    if (paidFrom.sourceEntityKey != null) paidFrom.sourceEntityKey!,
    if (category.sourceEntityKey != null) category.sourceEntityKey!,
  ];
}

class ImportAdvanceCollectionDraft extends ImportTransactionDraft {
  const ImportAdvanceCollectionDraft({
    required super.amount,
    required this.receivableAccount,
    required this.receiveAccount,
    required super.occurredAt,
    super.postedAt,
    required super.bookingRates,
    super.note,
  });

  final ImportAccountReference receivableAccount;
  final ImportAccountReference receiveAccount;

  @override
  ImportOperationKind get operationKind =>
      ImportOperationKind.advanceCollection;

  @override
  Iterable<String> get sourceEntityKeys => [
    if (receivableAccount.sourceEntityKey != null)
      receivableAccount.sourceEntityKey!,
    if (receiveAccount.sourceEntityKey != null) receiveAccount.sourceEntityKey!,
  ];
}

class ImportAdvanceSettlementDraft extends ImportTransactionDraft {
  const ImportAdvanceSettlementDraft({
    required this.actualReceivedAmount,
    required this.receivableAccount,
    required this.receiveAccount,
    required super.occurredAt,
    super.postedAt,
    required super.bookingRates,
    super.note,
  }) : super(amount: actualReceivedAmount);

  final Money actualReceivedAmount;
  final ImportAccountReference receivableAccount;
  final ImportAccountReference receiveAccount;

  @override
  ImportOperationKind get operationKind =>
      ImportOperationKind.advanceSettlement;

  @override
  Iterable<String> get sourceEntityKeys => [
    if (receivableAccount.sourceEntityKey != null)
      receivableAccount.sourceEntityKey!,
    if (receiveAccount.sourceEntityKey != null) receiveAccount.sourceEntityKey!,
  ];
}

class ImportTransferDraft extends ImportTransactionDraft {
  const ImportTransferDraft({
    required super.amount,
    required this.fromAccount,
    required this.toAccount,
    this.feeAmount,
    required super.occurredAt,
    super.postedAt,
    required super.bookingRates,
    super.note,
  });

  final ImportAccountReference fromAccount;
  final ImportAccountReference toAccount;
  final Money? feeAmount;

  @override
  ImportOperationKind get operationKind => ImportOperationKind.transfer;

  @override
  Iterable<String> get sourceEntityKeys => [
    if (fromAccount.sourceEntityKey != null) fromAccount.sourceEntityKey!,
    if (toAccount.sourceEntityKey != null) toAccount.sourceEntityKey!,
  ];
}

class ImportRepaymentDraft extends ImportTransactionDraft {
  ImportRepaymentDraft({
    required this.principal,
    required this.liabilityAccount,
    required this.paidFrom,
    this.interest,
    this.fee,
    this.discount,
    required super.occurredAt,
    super.postedAt,
    required super.bookingRates,
    super.note,
  }) : super(
         amount:
             principal +
             (interest ?? Money.zero(principal.currency)) +
             (fee ?? Money.zero(principal.currency)) -
             (discount ?? Money.zero(principal.currency)),
       );

  final Money principal;
  final Money? interest;
  final Money? fee;
  final Money? discount;
  final ImportAccountReference liabilityAccount;
  final ImportAccountReference paidFrom;

  @override
  ImportOperationKind get operationKind => ImportOperationKind.repayment;

  @override
  Iterable<String> get sourceEntityKeys => [
    if (liabilityAccount.sourceEntityKey != null)
      liabilityAccount.sourceEntityKey!,
    if (paidFrom.sourceEntityKey != null) paidFrom.sourceEntityKey!,
  ];
}

class ImportInterestExpenseDraft extends ImportTransactionDraft {
  const ImportInterestExpenseDraft({
    required super.amount,
    required this.paidFrom,
    required super.occurredAt,
    super.postedAt,
    required super.bookingRates,
    super.note,
  });

  final ImportAccountReference paidFrom;

  @override
  ImportOperationKind get operationKind => ImportOperationKind.interestExpense;

  @override
  Iterable<String> get sourceEntityKeys => [
    if (paidFrom.sourceEntityKey != null) paidFrom.sourceEntityKey!,
  ];
}

class ImportBorrowingDraft extends ImportTransactionDraft {
  const ImportBorrowingDraft({
    required super.amount,
    required this.liabilityAccount,
    required this.receiveAccount,
    required super.occurredAt,
    super.postedAt,
    required super.bookingRates,
    super.note,
  });

  final ImportAccountReference liabilityAccount;
  final ImportAccountReference receiveAccount;

  @override
  ImportOperationKind get operationKind => ImportOperationKind.borrowing;

  @override
  Iterable<String> get sourceEntityKeys => [
    if (liabilityAccount.sourceEntityKey != null)
      liabilityAccount.sourceEntityKey!,
    if (receiveAccount.sourceEntityKey != null) receiveAccount.sourceEntityKey!,
  ];
}

class ImportLendingDraft extends ImportTransactionDraft {
  const ImportLendingDraft({
    required super.amount,
    required this.receivableAccount,
    required this.paidFrom,
    required super.occurredAt,
    super.postedAt,
    required super.bookingRates,
    super.note,
  });

  final ImportAccountReference receivableAccount;
  final ImportAccountReference paidFrom;

  @override
  ImportOperationKind get operationKind => ImportOperationKind.lending;

  @override
  Iterable<String> get sourceEntityKeys => [
    if (receivableAccount.sourceEntityKey != null)
      receivableAccount.sourceEntityKey!,
    if (paidFrom.sourceEntityKey != null) paidFrom.sourceEntityKey!,
  ];
}

class ImportReceivableCollectionDraft extends ImportTransactionDraft {
  ImportReceivableCollectionDraft({
    required this.principal,
    required this.receivableAccount,
    required this.receiveAccount,
    this.interest,
    required super.occurredAt,
    super.postedAt,
    required super.bookingRates,
    super.note,
  }) : super(amount: principal + (interest ?? Money.zero(principal.currency)));

  final Money principal;
  final Money? interest;
  final ImportAccountReference receivableAccount;
  final ImportAccountReference receiveAccount;

  @override
  ImportOperationKind get operationKind =>
      ImportOperationKind.receivableCollection;

  @override
  Iterable<String> get sourceEntityKeys => [
    if (receivableAccount.sourceEntityKey != null)
      receivableAccount.sourceEntityKey!,
    if (receiveAccount.sourceEntityKey != null) receiveAccount.sourceEntityKey!,
  ];
}

enum ImportOpeningBalanceAccountKind { receivable, liability }

class ImportOpeningBalanceDraft extends ImportTransactionDraft {
  ImportOpeningBalanceDraft({
    required super.amount,
    required this.account,
    this.accountKind = ImportOpeningBalanceAccountKind.liability,
    required super.occurredAt,
    super.postedAt,
    required super.bookingRates,
    super.note,
  });

  final ImportAccountReference account;
  final ImportOpeningBalanceAccountKind accountKind;

  @override
  ImportOperationKind get operationKind => ImportOperationKind.openingBalance;

  @override
  Iterable<String> get sourceEntityKeys => [
    if (account.sourceEntityKey != null) account.sourceEntityKey!,
  ];
}

class ImportTransactionGroupDraft {
  ImportTransactionGroupDraft({
    required this.topLevel,
    Iterable<ImportTransactionDraft> children = const [],
    required this.sourceOperationFingerprint,
    required this.fingerprintVersion,
    this.sourceOperationKey,
    Iterable<ImportIssue> issues = const [],
  }) : children = List.unmodifiable(children),
       issues = List.unmodifiable(issues);

  final ImportTransactionDraft topLevel;
  final List<ImportTransactionDraft> children;
  final String? sourceOperationKey;
  final String sourceOperationFingerprint;
  final int fingerprintVersion;
  final List<ImportIssue> issues;

  Iterable<ImportTransactionDraft> get transactions sync* {
    yield topLevel;
    yield* children;
  }

  bool get hasBlockingIssues =>
      issues.any((issue) => issue.severity == ImportIssueSeverity.blocking);

  bool get hasWarnings =>
      issues.any((issue) => issue.severity == ImportIssueSeverity.warning);

  /// Returns a new group while preserving its source identity.  Review edits
  /// must never recalculate the fingerprint or operation key: those values
  /// describe the source facts before mapping and user adjustments.
  ImportTransactionGroupDraft copyWith({
    ImportTransactionDraft? topLevel,
    Iterable<ImportTransactionDraft>? children,
    Iterable<ImportIssue>? issues,
  }) {
    return ImportTransactionGroupDraft(
      topLevel: topLevel ?? this.topLevel,
      children: children ?? this.children,
      sourceOperationKey: sourceOperationKey,
      sourceOperationFingerprint: sourceOperationFingerprint,
      fingerprintVersion: fingerprintVersion,
      issues: issues ?? this.issues,
    );
  }
}

class ImportFilteredRecord {
  const ImportFilteredRecord({
    required this.reasonCode,
    required this.reason,
    required this.fileType,
    this.rowNumber,
  });

  final String reasonCode;
  final String reason;
  final ImportSourceFileType fileType;
  final int? rowNumber;
}

class ImportParseResult {
  ImportParseResult({
    required this.source,
    Iterable<ImportFileParseResult> fileResults = const [],
    Iterable<ImportSourceEntity> sourceEntities = const [],
    Iterable<ImportTransactionGroupDraft> groups = const [],
    Iterable<ImportFilteredRecord> filteredRecords = const [],
    Iterable<ImportIssue> issues = const [],
    Iterable<ImportIssue> fatalIssues = const [],
  }) : fileResults = List.unmodifiable(fileResults),
       sourceEntities = List.unmodifiable(sourceEntities),
       groups = List.unmodifiable(groups),
       filteredRecords = List.unmodifiable(filteredRecords),
       issues = List.unmodifiable(issues),
       fatalIssues = List.unmodifiable(fatalIssues);

  final ImportSource source;
  final List<ImportFileParseResult> fileResults;
  final List<ImportSourceEntity> sourceEntities;
  final List<ImportTransactionGroupDraft> groups;
  final List<ImportFilteredRecord> filteredRecords;
  final List<ImportIssue> issues;
  final List<ImportIssue> fatalIssues;

  List<ImportCategoryReference> get inferredCategories {
    final categories = <String, ImportCategoryReference>{};
    for (final group in groups) {
      for (final draft in group.transactions) {
        final category = draft.categoryReference;
        if (category != null && category.isInferred) {
          categories.putIfAbsent(category.referenceKey, () => category);
        }
      }
    }
    return List.unmodifiable(categories.values);
  }

  List<ImportSourceEntity> get sourceAccounts => sourceEntities
      .where((entity) => entity.kind == ImportEntityKind.account)
      .toList(growable: false);

  List<ImportSourceEntity> get sourceCategories => sourceEntities
      .where((entity) => entity.kind == ImportEntityKind.category)
      .toList(growable: false);

  bool get hasFatalIssues => fatalIssues.isNotEmpty;

  ImportParseResult copyWith({
    ImportSource? source,
    Iterable<ImportFileParseResult>? fileResults,
    Iterable<ImportSourceEntity>? sourceEntities,
    Iterable<ImportTransactionGroupDraft>? groups,
    Iterable<ImportFilteredRecord>? filteredRecords,
    Iterable<ImportIssue>? issues,
    Iterable<ImportIssue>? fatalIssues,
  }) {
    return ImportParseResult(
      source: source ?? this.source,
      fileResults: fileResults ?? this.fileResults,
      sourceEntities: sourceEntities ?? this.sourceEntities,
      groups: groups ?? this.groups,
      filteredRecords: filteredRecords ?? this.filteredRecords,
      issues: issues ?? this.issues,
      fatalIssues: fatalIssues ?? this.fatalIssues,
    );
  }
}

/// User-editable fields for one draft during import review.
///
/// A null scalar means "keep the parsed value". Nullable fields use [Patch]
/// so the review can explicitly clear a note or an optional repayment part.
/// The operation kind and group structure are intentionally absent from this
/// object; callers cannot change them through the review API.
class ImportDraftEdit {
  const ImportDraftEdit({
    this.amount,
    this.bookingRates,
    this.occurredAt,
    this.postedAt,
    this.note,
    this.interest,
    this.fee,
    this.discount,
    this.transferFee,
  });

  final Money? amount;
  final BookingRates? bookingRates;
  final DateTime? occurredAt;
  final DateTime? postedAt;
  final Patch<String?>? note;
  final Patch<Money?>? interest;
  final Patch<Money?>? fee;
  final Patch<Money?>? discount;
  final Patch<Money?>? transferFee;
}

/// Applies review-editable fields while retaining source references and
/// operation semantics.  Account/category changes are represented separately
/// by import mapping overrides, not by replacing source identity here.
ImportTransactionDraft applyImportDraftEdit(
  ImportTransactionDraft draft,
  ImportDraftEdit edit,
) {
  final occurredAt = edit.occurredAt ?? draft.occurredAt;
  final postedAt = edit.postedAt ?? draft.postedAt;
  final note = edit.note.applyTo(draft.note);
  switch (draft) {
    case ImportExpenseDraft draft:
      return ImportExpenseDraft(
        amount: edit.amount ?? draft.amount,
        paidFrom: draft.paidFrom,
        category: draft.category,
        occurredAt: occurredAt,
        postedAt: postedAt,
        bookingRates: edit.bookingRates ?? draft.bookingRates,
        note: note,
        isExcludedFromStats: draft.isExcludedFromStats,
        isExcludedFromBudget: draft.isExcludedFromBudget,
      );
    case ImportIncomeDraft draft:
      return ImportIncomeDraft(
        amount: edit.amount ?? draft.amount,
        receiveAccount: draft.receiveAccount,
        category: draft.category,
        occurredAt: occurredAt,
        postedAt: postedAt,
        bookingRates: edit.bookingRates ?? draft.bookingRates,
        note: note,
        isExcludedFromStats: draft.isExcludedFromStats,
        isExcludedFromBudget: draft.isExcludedFromBudget,
      );
    case ImportRefundDraft draft:
      return ImportRefundDraft(
        amount: edit.amount ?? draft.amount,
        refundTo: draft.refundTo,
        occurredAt: occurredAt,
        postedAt: postedAt,
        bookingRates: edit.bookingRates ?? draft.bookingRates,
        note: note,
      );
    case ImportAdvanceDraft draft:
      return ImportAdvanceDraft(
        amount: edit.amount ?? draft.amount,
        receivableAccount: draft.receivableAccount,
        paidFrom: draft.paidFrom,
        category: draft.category,
        occurredAt: occurredAt,
        postedAt: postedAt,
        bookingRates: edit.bookingRates ?? draft.bookingRates,
        note: note,
        isExcludedFromStats: draft.isExcludedFromStats,
        isExcludedFromBudget: draft.isExcludedFromBudget,
      );
    case ImportAdvanceCollectionDraft draft:
      return ImportAdvanceCollectionDraft(
        amount: edit.amount ?? draft.amount,
        receivableAccount: draft.receivableAccount,
        receiveAccount: draft.receiveAccount,
        occurredAt: occurredAt,
        postedAt: postedAt,
        bookingRates: edit.bookingRates ?? draft.bookingRates,
        note: note,
      );
    case ImportAdvanceSettlementDraft draft:
      final amount = edit.amount ?? draft.actualReceivedAmount;
      return ImportAdvanceSettlementDraft(
        actualReceivedAmount: amount,
        receivableAccount: draft.receivableAccount,
        receiveAccount: draft.receiveAccount,
        occurredAt: occurredAt,
        postedAt: postedAt,
        bookingRates: edit.bookingRates ?? draft.bookingRates,
        note: note,
      );
    case ImportTransferDraft draft:
      return ImportTransferDraft(
        amount: edit.amount ?? draft.amount,
        fromAccount: draft.fromAccount,
        toAccount: draft.toAccount,
        feeAmount:
            edit.transferFee?.applyTo(draft.feeAmount) ?? draft.feeAmount,
        occurredAt: occurredAt,
        postedAt: postedAt,
        bookingRates: edit.bookingRates ?? draft.bookingRates,
        note: note,
      );
    case ImportRepaymentDraft draft:
      return ImportRepaymentDraft(
        principal: edit.amount ?? draft.principal,
        liabilityAccount: draft.liabilityAccount,
        paidFrom: draft.paidFrom,
        interest: edit.interest?.applyTo(draft.interest) ?? draft.interest,
        fee: edit.fee?.applyTo(draft.fee) ?? draft.fee,
        discount: edit.discount?.applyTo(draft.discount) ?? draft.discount,
        occurredAt: occurredAt,
        postedAt: postedAt,
        bookingRates: edit.bookingRates ?? draft.bookingRates,
        note: note,
      );
    case ImportInterestExpenseDraft draft:
      return ImportInterestExpenseDraft(
        amount: edit.amount ?? draft.amount,
        paidFrom: draft.paidFrom,
        occurredAt: occurredAt,
        postedAt: postedAt,
        bookingRates: edit.bookingRates ?? draft.bookingRates,
        note: note,
      );
    case ImportBorrowingDraft draft:
      return ImportBorrowingDraft(
        amount: edit.amount ?? draft.amount,
        liabilityAccount: draft.liabilityAccount,
        receiveAccount: draft.receiveAccount,
        occurredAt: occurredAt,
        postedAt: postedAt,
        bookingRates: edit.bookingRates ?? draft.bookingRates,
        note: note,
      );
    case ImportLendingDraft draft:
      return ImportLendingDraft(
        amount: edit.amount ?? draft.amount,
        receivableAccount: draft.receivableAccount,
        paidFrom: draft.paidFrom,
        occurredAt: occurredAt,
        postedAt: postedAt,
        bookingRates: edit.bookingRates ?? draft.bookingRates,
        note: note,
      );
    case ImportReceivableCollectionDraft draft:
      return ImportReceivableCollectionDraft(
        principal: edit.amount ?? draft.principal,
        receivableAccount: draft.receivableAccount,
        receiveAccount: draft.receiveAccount,
        interest: edit.interest?.applyTo(draft.interest) ?? draft.interest,
        occurredAt: occurredAt,
        postedAt: postedAt,
        bookingRates: edit.bookingRates ?? draft.bookingRates,
        note: note,
      );
    case ImportOpeningBalanceDraft draft:
      return ImportOpeningBalanceDraft(
        amount: edit.amount ?? draft.amount,
        account: draft.account,
        accountKind: draft.accountKind,
        occurredAt: occurredAt,
        postedAt: postedAt,
        bookingRates: edit.bookingRates ?? draft.bookingRates,
        note: note,
      );
  }
}
