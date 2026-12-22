import 'package:local_auth/local_auth.dart';

class BiometricService {
  final LocalAuthentication _auth = LocalAuthentication();

  // Check whether the device supports biometrics
  Future<bool> isBiometricAvailable() async {
    final bool supported = await _auth.isDeviceSupported();

    final bool canCheck = await _auth.canCheckBiometrics;

    return supported && canCheck;
  }

  // Check whether biometrics are registered
  Future<bool> hasEnrolledBiometrics() async {
    final availableBiometrics =
        await _auth.getAvailableBiometrics();

    return availableBiometrics.isNotEmpty;
  }

  // Request biometric authentication
  Future<bool> authenticate() async {
    final bool authenticated = await _auth.authenticate(
      localizedReason: 'Verify your identity to unlock AURUM',
      biometricOnly: true,
      persistAcrossBackgrounding: true,
    );

    return authenticated;
  }
}