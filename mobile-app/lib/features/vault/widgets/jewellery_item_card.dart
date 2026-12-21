import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../models/jewellery_item.dart';

class JewelleryItemCard extends StatelessWidget {
  final JewelleryItem item;
  final VoidCallback? onTap;

  const JewelleryItemCard({
    super.key,
    required this.item,
    this.onTap,
  });

  // Convert gold fineness into karat display.
  String get _goldPurity {
    switch (item.fineness) {
      case 999:
        return '24K';
      case 916:
        return '22K';
      case 875:
        return '21K';
      case 750:
        return '18K';
      case 585:
        return '14K';
      default:
        return '${item.fineness}‰';
    }
  }

  // Temporary icons until jewellery photos are available.
  IconData get _categoryIcon {
    switch (item.category.toLowerCase()) {
      case 'bangle':
        return Icons.radio_button_unchecked;
      case 'necklace':
        return Icons.diamond_outlined;
      case 'ring':
        return Icons.circle_outlined;
      case 'earrings':
        return Icons.auto_awesome_outlined;
      default:
        return Icons.diamond_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.softBlush.withValues(alpha: 0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.midnightBlack.withValues(
              alpha: 0.05,
            ),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Jewellery image
                _buildJewelleryImage(),

                const SizedBox(width: 14),

                // Jewellery information
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.category,
                        style: GoogleFonts.cormorantGaramond(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: AppColors.burgundy,
                        ),
                      ),

                      const SizedBox(height: 3),

                      Text(
                        item.issuerOrgName,
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),

                      const SizedBox(height: 2),

                      Text(
                        item.issuerBranchName,
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),

                      const SizedBox(height: 10),

                      // Gold purity and weight
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _buildDetailChip(_goldPurity),
                          _buildDetailChip(
                            '${item.netGoldWeightG} g',
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      // Verification badge
                      _buildVerificationBadge(),
                    ],
                  ),
                ),

                if (onTap != null) ...[
                  const SizedBox(width: 6),

                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.burgundy,
                    size: 24,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildJewelleryImage() {
    final imageUrl = item.studioPhotoUrl;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 82,
        height: 100,
        child: imageUrl != null && imageUrl.isNotEmpty
            ? Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return _buildPlaceholder();
                },
              )
            : _buildPlaceholder(),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFF7EC),
            Color(0xFFF3E2CF),
          ],
        ),
      ),
      child: Center(
        child: Icon(
          _categoryIcon,
          size: 38,
          color: const Color(0xFFA77B36),
        ),
      ),
    );
  }

  Widget _buildDetailChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: AppColors.ivory,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.softBlush.withValues(alpha: 0.6),
        ),
      ),
      child: Text(
        text,
        style: GoogleFonts.dmSans(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.burgundy,
        ),
      ),
    );
  }

  Widget _buildVerificationBadge() {
    final isVerified = item.isRetailerVerified;

    final badgeColor = isVerified
        ? const Color(0xFF246344)
        : AppColors.textSecondary;

    return Row(
      children: [
        Icon(
          isVerified
              ? Icons.verified_outlined
              : Icons.person_outline,
          size: 16,
          color: badgeColor,
        ),

        const SizedBox(width: 5),

        Flexible(
          child: Text(
            isVerified
                ? 'Retailer verified'
                : item.provenanceType == 'OWNER_REPORTED'
                    ? 'Owner reported'
                    : 'Verification unavailable',
            style: GoogleFonts.dmSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: badgeColor,
            ),
          ),
        ),
      ],
    );
  }
}