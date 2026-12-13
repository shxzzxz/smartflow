import '../../../application/investment/investment_query_api.dart';
import '../../../core/time/date_label.dart';

String investmentQuoteDescription(InvestmentQuote quote) {
  final time = quote.price.time;
  final label = time == null ? '来源未提供时间' : formatDateTimeLabel(time.toLocal());
  return '${quote.basis} · ${quote.price.source.label} · $label';
}
