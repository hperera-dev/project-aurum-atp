import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'navigation/main_navigation.dart';

// Development preview using mock data only.
// Keep the normal application entry point in main.dart.

void main() {
  runApp(const AurumPreviewApp());
}

class AurumPreviewApp extends StatelessWidget {
  const AurumPreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AURUM Preview',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const MainNavigation(),
    );
  }
}