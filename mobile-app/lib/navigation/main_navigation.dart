import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../features/vault/screens/vault_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  final List<Widget> _screens = const [
    VaultScreen(),
    Center(child: Text('Gold Rates & News')),
    Center(child: Text('My Activity')),
    Center(child: Text('My Profile')),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,

      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),

      bottomNavigationBar: NavigationBar(
        backgroundColor: AppColors.ivory,
        indicatorColor: AppColors.softBlush,
        selectedIndex: _selectedIndex,
        elevation: 0,

        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },

        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.diamond_outlined),
            selectedIcon: Icon(
              Icons.diamond,
              color: AppColors.burgundy,
            ),
            label: 'Vault',
          ),

          NavigationDestination(
            icon: Icon(Icons.newspaper_outlined),
            selectedIcon: Icon(
              Icons.newspaper,
              color: AppColors.burgundy,
            ),
            label: 'News',
          ),

          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(
              Icons.history,
              color: AppColors.burgundy,
            ),
            label: 'Activity',
          ),

          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(
              Icons.person,
              color: AppColors.burgundy,
            ),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}