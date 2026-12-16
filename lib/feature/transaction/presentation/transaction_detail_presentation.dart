import '../../../application/ledger/ledger_query_api.dart';
import '../../../core/money/money.dart';
import 'package:smartflow/feature/shared/presentation/transaction_avatar_kind.dart';
import '../../shared/presentation/transaction_detail_amount.dart';
import 'package:smartflow/feature/shared/presentation/account_lookup.dart';
import 'package:smartflow/feature/shared/presentation/finance_labels.dart';
import 'package:smartflow/feature/shared/presentation/money_semantic.dart';

class DetailHero {
  const DetailHero({
    required this.businessPurpose,
    required this.hasMultipleCategories,
    required this.title,
    required this.amount,
    required this.semantic,
    required this.showSign,
    this.preferCategoryArtwork = false,
    this.avatarKind,
    this.subtitle,
    this.iconKey,
  });

  final String title;
  final BusinessPurpose businessPurpose;
  final bool hasMultipleCategories;
  final String? subtitle;
  final String? iconKey;
  final Money amount;
  final MoneySemantic semantic;
  final bool showSign;
  final bool preferCategoryArtwork;
  final TransactionAvatarKind? avatarKind;
}

class DetailAllocationBreakdown {
  const DetailAllocationBreakdown({
    required this.kind,
    required this.title,
    required this.items,
  });

  final DetailAllocationKind kind;
  final String title;
  final List<DetailAllocationItem> items;
}

enum DetailAllocationKind { category, account }

class DetailAllocationItem {
  const DetailAllocationItem({
    required this.title,
    required this.amount,
    this.iconKey,
  });

  final String title;
  final String? iconKey;
  final Money amount;
}

class DetailSheetItem {
  const DetailSheetItem({
    required this.id,
    required this.title,
    required this.occurredAtText,
    required this.amount,
    required this.semantic,
    required this.showSign,
  });

  final String id;
  final String title;
  final String occurredAtText;
  final Money amount;
  final MoneySemantic semantic;
  final bool showSign;
}

DetailHero transactionDetailHero({
  required TransactionReadModel detail,
  required AccountLookup accountLookup,
  Iterable<String> categoryAccountIds = const [],
  String? titleOverride,
  bool useCategoryIdentity = true,
  TransactionAvatarKind? avatarKind,
}) {
  final transaction = detail;
  final semantic = semanticForTransactionPurpose(transaction.businessPurpose);
  final categoryIds = useCategoryIdentity
      ? {
          for (final line in detail.categoryLines)
            if (line.accountId != null) line.accountId!,
          ...categoryAccountIds,
        }.toList(growable: false)
      : const <String>[];
  final hasMultipleCategories = categoryIds.length > 1;
  final category = categoryIds.length == 1
      ? accountLookup.find(categoryIds.single)
      : null;
  final title =
      titleOverride ??
      (hasMultipleCategories
          ? '多分类'
          : category?.name ??
                transactionPurposeLabel(transaction.businessPurpose));
  final counterparty = transaction.counterpartyName;
  final subtitle = counterparty != null && counterparty.isNotEmpty
      ? counterparty
      : null;

  return DetailHero(
    businessPurpose: transaction.businessPurpose,
    hasMultipleCategories: hasMultipleCategories,
    title: title,
    subtitle: subtitle,
    iconKey: useCategoryIdentity && !hasMultipleCategories
        ? category?.iconKey
        : null,
    preferCategoryArtwork: useCategoryIdentity && categoryIds.isNotEmpty,
    avatarKind: avatarKind,
    amount: signedAmountForSemantic(transaction.primaryAmount, semantic),
    semantic: semantic,
    showSign: semantic == MoneySemantic.income,
  );
}

List<DetailAllocationBreakdown> transactionDetailAllocationBreakdowns({
  required TransactionReadModel detail,
  required AccountLookup accountLookup,
  Iterable<AccountAmountAllocation> categoryAllocations = const [],
}) {
  final result = <DetailAllocationBreakdown>[];
  final categories = detail.categoryLines.toList();
  if (categories.length > 1) {
    result.add(
      DetailAllocationBreakdown(
        kind: DetailAllocationKind.category,
        title: '分类构成',
        items: [
          for (final line in categories) _allocationItem(line, accountLookup),
        ],
      ),
    );
  } else if (categoryAllocations.length > 1) {
    result.add(
      DetailAllocationBreakdown(
        kind: DetailAllocationKind.category,
        title: '分类构成',
        items: [
          for (final allocation in categoryAllocations)
            DetailAllocationItem(
              title:
                  accountLookup.find(allocation.accountId)?.name ??
                  allocation.accountId,
              iconKey: accountLookup.find(allocation.accountId)?.iconKey,
              amount: allocation.amount,
            ),
        ],
      ),
    );
  }

  final settlements = detail.settlementLines.toList();
  if (settlements.length > 1) {
    final roles = settlements.map((line) => line.role).toSet();
    if (roles.length == 1) {
      result.add(
        DetailAllocationBreakdown(
          kind: DetailAllocationKind.account,
          title: '账户构成',
          items: [
            for (final line in settlements)
              _allocationItem(line, accountLookup),
          ],
        ),
      );
    }
  }
  return result;
}

