/// Partner Fund Model
/// Represents a fund from a partner institution (Cordros, Alpha Morgan, ARM, etc.)
class PartnerFund {
  final String id;
  final String partnerName;
  final String fundName;
  final String fundType; // Equity, Bond, Money Market, etc.
  final double threeYearAverageReturn; // Percentage
  final double fees; // Management fee percentage
  final double minimumInvestment; // Minimum amount in NGN
  final String? description;
  final bool isShariahCompliant;
  final String? fundManager;
  final DateTime? launchDate;

  const PartnerFund({
    required this.id,
    required this.partnerName,
    required this.fundName,
    required this.fundType,
    required this.threeYearAverageReturn,
    required this.fees,
    required this.minimumInvestment,
    this.description,
    this.isShariahCompliant = false,
    this.fundManager,
    this.launchDate,
  });

  /// Create from JSON
  factory PartnerFund.fromJson(Map<String, dynamic> json) {
    return PartnerFund(
      id: json['id'] as String,
      partnerName: json['partner_name'] as String,
      fundName: json['fund_name'] as String,
      fundType: json['fund_type'] as String,
      threeYearAverageReturn: (json['three_year_average_return'] as num).toDouble(),
      fees: (json['fees'] as num).toDouble(),
      minimumInvestment: (json['minimum_investment'] as num).toDouble(),
      description: json['description'] as String?,
      isShariahCompliant: json['is_shariah_compliant'] as bool? ?? false,
      fundManager: json['fund_manager'] as String?,
      launchDate: json['launch_date'] != null
          ? DateTime.parse(json['launch_date'] as String)
          : null,
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'partner_name': partnerName,
      'fund_name': fundName,
      'fund_type': fundType,
      'three_year_average_return': threeYearAverageReturn,
      'fees': fees,
      'minimum_investment': minimumInvestment,
      'description': description,
      'is_shariah_compliant': isShariahCompliant,
      'fund_manager': fundManager,
      'launch_date': launchDate?.toIso8601String(),
    };
  }
}

