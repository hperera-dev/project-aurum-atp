import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../models/vault_response.dart';

class VaultSummaryCard extends StatefulWidget {
  const VaultSummaryCard({super.key, required this.vault, this.isDemo = false});
  final VaultResponse vault;
  final bool isDemo;

  @override
  State<VaultSummaryCard> createState() => _VaultSummaryCardState();
}

class _VaultSummaryCardState extends State<VaultSummaryCard> {
  bool _visible = true;
  static const _gold = Color(0xFFFFDA8F);

  String _amount(String raw) {
    final parts = raw.split('.');
    final whole = parts.first.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},',
    );
    final fraction = parts.length == 1 ? '00' : parts.last.padRight(2, '0');
    return 'LKR $whole.$fraction';
  }

  Widget _stat(IconData icon, String number, String caption) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 19, color: _gold),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(number, style: const TextStyle(
                color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700,
              )),
            ),
            Text(caption, style: const TextStyle(color: AppColors.ivory, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vault = widget.vault;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(23),
            color: AppColors.deepBurgundy,
            image: const DecorationImage(
              image: AssetImage('assets/images/vault_velvet.webp'),
              fit: BoxFit.fill,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Flexible(child: Text('Estimated metal value',
                    style: TextStyle(color: AppColors.ivory, fontSize: 15))),
                IconButton(
                  tooltip: _visible ? 'Hide valuation' : 'Show valuation',
                  onPressed: () => setState(() => _visible = !_visible),
                  icon: Icon(_visible ? Icons.visibility_outlined :
                      Icons.visibility_off_outlined, size: 21, color: _gold),
                ),
              ]),
              FractionallySizedBox(
                widthFactor: 0.71,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(_visible ? _amount(vault.liveMetalValueLkr) : 'LKR ••••••',
                      style: const TextStyle(fontSize: 27, height: 1.05,
                          fontWeight: FontWeight.w700, color: AppColors.ivory)),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: const Color(0x55FFD7B0)),
                  gradient: const LinearGradient(colors: [
                    Color(0xC4402222), Color(0xB6320C16), Color(0xC3722434),
                  ]),
                ),
                child: Row(children: [
                  _stat(Icons.scale_outlined, '${vault.totalNetGoldG} g', 'Net gold'),
                  _stat(Icons.layers_outlined, '${vault.totalItems}', 'Items'),
                  _stat(Icons.verified_user_outlined, '${vault.verifiedItems}', 'Verified'),
                ]),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(5, 7, 0, 0),
          child: Text(
            '${widget.isDemo ? "Demo • " : ""}${vault.rateDate} • Indicative metal value only',
            style: const TextStyle(fontSize: 12, color: Color(0xFF604D52)),
          ),
        ),
      ],
    );
  }
}
