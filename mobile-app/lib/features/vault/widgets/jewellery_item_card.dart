import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../models/jewellery_item.dart';

String retailerLabel(String name) => switch (name) {
  'Vogue Jewellers Pvt Ltd' => 'Vogue',
  'Raja Jewellers' => 'Raja',
  _ => name,
};

class JewelleryItemCard extends StatelessWidget {
  const JewelleryItemCard({
    super.key, required this.item, this.onTap, this.listMode = false,
    this.isDemo = false,
  });

  final JewelleryItem item;
  final VoidCallback? onTap;
  final bool listMode;
  final bool isDemo;

  @override
  Widget build(BuildContext context) {
    final purity = goldPurity(item);
    final shop = retailerLabel(item.issuerOrgName);
    final name = Text(item.category, maxLines: 1, overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600,
        color: listMode ? AppColors.burgundy : Colors.white));
    final detail = Text('$shop • $purity', maxLines: 1, overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: 13, color: listMode ? AppColors.textPrimary : AppColors.ivory));
    return Material(
      borderRadius: BorderRadius.circular(18),
      color: listMode ? Colors.white : AppColors.deepBurgundy,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: listMode
            ? Row(children: [
                SizedBox.square(dimension: 98, child: jewelleryPhoto(item, isDemo: isDemo)),
                const SizedBox(width: 14),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    name, detail, const SizedBox(height: 4),
                    Text('${item.netGoldWeightG} g net'),
                  ],
                )),
                const Icon(Icons.chevron_right, color: AppColors.burgundy),
                const SizedBox(width: 8),
              ])
            : Stack(fit: StackFit.expand, children: [
                jewelleryPhoto(item, isDemo: isDemo),
                const DecoratedBox(decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter,
                    end: Alignment.bottomCenter, stops: [0.42, 0.78, 1],
                    colors: [Colors.transparent, Color(0xAA230811), Color(0xF51D040A)]),
                )),
                if (onTap != null)
                  const Positioned(top: 8, right: 8, child: CircleAvatar(
                    radius: 15, backgroundColor: Color(0x99350B11),
                    child: Icon(Icons.north_east, color: Color(0xFFFFDF9A), size: 18),
                  )),
                Positioned(left: 12, right: 8, bottom: 12,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                    children: [name, detail])),
              ]),
      ),
    );
  }
}

Widget jewelleryPhoto(JewelleryItem item, {required bool isDemo, int cacheWidth = 540}) {
  const fallback = ColoredBox(
    color: AppColors.burgundy,
    child: Center(child: Icon(Icons.diamond_outlined, color: AppColors.ivory)),
  );
  final url = item.studioPhotoUrl;
  if (url != null && url.isNotEmpty) {
    return Image.network(url, fit: BoxFit.cover, cacheWidth: cacheWidth,
        errorBuilder: (context, error, stack) => fallback);
  }
  final key = item.category.toLowerCase();
  if (isDemo && const {'ring', 'earrings', 'necklace', 'bangle'}.contains(key)) {
    return Image.asset('assets/images/vault_$key.webp', fit: BoxFit.cover);
  }
  return fallback;
}

String goldPurity(JewelleryItem item) => switch (item.fineness) {
    916 => '22K', 999 => '24K', 750 => '18K', 585 => '14K',
    _ => '${item.fineness}‰',
  };
