import '../../../core/error/app_exception.dart';
import '../entity/investment_activity.dart';
import 'investment_error_code.dart';

class InvestmentOversellException extends AppException {
  InvestmentOversellException(this.activity, this.shortfall)
    : super(
        InvestmentErrorCode.oversold,
        message:
            '${activity.occurredAt.toLocal()} 的活动超卖，缺少 ${shortfall / 1000000} 股／份。',
      );
  final InvestmentActivity activity;
  final int shortfall;
}
