import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../data/mock_vault_data.dart';
import '../models/jewellery_item.dart';
import '../models/vault_response.dart';
import '../widgets/jewellery_item_card.dart';
import '../widgets/vault_summary_card.dart';

class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key});

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  final VaultResponse _vault = MockVaultData.vault;

  String? _selectedRetailer;

  // Get unique retailer names.
  List<String> get _retailers {
    return _vault.items
        .map((item) => item.issuerOrgName)
        .toSet()
        .toList();
  }

  // Filter jewellery by retailer.
  List<JewelleryItem> get _filteredItems {
    if (_selectedRetailer == null) {
      return _vault.items;
    }

    return _vault.items
        .where(
          (item) => item.issuerOrgName == _selectedRetailer,
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final filteredItems = _filteredItems;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          // AURUM branding
          Center(
            child: Text(
              'AURUM',
              style: GoogleFonts.cormorantGaramond(
                fontSize: 30,
                fontWeight: FontWeight.w600,
                letterSpacing: 7,
                color: AppColors.burgundy,
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Dashboard heading
          Text(
            'My Gold Vault',
            style: GoogleFonts.cormorantGaramond(
              fontSize: 36,
              fontWeight: FontWeight.w700,
              color: AppColors.burgundy,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            'Your jewellery collection in one place.',
            style: GoogleFonts.dmSans(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),

          const SizedBox(height: 22),

          // Gold valuation summary
          VaultSummaryCard(
            vault: _vault,
            isDemo: true,
          ),

          const SizedBox(height: 14),

          // Valuation disclaimer
          _buildValuationDisclaimer(),

          const SizedBox(height: 28),

          // Collection heading
          Row(
            children: [
              Expanded(
                child: Text(
                  'My Collection',
                  style: GoogleFonts.cormorantGaramond(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: AppColors.burgundy,
                  ),
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.softBlush.withValues(
                    alpha: 0.35,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${filteredItems.length} '
                  '${filteredItems.length == 1 ? 'item' : 'items'}',
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.burgundy,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Retailer filters
          if (!_vault.isEmpty) _buildRetailerFilters(),

          const SizedBox(height: 18),

          // Jewellery collection
          if (filteredItems.isEmpty)
            _buildEmptyState()
          else
            ...filteredItems.map(
              (item) => JewelleryItemCard(
                key: ValueKey(item.assetUuid),
                item: item,
              ),
            ),

          const SizedBox(height: 12),

          // Privacy notice
          _buildPrivacyNotice(),
        ],
      ),
    );
  }

  Widget _buildRetailerFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterChip(
            label: 'All retailers',
            retailer: null,
          ),

          ..._retailers.map(
            (retailer) => _buildFilterChip(
              label: retailer,
              retailer: retailer,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required String? retailer,
  }) {
    final isSelected = _selectedRetailer == retailer;

    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        showCheckmark: false,
        selectedColor: AppColors.burgundy,
        backgroundColor: AppColors.white,
        side: BorderSide(
          color: isSelected
              ? AppColors.burgundy
              : AppColors.softBlush,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        labelStyle: GoogleFonts.dmSans(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: isSelected
              ? AppColors.white
              : AppColors.burgundy,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 8,
        ),
        onSelected: (selected) {
          setState(() {
            _selectedRetailer = retailer;
          });
        },
      ),
    );
  }

  Widget _buildValuationDisclaimer() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.info_outline_rounded,
          size: 16,
          color: AppColors.textSecondary,
        ),

        const SizedBox(width: 7),

        Expanded(
          child: Text(
            _vault.valuationDisclaimer,
            style: GoogleFonts.dmSans(
              fontSize: 11,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 24,
        vertical: 40,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.softBlush,
        ),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.diamond_outlined,
            size: 58,
            color: AppColors.burgundy,
          ),

          const SizedBox(height: 18),

          Text(
            'Your vault is empty',
            textAlign: TextAlign.center,
            style: GoogleFonts.cormorantGaramond(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppColors.burgundy,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            'Your jewellery will appear here once '
            'it is added to your vault.',
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSans(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacyNotice() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.softBlush.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.shield_outlined,
            color: AppColors.burgundy,
            size: 22,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your privacy matters',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.burgundy,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  'AURUM never asks for or stores '
                  'your home address.',
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
