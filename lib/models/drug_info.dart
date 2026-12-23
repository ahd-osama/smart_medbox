class DrugInfo {
  final String brandName;
  final String genericName;
  final String purpose;
  final String warnings;
  final String dosageInfo;

  const DrugInfo({
    required this.brandName,
    required this.genericName,
    required this.purpose,
    required this.warnings,
    required this.dosageInfo,
  });

  String get displayName =>
      brandName.isNotEmpty ? brandName : (genericName.isNotEmpty ? genericName : 'Unknown');

  factory DrugInfo.fromJson(Map<String, dynamic> json) {
    final openfda = (json['openfda'] as Map<String, dynamic>?) ?? {};

    String firstFrom(dynamic field) {
      if (field is List && field.isNotEmpty) {
        return field.first.toString().trim();
      }
      return '';
    }

    String cleanText(dynamic field, {int maxChars = 220}) {
      final raw = firstFrom(field);
      if (raw.isEmpty) return '';
      if (raw.length <= maxChars) return raw;
      return '${raw.substring(0, maxChars)}...';
    }

    return DrugInfo(
      brandName: firstFrom(openfda['brand_name']),
      genericName: firstFrom(openfda['generic_name']),
      purpose: cleanText(json['purpose'] ?? json['indications_and_usage']),
      warnings: cleanText(json['warnings'] ?? json['boxed_warning']),
      dosageInfo: cleanText(json['dosage_and_administration'], maxChars: 140),
    );
  }
}