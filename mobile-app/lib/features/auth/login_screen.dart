import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:local_auth/local_auth.dart';

import '../../core/theme/app_colors.dart';
import '../../core/services/biometric_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  bool _hidePassword = true;

  // Biometric authentication service
  final BiometricService _biometricService = BiometricService();

  bool _isAuthenticating = false;

  // Display temporary messages
  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.burgundy),
      );
  }

  // Validate login form
  void _handleLogin() {
    FocusScope.of(context).unfocus();

    if (_formKey.currentState!.validate()) {
      _showMessage('Form checks passed. Authentication coming soon.');
    }
  }

  // Handle biometric authentication
  Future<void> _handleBiometricLogin() async {
    // Prevent multiple authentication requests
    if (_isAuthenticating) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _isAuthenticating = true;
    });

    try {
      // Check whether the device supports biometrics
      final bool isAvailable = await _biometricService.isBiometricAvailable();

      if (!mounted) return;

      if (!isAvailable) {
        _showMessage('Biometric authentication is unavailable on this device.');
        return;
      }

      // Check whether biometrics are registered
      final bool isEnrolled = await _biometricService.hasEnrolledBiometrics();

      if (!mounted) return;

      if (!isEnrolled) {
        _showMessage('Please register a fingerprint in your device settings.');
        return;
      }

      // Request biometric verification
      final bool authenticated = await _biometricService.authenticate();

      if (!mounted) return;

      if (authenticated) {
        _showMessage('Biometric verification successful!');

        // Connect to an authenticated vault session later
      } else {
        _showMessage('Biometric verification was unsuccessful.');
      }
    } on LocalAuthException catch (e) {
      if (!mounted) return;

      // Silently close when the user cancels
      if (e.code == LocalAuthExceptionCode.userCanceled) {
        return;
      }

      // Display friendly message for other biometric errors
      _showMessage('Unable to verify your fingerprint. Please try again.');
    } catch (e) {
      if (!mounted) return;

      _showMessage('Unable to verify your identity. Please try again.');
    } finally {
      // Restore the fingerprint button
      if (mounted) {
        setState(() {
          _isAuthenticating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,

      child: Scaffold(
        backgroundColor: AppColors.ivory,

        // Extend background behind the app bar
        extendBodyBehindAppBar: true,

        // Fixed back button
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,

          systemOverlayStyle: SystemUiOverlayStyle.light,

          leading: Padding(
            padding: const EdgeInsets.only(left: 8),

            child: IconButton(
              tooltip: 'Back',

              onPressed: () {
                Navigator.pop(context);
              },

              icon: const Icon(
                Icons.arrow_back_rounded,
                color: AppColors.ivory,
                size: 28,
              ),
            ),
          ),
        ),

        // Scrollable screen content
        body: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,

            children: [
              // Jewellery header
              SizedBox(
                height: (MediaQuery.sizeOf(context).width * 0.65)
                    .clamp(220.0, 340.0)
                    .toDouble(),

                child: Stack(
                  fit: StackFit.expand,

                  children: [
                    // Background photograph
                    Image.asset(
                      'assets/images/login_header.png',
                      fit: BoxFit.cover,
                      alignment: Alignment.bottomRight,
                      filterQuality: FilterQuality.high,
                    ),

                    // Dark gradient overlay
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,

                          colors: [
                            Color(0x30000000),
                            Color(0x05000000),
                            Color(0x15000000),
                          ],
                        ),
                      ),
                    ),

                    // AURUM brand name
                    Center(
                      child: Text(
                        'AURUM',

                        style: GoogleFonts.cormorantGaramond(
                          fontSize: 40,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 10,
                          color: AppColors.ivory,
                        ),
                      ),
                    ),

                    // Rounded top corners
                    const Align(
                      alignment: Alignment.bottomCenter,

                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.ivory,

                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(28),
                          ),
                        ),

                        child: SizedBox(height: 26, width: double.infinity),
                      ),
                    ),
                  ],
                ),
              ),

              // Login form
              SafeArea(
                top: false,

                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),

                  child: Form(
                    key: _formKey,

                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,

                      children: [
                        // Welcome heading
                        Text(
                          'Welcome back',

                          style: GoogleFonts.cormorantGaramond(
                            fontSize: 48,
                            fontWeight: FontWeight.w700,
                            color: AppColors.burgundy,
                            height: 1.1,
                          ),
                        ),

                        const SizedBox(height: 8),

                        // Subtitle
                        Text(
                          'Sign in to your jewellery vault.',

                          style: GoogleFonts.dmSans(
                            fontSize: 17,
                            fontWeight: FontWeight.w400,
                            color: AppColors.textPrimary,
                          ),
                        ),

                        const SizedBox(height: 32),

                        // Email label
                        Text(
                          'Email address',

                          style: GoogleFonts.dmSans(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),

                        const SizedBox(height: 10),

                        // Email input field
                        TextFormField(
                          keyboardType: TextInputType.emailAddress,

                          textInputAction: TextInputAction.next,
                          autocorrect: false,

                          style: GoogleFonts.dmSans(fontSize: 16),

                          decoration: InputDecoration(
                            hintText: 'Enter your email',

                            hintStyle: GoogleFonts.dmSans(
                              color: AppColors.textSecondary,
                            ),

                            prefixIcon: const Icon(
                              Icons.mail_outline_rounded,
                              color: AppColors.textSecondary,
                            ),

                            filled: true,
                            fillColor: AppColors.white,

                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 18,
                              horizontal: 16,
                            ),

                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),

                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),

                              borderSide: const BorderSide(
                                color: Color(0xFFB8ACAE),
                              ),
                            ),

                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),

                              borderSide: const BorderSide(
                                color: AppColors.burgundy,
                                width: 1.5,
                              ),
                            ),
                          ),

                          // Email validation
                          validator: (value) {
                            final email = value?.trim() ?? '';

                            if (email.isEmpty) {
                              return 'Please enter your email';
                            }

                            if (!RegExp(
                              r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                            ).hasMatch(email)) {
                              return 'Please enter a valid email';
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 24),

                        // Password label
                        Text(
                          'Password',

                          style: GoogleFonts.dmSans(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),

                        const SizedBox(height: 10),

                        // Password input field
                        TextFormField(
                          obscureText: _hidePassword,
                          enableSuggestions: false,
                          autocorrect: false,
                          textInputAction: TextInputAction.done,

                          onFieldSubmitted: (_) {
                            _handleLogin();
                          },

                          style: GoogleFonts.dmSans(fontSize: 16),

                          decoration: InputDecoration(
                            hintText: 'Enter your password',

                            hintStyle: GoogleFonts.dmSans(
                              color: AppColors.textSecondary,
                            ),

                            prefixIcon: const Icon(
                              Icons.lock_outline_rounded,
                              color: AppColors.textSecondary,
                            ),

                            // Password visibility toggle
                            suffixIcon: IconButton(
                              tooltip: _hidePassword
                                  ? 'Show password'
                                  : 'Hide password',

                              onPressed: () {
                                setState(() {
                                  _hidePassword = !_hidePassword;
                                });
                              },

                              icon: Icon(
                                _hidePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,

                                color: AppColors.textSecondary,
                              ),
                            ),

                            filled: true,
                            fillColor: AppColors.white,

                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 18,
                              horizontal: 16,
                            ),

                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),

                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),

                              borderSide: const BorderSide(
                                color: Color(0xFFB8ACAE),
                              ),
                            ),

                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),

                              borderSide: const BorderSide(
                                color: AppColors.burgundy,
                                width: 1.5,
                              ),
                            ),
                          ),

                          // Password validation
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter your password';
                            }

                            return null;
                          },
                        ),

                        // Forgot password
                        Align(
                          alignment: Alignment.centerRight,

                          child: TextButton(
                            onPressed: () {
                              _showMessage('Password reset coming soon.');
                            },

                            child: Text(
                              'Forgot password?',

                              style: GoogleFonts.dmSans(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.burgundy,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 14),

                        // Sign In button
                        SizedBox(
                          height: 56,

                          child: ElevatedButton(
                            onPressed: _handleLogin,

                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.burgundy,

                              foregroundColor: AppColors.ivory,
                              elevation: 0,
                              shadowColor: Colors.transparent,
                              shape: const StadiumBorder(),
                            ),

                            child: Text(
                              'Sign In',

                              style: GoogleFonts.dmSans(
                                fontSize: 19,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 30),

                        // Divider
                        Row(
                          children: [
                            const Expanded(
                              child: Divider(color: Color(0xFFB8ACAE)),
                            ),

                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                              ),

                              child: Text(
                                'or',

                                style: GoogleFonts.dmSans(
                                  fontSize: 16,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),

                            const Expanded(
                              child: Divider(color: Color(0xFFB8ACAE)),
                            ),
                          ],
                        ),

                        const SizedBox(height: 18),

                        // Biometric fingerprint authentication
                        TextButton.icon(
                          onPressed: _isAuthenticating
                              ? null
                              : _handleBiometricLogin,

                          icon: _isAuthenticating
                              ? const SizedBox(
                                  width: 28,
                                  height: 28,

                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: AppColors.burgundy,
                                  ),
                                )
                              : const Icon(
                                  Icons.fingerprint_rounded,
                                  size: 36,
                                  color: AppColors.burgundy,
                                ),

                          label: Text(
                            _isAuthenticating
                                ? 'Verifying identity...'
                                : 'Unlock with fingerprint',

                            style: GoogleFonts.dmSans(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: AppColors.burgundy,
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Create Account
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,

                          children: [
                            Text(
                              'New to AURUM?',

                              style: GoogleFonts.dmSans(
                                fontSize: 16,
                                color: AppColors.textPrimary,
                              ),
                            ),

                            TextButton(
                              onPressed: () {
                                _showMessage('Registration coming soon.');
                              },

                              child: Text(
                                'Create Account',

                                style: GoogleFonts.dmSans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.burgundy,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        // Zero-Home-Address Privacy Banner
                        Container(
                          padding: const EdgeInsets.all(14),

                          decoration: BoxDecoration(
                            color: const Color(0xFFF9EDED),

                            borderRadius: BorderRadius.circular(14),
                          ),

                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,

                            children: [
                              // Privacy shield
                              const Icon(
                                Icons.shield_outlined,
                                color: AppColors.burgundy,
                                size: 22,
                              ),

                              const SizedBox(width: 12),

                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,

                                  children: [
                                    Text(
                                      'Your privacy matters',

                                      style: GoogleFonts.dmSans(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.burgundy,
                                      ),
                                    ),

                                    const SizedBox(height: 4),

                                    Text(
                                      'AURUM never asks for or stores your home address.',

                                      style: GoogleFonts.dmSans(
                                        fontSize: 14,
                                        height: 1.4,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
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
            ],
          ),
        ),
      ),
    );
  }
}
