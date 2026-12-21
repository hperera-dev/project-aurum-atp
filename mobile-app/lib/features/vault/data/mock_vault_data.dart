import '../models/vault_response.dart';

class MockVaultData {
  MockVaultData._();

  // Temporary sample data for development and testing.
  // Replace with the live FastAPI response during integration.

  static final VaultResponse vault = VaultResponse.fromJson({
    'rate_date': '2026-12-21',
    'daily_cbsl_24k_gram_lkr': '34050.75',
    'daily_cbsl_22k_gram_lkr': '31213.25',
    'total_net_gold_g': '28.850',
    'live_metal_value_lkr': '900502.26',
    'valuation_disclaimer':
        'Indicative metal value based on daily CBSL reference rate '
        '(excludes making charges and gemstones).',
    'items': [
      {
        'asset_uuid': 'AU-000452',
        'issuer_org_name': 'Vogue Jewellers Pvt Ltd',
        'issuer_branch_name': 'Colombo 03',
        'stock_sku': '#BG-9981',
        'provenance_type': 'RETAILER_VERIFIED',
        'category': 'Bangle',
        'fineness': 916,
        'gross_weight_g': '15.000',
        'net_gold_weight_g': '12.450',
        'status': 'ACTIVE_OWNED',
        'private_note': 'Gift from Amma - Dec 2026',
        'studio_photo_url': null,
      },
      {
        'asset_uuid': 'AU-000453',
        'issuer_org_name': 'Raja Jewellers',
        'issuer_branch_name': 'Bambalapitiya',
        'stock_sku': '#NK-2045',
        'provenance_type': 'RETAILER_VERIFIED',
        'category': 'Necklace',
        'fineness': 916,
        'gross_weight_g': '12.500',
        'net_gold_weight_g': '10.200',
        'status': 'ACTIVE_OWNED',
        'private_note': 'Birthday gift',
        'studio_photo_url': null,
      },
      {
        'asset_uuid': 'AU-000454',
        'issuer_org_name': 'Vogue Jewellers Pvt Ltd',
        'issuer_branch_name': 'Nugegoda',
        'stock_sku': '#RG-3021',
        'provenance_type': 'RETAILER_VERIFIED',
        'category': 'Ring',
        'fineness': 916,
        'gross_weight_g': '4.200',
        'net_gold_weight_g': '3.500',
        'status': 'ACTIVE_OWNED',
        'private_note': null,
        'studio_photo_url': null,
      },
      {
        'asset_uuid': 'AU-000455',
        'issuer_org_name': 'Raja Jewellers',
        'issuer_branch_name': 'Colombo',
        'stock_sku': '#ER-1082',
        'provenance_type': 'RETAILER_VERIFIED',
        'category': 'Earrings',
        'fineness': 916,
        'gross_weight_g': '3.100',
        'net_gold_weight_g': '2.700',
        'status': 'ACTIVE_OWNED',
        'private_note': 'Special occasion jewellery',
        'studio_photo_url': null,
      },
    ],
  });
}