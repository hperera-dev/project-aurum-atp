import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../models/vault_response.dart';

class VaultSummaryCard extends StatefulWidget {
  final VaultResponse vault;
  final bool isDemo;

  const VaultSummaryCard({
    super.key,
    required this.vault,
    this.isDemo = false,
  });

  @override
  State<VaultSummaryCard> createState() =>
      _VaultSummaryCardState();
}

class _VaultSummaryCardState extends State<VaultSummaryCard> {
  bool _isValueVisible = true;

  static const Color _gold = Color(0xFFE8CA91);

  String _formatCurrency(String value) {
    final parts = value.split('.');

    final wholePart = parts.first.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]},',
    );

    final decimalPart = parts.length > 1
        ? parts[1].padRight(2, '0')
        : '00';

    return '$wholePart.$decimalPart';
  }

  @override
  Widget build(BuildContext context) {
    final vault = widget.vault;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: _gold.withValues(alpha: 0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.burgundy.withValues(alpha: 0.20),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card heading
          Row(
            children: [
              const Icon(
                Icons.diamond_outlined,
                color: _gold,
                size: 23,
              ),
              const SizedBox(width: 8),

              Expanded(
                child: Text(
                  'MY GOLD VAULT',
                  style: GoogleFonts.dmSans(
                    color: _gold,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 2,
                  ),
                ),
              ),

              IconButton(
                tooltip: _isValueVisible
                    ? 'Hide valuation'
                    : 'Show valuation',
                onPressed: () {
                  setState(() {
                    _isValueVisible = !_isValueVisible;
                  });
                },
                icon: Icon(
                  _isValueVisible
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.ivory,
                  size: 22,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Text(
            'Estimated metal value',
            style: GoogleFonts.dmSans(
              color: AppColors.softBlush,
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 6),

          // Gold valuation
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              _isValueVisible
                  ? 'LKR ${_formatCurrency(vault.liveMetalValueLkr)}'
                  : 'LKR ••••••••',
              style: GoogleFonts.cormorantGaramond(
                color: AppColors.ivory,
                fontSize: 38,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          const SizedBox(height: 20),

          Divider(
            color: _gold.withValues(alpha: 0.30),
            thickness: 1,
          ),

          const SizedBox(height: 16),

          // Vault statistics
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 4,
                child: _buildStatistic(
                  '${vault.totalNetGoldG} g',
                  'Net gold',
                ),
              ),

              Expanded(
                flex: 3,
                child: _buildStatistic(
                  '${vault.totalItems}',
                  'Items',
                ),
              ),

              Expanded(
                flex: 3,
                child: _buildStatistic(
                  '${vault.verifiedItems}',
                  'Verified',
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          // Reference rate information
          Row(
            children: [
              const Icon(
                Icons.info_outline,
                size: 15,
                color: _gold,
              ),

              const SizedBox(width: 6),

              Expanded(
                child: Text(
                  widget.isDemo
                      ? 'Demo data • Sample rate ${vault.rateDate}'
                      : 'CBSL reference rate • ${vault.rateDate}',
                  style: GoogleFonts.dmSans(
                    color: AppColors.softBlush,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatistic(String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: GoogleFonts.dmSans(
            color: AppColors.ivory,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: 4),

        Text(
          label,
          style: GoogleFonts.dmSans(
            color: AppColors.softBlush,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}