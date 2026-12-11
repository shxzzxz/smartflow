class InvestmentProjection {
  const InvestmentProjection(
    this.activityId,
    this.role,
    this.transactionId,
    this.signature,
  );
  final String activityId;
  final String role;
  final String transactionId;
  final String signature;
}

/// Bookkeeping for transaction identities and persisted reconciliation tokens.
abstract interface class InvestmentProjectionStore {
  Future<List<InvestmentProjection>> projections(String activityId);
  Future<void> saveProjection(InvestmentProjection projection);
  Future<void> deleteProjection(String activityId, String role);
}
