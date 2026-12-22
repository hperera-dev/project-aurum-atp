import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../data/private_note_repository.dart';
import '../models/jewellery_item.dart';
import '../widgets/jewellery_item_card.dart';
import '../widgets/private_note_card.dart';

class JewelleryPassportScreen extends StatelessWidget {
  const JewelleryPassportScreen({
    super.key,
    required this.item,
    required this.notes,
    this.isDemo = false,
  });
  final JewelleryItem item;
  final PrivateNoteRepository notes;
  final bool isDemo;

  static const _gold = Color(0xFFFFDA8F);

  Widget _identity() => ClipRRect(
    borderRadius: BorderRadius.circular(22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 1.25,
          child: jewelleryPhoto(item, isDemo: isDemo, cacheWidth: 1200),
        ),
        Container(
          decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 14,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    item.category,
                    style: const TextStyle(
                      color: AppColors.ivory,
                      fontSize: 26,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0x21FFDA8F),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            item.isRetailerVerified
                                ? Icons.verified
                                : Icons.person_outline,
                            color: _gold,
                            size: 17,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              item.isRetailerVerified
                                  ? 'Retailer verified'
                                  : 'Owner reported',
                              style: const TextStyle(
                                color: _gold,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Asset ID  \u00b7  ${item.assetUuid}',
                style: const TextStyle(color: _gold, letterSpacing: 1.2),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(
            label,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 6,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final purity = goldPurity(item);
    final status = item.isActiveOwned
        ? 'Active ownership'
        : item.status.replaceAll('_', ' ').toLowerCase();
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        leading: const BackButton(),
        foregroundColor: AppColors.burgundy,
        backgroundColor: AppColors.ivory,
        title: const FittedBox(
          child: Text(
            'Jewellery Passport',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _identity(),
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Jewellery details',
                          style: TextStyle(
                            color: AppColors.burgundy,
                            fontSize: 19,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _row('Retailer', item.issuerOrgName),
                        _row('Issuing branch', item.issuerBranchName),
                        _row('Stock SKU', item.stockSku),
                        const Divider(color: AppColors.softBlush),
                        _row(
                          'Gold purity',
                          purity.endsWith('K')
                              ? '$purity  \u00b7  ${item.fineness}\u2030'
                              : purity,
                        ),
                        _row('Gross weight', '${item.grossWeightG} g'),
                        _row('Net gold weight', '${item.netGoldWeightG} g'),
                        _row('Ownership', status),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  PrivateNoteCard(item: item, notes: notes),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
