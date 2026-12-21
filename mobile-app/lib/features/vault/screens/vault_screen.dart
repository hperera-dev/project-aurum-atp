import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../data/mock_vault_data.dart';
import '../models/jewellery_item.dart';
import '../widgets/jewellery_item_card.dart';
import '../widgets/vault_summary_card.dart';

class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key});

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  // Preview data only. No account or network access.
  final _vault = MockVaultData.vault;
  String? _shop;
  bool _grid = true;

  void _details(JewelleryItem item) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.ivory,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.category, style: _heading),
              Text('${item.issuerOrgName} • ${item.issuerBranchName}'),
              const Divider(height: 28),
              Text('Asset ID   ${item.assetUuid}'),
              Text('Fineness   ${item.fineness}‰'),
              Text('Gross weight   ${item.grossWeightG} g'),
              Text('Net gold   ${item.netGoldWeightG} g'),
              Text(item.isRetailerVerified ? 'Retailer verified' : item.provenanceType),
              const SizedBox(height: 14),
              const Text('Private note', style: TextStyle(fontWeight: FontWeight.bold)),
              Text(item.privateNote ?? 'No note yet'),
            ],
          ),
        ),
      ),
    );
  }

  static const _heading = TextStyle(
    fontSize: 23, color: AppColors.burgundy, fontWeight: FontWeight.w600,
  );

  Widget _filter(String? shop) {
    final selected = _shop == shop;
    return ChoiceChip(
      selected: selected, showCheckmark: false,
      label: Text(shop == null ? 'All' : retailerLabel(shop)),
      labelStyle: TextStyle(fontWeight: FontWeight.w600,
          color: selected ? Colors.white : AppColors.burgundy),
      selectedColor: AppColors.burgundy,
      backgroundColor: const Color(0xFFFFF0E9),
      side: BorderSide(color: selected ? AppColors.burgundy : AppColors.softBlush),
      shape: const StadiumBorder(),
      onSelected: (_) => setState(() => _shop = shop),
    );
  }

  Widget _viewButton(bool grid) {
    final active = grid == _grid;
    return IconButton(
      tooltip: grid ? 'Grid view' : 'List view',
      isSelected: active,
      style: IconButton.styleFrom(
        backgroundColor: active ? AppColors.burgundy : Colors.transparent,
        foregroundColor: active ? Colors.white : AppColors.burgundy,
      ),
      icon: Icon(grid ? Icons.grid_view_rounded : Icons.format_list_bulleted, size: 21),
      onPressed: () => setState(() => _grid = grid),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shops = _vault.items.map((item) => item.issuerOrgName).toSet();
    final items = _vault.items.where((item) =>
        _shop == null || item.issuerOrgName == _shop).toList();
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'morning' : (hour < 17 ? 'afternoon' : 'evening');
    final width = MediaQuery.sizeOf(context).width;
    final useGrid = _grid && width >= 320 &&
        MediaQuery.textScalerOf(context).scale(16) <= 22;

    Widget card(BuildContext context, int index) {
      final item = items[index];
      return JewelleryItemCard(
        key: ValueKey(item.assetUuid), item: item, isDemo: true,
        listMode: !useGrid, onTap: () => _details(item),
      );
    }

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        key: const PageStorageKey('vault-scroll'),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            sliver: SliverToBoxAdapter(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const CircleAvatar(radius: 19, backgroundImage:
                      AssetImage('assets/images/vault_avatar.webp')),
                  const Expanded(child: Center(child: Text('AURUM',
                    style: TextStyle(fontSize: 23, letterSpacing: 6,
                      fontFamily: 'serif', color: AppColors.burgundy)))),
                  IconButton(
                    tooltip: 'Notifications',
                    icon: const Icon(Icons.notifications_none, color: AppColors.burgundy),
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('No notifications in this demo.'))),
                  ),
                ]),
                const SizedBox(height: 8),
                Text('Good $greeting, Kavindi', style: _heading),
                const SizedBox(height: 12),
                VaultSummaryCard(vault: _vault, isDemo: true),
                const SizedBox(height: 14),
                Row(children: [
                  const Expanded(child: Text('My collection', style: _heading)),
                  if (width >= 320 && MediaQuery.textScalerOf(context).scale(16) <= 22)
                    DecoratedBox(
                      decoration: const ShapeDecoration(
                          color: Color(0xFFFBE9E4), shape: StadiumBorder()),
                      child: Row(children: [_viewButton(true), _viewButton(false)]),
                    ),
                ]),
                Wrap(spacing: 8, children: [_filter(null), ...shops.map(_filter)]),
              ],
            )),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            sliver: items.isEmpty
                ? const SliverToBoxAdapter(child: Center(child: Text('No jewellery yet')))
                : useGrid
                    ? SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: width >= 700 ? 3 : 2,
                          mainAxisSpacing: 11, crossAxisSpacing: 11,
                          childAspectRatio: width < 360 ? 0.88 : 1.02,
                        ),
                        delegate: SliverChildBuilderDelegate(card, childCount: items.length),
                      )
                    : SliverList.separated(itemBuilder: card, itemCount: items.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 12)),
          ),
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.all(18),
            child: Text(_vault.valuationDisclaimer,
              style: const TextStyle(fontSize: 12, color: Color(0xFF604D52))),
          )),
        ],
      ),
    );
  }
}
