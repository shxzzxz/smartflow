import '../../../../../domain/investment/valobj/investment_enum.dart';
import '../investment_form_data.dart';

abstract interface class InvestmentFormSource {
  Future<InvestmentFormData> formData({
    String? activityId,
    String? platformId,
    String? productId,
    HoldingVenue? venue,
  });
}
