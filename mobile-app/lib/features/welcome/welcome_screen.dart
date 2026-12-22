import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../auth/login_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {

  late AnimationController _controller;

  late Animation<double> _backgroundZoom;
  late Animation<double> _titleFade;
  late Animation<double> _taglineFade;
  late Animation<double> _buttonFade;
  late Animation<Offset> _buttonSlide;

  @override
  void initState() {
    super.initState();

    // Main animation controller
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );

    // Slow cinematic background zoom
    _backgroundZoom = Tween<double>(
      begin: 1.0,
      end: 1.04,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );

    // AURUM title animation
    _titleFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        0.0,
        0.20,
        curve: Curves.easeIn,
      ),
    );

    // Tagline animation
    _taglineFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        0.08,
        0.28,
        curve: Curves.easeIn,
      ),
    );

    // Button fade animation
    _buttonFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        0.14,
        0.34,
        curve: Curves.easeIn,
      ),
    );

    // Button upward movement
    _buttonSlide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(
          0.14,
          0.36,
          curve: Curves.easeOutCubic,
        ),
      ),
    );

    _controller.forward();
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

        body: Stack(
          fit: StackFit.expand,
          children: [

            // Background photograph
            ScaleTransition(
              scale: _backgroundZoom,
              child: Image.asset(
                'assets/images/welcome_background.png',
                fit: BoxFit.cover,
                alignment: Alignment.center,
                filterQuality: FilterQuality.high,
                excludeFromSemantics: true,
              ),
            ),

            // Soft cinematic gradient overlay
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x18000000),
                    Color(0x00000000),
                    Color(0x08000000),
                    Color(0x30150008),
                    Color(0xB0250610),
                    Color(0xED20040C),
                    Color(0xFF100307),
                  ],
                  stops: [
                    0.0,
                    0.20,
                    0.45,
                    0.61,
                    0.73,
                    0.88,
                    1.0,
                  ],
                ),
              ),
            ),

            // Main welcome screen content
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 30,
                          vertical: 32,
                        ),

                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [

                            // Brand name
                            FadeTransition(
                              opacity: _titleFade,
                              child: Text(
                                'AURUM',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.cormorantGaramond(
                                  fontSize: 50,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 9,
                                  height: 1.1,
                                  color: AppColors.ivory,
                                ),
                              ),
                            ),

                            const SizedBox(height: 14),

                            // Brand tagline
                            FadeTransition(
                              opacity: _taglineFade,
                              child: Text(
                                'Your jewellery, your story.',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.dmSans(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: 0.5,
                                  color: AppColors.ivory,
                                ),
                              ),
                            ),

                            const SizedBox(height: 42),

                            // Animated buttons
                            FadeTransition(
                              opacity: _buttonFade,
                              child: SlideTransition(
                                position: _buttonSlide,

                                child: Column(
                                  children: [

                                    // Sign In button
                                    SizedBox(
                                      width: double.infinity,
                                      height: 56,
                                      child: ElevatedButton(
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute<void>(
                                              builder: (_) => const LoginScreen(),
                                            ),
                                          );
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.ivory,
                                          foregroundColor:
                                              AppColors.burgundy,
                                          elevation: 0,
                                          shadowColor: Colors.transparent,
                                          shape: const StadiumBorder(),
                                        ),
                                        child: Text(
                                          'Sign In',
                                          style: GoogleFonts.dmSans(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: 0.3,
                                          ),
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: 16),

                                    // Create Account button
                                    SizedBox(
                                      width: double.infinity,
                                      height: 56,
                                      child: OutlinedButton(
                                        onPressed: () {
                                          // Connect registration later
                                        },
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor:
                                              AppColors.ivory,
                                          side: const BorderSide(
                                            color: AppColors.ivory,
                                            width: 1.2,
                                          ),
                                          shape: const StadiumBorder(),
                                        ),
                                        child: Text(
                                          'Create Account',
                                          style: GoogleFonts.dmSans(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w500,
                                            letterSpacing: 0.3,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 6),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}