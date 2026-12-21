import 'jewellery_item.dart';

class VaultResponse {
  final String rateDate;
  final String dailyCbsl24kGramLkr;
  final String dailyCbsl22kGramLkr;
  final String totalNetGoldG;
  final String liveMetalValueLkr;
  final String valuationDisclaimer;
  final List<JewelleryItem> items;

  const VaultResponse({
    required this.rateDate,
    required this.dailyCbsl24kGramLkr,
    required this.dailyCbsl22kGramLkr,
    required this.totalNetGoldG,
    required this.liveMetalValueLkr,
    required this.valuationDisclaimer,
    required this.items,
  });

  // Convert the API response into a VaultResponse object.
  factory VaultResponse.fromJson(Map<String, dynamic> json) {
    return VaultResponse(
      rateDate: json['rate_date'] as String,
      dailyCbsl24kGramLkr:
          json['daily_cbsl_24k_gram_lkr'] as String,
      dailyCbsl22kGramLkr:
          json['daily_cbsl_22k_gram_lkr'] as String,
      totalNetGoldG: json['total_net_gold_g'] as String,
      liveMetalValueLkr:
          json['live_metal_value_lkr'] as String,
      valuationDisclaimer:
          json['valuation_disclaimer'] as String,
      items: (json['items'] as List<dynamic>)
          .map(
            (item) => JewelleryItem.fromJson(
              item as Map<String, dynamic>,
            ),
          )
          .toList(),
    );
  }

  // Total number of jewellery items.
  int get totalItems => items.length;

  // Number of retailer-verified jewellery items.
  int get verifiedItems =>
      items.where((item) => item.isRetailerVerified).length;

  // Check whether the vault is empty.
  bool get isEmpty => items.isEmpty;
}