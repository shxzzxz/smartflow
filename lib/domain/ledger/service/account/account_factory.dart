import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/text/text_normalizer.dart';
import '../../entity/account.dart';
import '../../valobj/ledger_error_code.dart';
import '../../valobj/ledger_enum.dart';

class AccountFactory {
  const AccountFactory();

  Account createUserAccount({
    required String id,
    required String name,
    required AccountType type,
    Currency currency = defaultInputCurrency,
    AccountSubtype? subtype,
    String? profileKey,
    String? iconKey,
    String? note,
    bool isHidden = false,
  }) {
    final normalizedName = trimToNull(name);
    if (normalizedName == null) {
      throw BusinessException(
        LedgerErrorCode.accountInvalidCommand,
        message: 'Account name is required.',
      );
    }
    if (!type.isUserAccount) {
      throw BusinessException(
        LedgerErrorCode.accountInvalidCommand,
        message: 'Only asset and liability account can be created here.',
      );
    }
    if (!Account.isSubtypeCompatible(type: type, subtype: subtype)) {
      throw BusinessException(
        LedgerErrorCode.accountInvalidCommand,
        message: 'Account subtype does not match account type.',
      );
    }
    final normalizedProfileKey = trimToNull(profileKey);

    return Account(
      id: id,
      name: normalizedName,
      type: type,
      subtype: subtype,
      profileKey: normalizedProfileKey,
      balance: Money.zero(currency),
      iconKey: trimToNull(iconKey),
      note: trimToNull(note),
      isHidden: isHidden,
    );
  }
}
