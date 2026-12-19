import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_colors.dart';
import '../welcome/welcome_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {

  late AnimationController _controller;
  late Animation<double> _logoFade;
  late Animation<double> _logoScale;
  late Animation<double> _textFade;

  @override
  void initState() {
    super.initState();

    // Controls the animation duration
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5000),
    );

    // Logo gradually appears
    _logoFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        0.0,
        0.5,
        curve: Curves.easeIn,
      ),
    );

    // Logo smoothly zooms in
    _logoScale = Tween<double>(
      begin: 0.75,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(
          0.0,
          0.7,
          curve: Curves.easeOutCubic,
        ),
      ),
    );

    // Text appears after the logo
    _textFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        0.4,
        0.8,
        curve: Curves.easeIn,
      ),
    );

    _controller.forward().then((_) {
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        PageRouteBuilder<void>(
          pageBuilder: (context, animation, secondaryAnimation) {
            return const WelcomeScreen();
          },
          transitionDuration: const Duration(milliseconds: 700),
          transitionsBuilder: (
            context,
            animation,
            secondaryAnimation,
            child,
          ) {
            return FadeTransition(
              opacity: animation,
              child: child,
            );
          },
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.midnightBlack,
        body: Container(
          width: double.infinity,
          height: double.infinity,

          // Cinematic burgundy background
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0.3, -0.2),
              radius: 1.2,
              colors: [
                AppColors.wineRed,
                AppColors.burgundy,
                AppColors.deepBurgundy,
                AppColors.midnightBlack,
              ],
              stops: [0.0, 0.35, 0.65, 1.0],
            ),
          ),

          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [

                // Animated AURUM logo
                FadeTransition(
                  opacity: _logoFade,
                  child: ScaleTransition(
                    scale: _logoScale,
                    child: Image.asset(
                      'assets/images/aurum_logo.png',
                      width: 170,
                      height: 170,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Animated brand name and tagline
                FadeTransition(
                  opacity: _textFade,
                  child: const Column(
                    children: [
                      Text(
                        'AURUM',
                        style: TextStyle(
                          color: AppColors.ivory,
                          fontSize: 38,
                          fontWeight: FontWeight.w300,
                          letterSpacing: 10,
                          fontFamily: 'serif',
                        ),
                      ),

                      SizedBox(height: 18),

                      Text(
                        'Your jewellery, your story.',
                        style: TextStyle(
                          color: AppColors.softBlush,
                          fontSize: 14,
                          letterSpacing: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}