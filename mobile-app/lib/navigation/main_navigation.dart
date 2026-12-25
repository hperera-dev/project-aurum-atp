import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../features/vault/screens/vault_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: IndexedStack(
        index: _index,
        children: const [
          VaultScreen(),
          Center(child: Text('Gold Rates & News')),
          Center(child: Text('My Activity')),
          Center(child: Text('My Profile')),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(12, 6, 12, 10),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.wineRed, AppColors.deepBurgundy, AppColors.midnightBlack],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(36),
          ),
          child: NavigationBarTheme(
            data: NavigationBarThemeData(
              labelTextStyle: WidgetStateProperty.resolveWith((states) {
                final active = states.contains(WidgetState.selected);
                return TextStyle(
                  fontSize: 12,
                  fontWeight: active ? FontWeight.bold : FontWeight.w500,
                  color: active ? const Color(0xFFFFDB91) : AppColors.ivory,
                );
              }),
            ),
            child: NavigationBar(
              height: 66,
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              indicatorColor: const Color(0x20FFDC96),
              elevation: 0,
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: [
                for (final entry in const [
                  ('Vault', Icons.diamond_outlined),
                  ('News', Icons.newspaper_outlined),
                  ('Activity', Icons.monitor_heart_outlined),
                  ('Profile', Icons.person_outline),
                ])
                  NavigationDestination(
                    label: entry.$1,
                    icon: Icon(entry.$2, color: AppColors.ivory),
                    selectedIcon: Icon(entry.$2, color: const Color(0xFFFFDB91)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
