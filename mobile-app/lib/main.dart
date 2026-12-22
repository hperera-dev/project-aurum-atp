import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_colors.dart';
import 'features/splash/splash_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AURUM',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
    );
  }
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: AppColors.primaryGradient,
        ),
        child: const SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'AURUM',
                style: TextStyle(
                  fontSize: 42,
                  fontWeight: FontWeight.w300,
                  letterSpacing: 10,
                  color: AppColors.ivory,
                  fontFamily: 'serif',
                ),
              ),
              SizedBox(height: 16),
              Text(
                'Your jewellery, your story.',
                style: TextStyle(
                  fontSize: 16,
                  letterSpacing: 1.2,
                  color: AppColors.softBlush,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}