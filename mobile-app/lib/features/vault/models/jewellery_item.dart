class JewelleryItem {
  final String assetUuid;
  final String issuerOrgName;
  final String issuerBranchName;
  final String stockSku;
  final String provenanceType;
  final String category;
  final int fineness;
  final String grossWeightG;
  final String netGoldWeightG;
  final String status;
  final String? privateNote;
  final String? studioPhotoUrl;

  const JewelleryItem({
    required this.assetUuid,
    required this.issuerOrgName,
    required this.issuerBranchName,
    required this.stockSku,
    required this.provenanceType,
    required this.category,
    required this.fineness,
    required this.grossWeightG,
    required this.netGoldWeightG,
    required this.status,
    this.privateNote,
    this.studioPhotoUrl,
  });

  // Convert API JSON into a JewelleryItem object.
  factory JewelleryItem.fromJson(Map<String, dynamic> json) {
    return JewelleryItem(
      assetUuid: json['asset_uuid'] as String,
      issuerOrgName: json['issuer_org_name'] as String,
      issuerBranchName: json['issuer_branch_name'] as String,
      stockSku: json['stock_sku'] as String,
      provenanceType: json['provenance_type'] as String,
      category: json['category'] as String,
      fineness: json['fineness'] as int,
      grossWeightG: json['gross_weight_g'] as String,
      netGoldWeightG: json['net_gold_weight_g'] as String,
      status: json['status'] as String,
      privateNote: json['private_note'] as String?,
      studioPhotoUrl: json['studio_photo_url'] as String?,
    );
  }

  // Check whether the jewellery is retailer verified.
  bool get isRetailerVerified =>
      provenanceType == 'RETAILER_VERIFIED';

  // Check whether the item has active ownership.
  bool get isActiveOwned => status == 'ACTIVE_OWNED';
}