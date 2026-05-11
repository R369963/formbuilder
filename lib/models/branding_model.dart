class CompanyBranding {
  final String companyId;
  final String? companyName;
  final String? logoUrl;
  final String? themeColorHex;

  const CompanyBranding({
    required this.companyId,
    this.companyName,
    this.logoUrl,
    this.themeColorHex,
  });

  factory CompanyBranding.fromJson(Map<String, dynamic> json, String id) {
    return CompanyBranding(
      companyId: id,
      companyName: json['companyName'],
      logoUrl: json['logoUrl'],
      themeColorHex: json['themeColorHex'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'companyName': companyName,
      'logoUrl': logoUrl,
      'themeColorHex': themeColorHex,
    };
  }
}
