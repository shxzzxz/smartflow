import '../../../../core/money/booking_rates.dart';
import '../../../../core/money/money.dart';
import '../../../../domain/investment/valobj/holding_key.dart';
import '../../../../domain/investment/valobj/investment_enum.dart';
import '../../../../domain/investment/valobj/investment_settlement.dart';
import '../../product/command/investment_product_command.dart';

class OpenInvestmentHoldingCommand {
  const OpenInvestmentHoldingCommand({
    required this.platformId,
    required this.product,
    required this.venue,
    required this.activityId,
    required this.bookId,
    required this.occurredAt,
    required this.quantity,
    required this.cost,
    required this.rates,
  });
  final String platformId;
  final InvestmentProductDraft product;
  final HoldingVenue venue;
  final String activityId;
  final String bookId;
  final DateTime occurredAt;
  final int quantity;
  final Money cost;
  final BookingRates rates;
}

/// User-confirmed facts; carried cost is calculated on recording.
class InvestmentActivityDraft {
  const InvestmentActivityDraft({
    required this.id,
    required this.key,
    required this.bookId,
    required this.kind,
    required this.occurredAt,
    required this.quantity,
    required this.amount,
    required this.fee,
    required this.rates,
    this.settlement,
    this.note,
  });
  final String id;
  final HoldingKey key;
  final String bookId;
  final InvestmentActivityKind kind;
  final DateTime occurredAt;
  final int quantity;
  final Money amount;
  final Money fee;
  final BookingRates rates;
  final InvestmentSettlement? settlement;
  final String? note;
}

class CreateInvestmentActivityCommand {
  const CreateInvestmentActivityCommand(this.activity);
  final InvestmentActivityDraft activity;
}

class ReviseInvestmentActivityCommand {
  const ReviseInvestmentActivityCommand({required this.activity});
  final InvestmentActivityDraft activity;
}

class DeleteInvestmentActivityCommand {
  const DeleteInvestmentActivityCommand({required this.id});
  final String id;
}
