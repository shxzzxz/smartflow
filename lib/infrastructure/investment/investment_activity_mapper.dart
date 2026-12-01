import 'package:drift/drift.dart';
import '../../domain/investment/portfolio.dart';
import '../database/app_database.dart';

InvestmentEvent investmentEventFromRow(InvestmentActivityRow e) => (
  id: e.id,
  book: e.bookId,
  product: e.productId,
  venue: InvestmentVenue.values.byName(e.venue),
  kind: InvestmentKind.values.byName(e.kind),
  time: e.occurredAt,
  quantity: e.quantityMicros,
  amount: e.amountMinor,
  fee: e.feeMinor,
  note: e.note,
);

InvestmentResult investmentResultFromRow(InvestmentActivityRow r) => (
  after: (quantity: r.quantityAfterMicros, cost: r.costAfterMinor),
  saleBasis: r.saleBasisMinor,
);

Future<InvestmentPortfolio> readInvestmentHoldings(
  AppDatabase db,
  String account,
) async {
  final rows = await db
      .customSelect(
        '''
    SELECT h.product_id, h.venue, h.quantity_after_micros, h.cost_after_minor, k.empty_opening
    FROM (SELECT account_id, product_id, venue,
            MAX(kind = 'opening') AND MAX(quantity_micros) = 0 AS empty_opening
          FROM investment_activities WHERE account_id = ? GROUP BY account_id, product_id, venue) k
    JOIN investment_activities h ON h.id = (
      SELECT id FROM investment_activities e WHERE e.account_id = k.account_id
        AND e.product_id = k.product_id AND e.venue = k.venue ORDER BY occurred_at DESC, id DESC LIMIT 1)
    ''',
        variables: [Variable(account)],
        readsFrom: {db.investmentActivities},
      )
      .get();
  final holdings = <HoldingKey, Holding>{};
  final emptyOpenings = <HoldingKey>{};
  for (final r in rows) {
    final key = (
      product: r.read<String>('product_id'),
      venue: InvestmentVenue.values.byName(r.read<String>('venue')),
    );
    holdings[key] = (
      quantity: r.read<int>('quantity_after_micros'),
      cost: r.read<int>('cost_after_minor'),
    );
    if (r.read<bool>('empty_opening')) emptyOpenings.add(key);
  }
  return InvestmentPortfolio(holdings, emptyOpenings);
}
