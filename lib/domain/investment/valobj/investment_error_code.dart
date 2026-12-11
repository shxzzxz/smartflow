import '../../../core/error/app_error_code.dart';
import '../../../core/error/app_exception.dart';

enum InvestmentErrorCode implements AppErrorCode {
  invalid('invalid', '投资活动参数不合法。'),
  unavailable('unavailable', '交易平台、产品或投资账户不可用。'),
  conflict('conflict', '投资活动不存在，或本次操作与已有记录冲突。'),
  oversold('oversold', '历史活动发生超卖。');

  const InvestmentErrorCode(this.suffix, this.defaultMessage);
  final String suffix;
  @override
  String get code => 'investment.$suffix';
  @override
  final String defaultMessage;
}

Never invalidInvestment([String? message]) =>
    throw BusinessException(InvestmentErrorCode.invalid, message: message);