List<DetailSheetItem> refundSheetItems(
  Iterable<TransactionReadModel> children,
) {
  return children
      .where((child) => child.businessPurpose == BusinessPurpose.refund)
      .map(_listItemToSheetItem)
      .toList(growable: false);
}

List<DetailSheetItem> advanceSheetItems(
  Iterable<TransactionReadModel> children,
) {
  return children
      .where(
        (child) =>
            child.businessPurpose == BusinessPurpose.advanceCollection ||
            child.businessPurpose == BusinessPurpose.advanceSettlement,
      )
      .map(_listItemToSheetItem)
      .toList(growable: false);
}

String formatTransactionDetailDateTime(DateTime value) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${value.year}年${two(value.month)}月${two(value.day)}日 '
      '${two(value.hour)}:${two(value.minute)}';
}

Money? transactionTransferFee(TransactionReadModel detail) {
  if (detail.businessPurpose != BusinessPurpose.transfer) {
    return null;
  }
  final amount = sumTransactionLineAmount(detail, TransactionRole.fee);
  return amount.minorUnits > 0 ? amount : null;
}

Money? transactionTransferDiscount(TransactionReadModel detail) {
  if (detail.businessPurpose != BusinessPurpose.transfer) {
    return null;
  }
  final amount = sumTransactionLineAmount(detail, TransactionRole.discount);
  return amount.minorUnits > 0 ? amount : null;
}

Money? transactionTransferActualOutflow(TransactionReadModel detail) {
  if (detail.businessPurpose != BusinessPurpose.transfer) {
    return null;
  }
  final fee =
      transactionTransferFee(detail) ??
      Money.zero(detail.primaryAmount.currency);
  final discount =
      transactionTransferDiscount(detail) ??
      Money.zero(detail.primaryAmount.currency);
  if (fee.minorUnits == 0 && discount.minorUnits == 0) return null;
  return detail.primaryAmount + fee - discount;
}

MoneySemantic semanticForTransactionPurpose(BusinessPurpose purpose) {
  return switch (purpose) {
    BusinessPurpose.dailyExpense ||
    BusinessPurpose.advance ||
    BusinessPurpose.debtRepayment => MoneySemantic.expense,
    BusinessPurpose.badDebt => MoneySemantic.expense,
    BusinessPurpose.dailyIncome ||
    BusinessPurpose.refund ||
    BusinessPurpose.advanceCollection ||
    BusinessPurpose.advanceSettlement ||
    BusinessPurpose.borrowing => MoneySemantic.income,
    BusinessPurpose.debtRelief => MoneySemantic.income,
    BusinessPurpose.transfer ||
    BusinessPurpose.lending ||
    BusinessPurpose.receivableCollection ||
    BusinessPurpose.openingBalance ||
    BusinessPurpose.balanceAdjustment => MoneySemantic.neutral,
  };
}

Money signedAmountForSemantic(Money money, MoneySemantic semantic) {
  if (semantic == MoneySemantic.expense) {
    return -money;
  }
  return money;
}

DetailSheetItem _listItemToSheetItem(TransactionReadModel item) {
  final semantic = semanticForTransactionPurpose(item.businessPurpose);
  return DetailSheetItem(
    id: item.id,
    title: transactionPurposeLabel(item.businessPurpose),
    occurredAtText: formatTransactionDetailDateTime(item.occurredAt),
    amount: signedAmountForSemantic(item.primaryAmount, semantic),
    semantic: semantic,
    showSign: semantic == MoneySemantic.income,
  );
}

DetailAllocationItem _allocationItem(
  TransactionLine line,
  AccountLookup accountLookup,
) {
  final account = accountLookup.find(line.accountId!);
  return DetailAllocationItem(
    title: account?.name ?? line.accountId!,
    iconKey: account?.iconKey,
    amount: line.amount,
  );
}
