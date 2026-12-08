import '../../../../core/money/money.dart';
import '../../entity/transaction.dart';
import '../../entity/transaction_line.dart';
import '../../valobj/ledger_enum.dart';
import 'posting_rule.dart';

/// Books each independent allocation group once. IDs and line order are facts.
Transaction bookSingleCurrency(Transaction draft) {
  final original = draft.primaryAmount, rates = draft.bookingRates;
  final base = rates.book(original).baseAmount;
  final amounts = <String, Money>{};
  final groups = <EntryDirection?, List<TransactionLine>>{};
  for (final l in draft.lines) {
    if (l.amount.currency != original.currency) {
      throw ArgumentError('Mixed currencies in ${draft.businessPurpose.name}.');
    }
    (groups[entryDirectionFor(
              businessPurpose: draft.businessPurpose,
              role: l.role,
            )] ??=
            [])
        .add(l);
  }
  Money originalTotal(Iterable<TransactionLine> group) =>
      group.fold(Money.zero(original.currency), (sum, l) => sum + l.amount);
  void allocate(List<TransactionLine> group, Money total) {
    final booked = rates.allocate(total, [for (final l in group) l.amount]);
    for (var i = 0; i < group.length; i++) {
      amounts[group[i].id] = booked[i].baseAmount;
    }
  }

  if (draft.businessPurpose == BusinessPurpose.debtRepayment) {
    // The cash paid and discount are independently confirmed; their sum funds the debit side.
    var debitTotal = Money.zero(base.currency);
    for (final l in groups[EntryDirection.credit]!) {
      final booked = rates.book(l.amount).baseAmount;
      amounts[l.id] = booked;
      debitTotal += booked;
    }
    allocate(groups[EntryDirection.debit]!, debitTotal);
  } else {
    for (final group in groups.values) {
      final sum = originalTotal(group);
      final total = sum == original ? base : rates.book(sum).baseAmount;
      final cash = group
          .where((l) => l.role == TransactionRole.settlementIn)
          .toList();
      if (draft.businessPurpose == BusinessPurpose.advanceSettlement &&
          cash.isNotEmpty &&
          cash.length != group.length) {
        allocate(cash, base);
        allocate(
          group.where((l) => l.role != TransactionRole.settlementIn).toList(),
          total - base,
        );
      } else {
        allocate(group, total);
      }
    }
  }
  return draft.copyWith(
    baseAmount: base,
    lines: [
      for (final l in draft.lines)
        TransactionLine(
          id: l.id,
          transactionId: l.transactionId,
          lineNo: l.lineNo,
          role: l.role,
          accountId: l.accountId,
          amount: l.amount,
          baseAmount: amounts[l.id]!,
        ),
    ],
  );
}
