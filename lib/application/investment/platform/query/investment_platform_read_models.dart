class InvestmentPlatformSummary {
  const InvestmentPlatformSummary({
    required this.id,
    required this.name,
    this.archived = false,
  });
  final String id;
  final String name;
  final bool archived;
}
