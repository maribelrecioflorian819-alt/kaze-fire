import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/game_models.dart';
import 'storage_service.dart';

class GoogleAuthResult {
  final UserAccount? account;
  final String? error;
  final bool needsOAuthSetup;

  const GoogleAuthResult({
    this.account,
    this.error,
    this.needsOAuthSetup = false,
  });
}

class AuthService {
  static bool _googleInitialized = false;

  /// Generates a deterministic 6-digit Player ID from a seed string (e.g. Google email).
  static String generateUid(String seed) {
    final bytes = utf8.encode('wandel_kazefire:$seed');
    final digest = sha256.convert(bytes).bytes;
    final num = ((digest[0] << 16) | (digest[1] << 8) | digest[2]) % 900000 + 100000;
    return 'KF-$num';
  }

  static Future<void> _ensureGoogleInit(String serverClientId) async {
    if (_googleInitialized) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: serverClientId.isEmpty ? null : serverClientId,
    );
    _googleInitialized = true;
  }

  /// Real Google OAuth flow using google_sign_in v7.
  /// If Google Cloud Console SHA-1 / OAuth Client ID is not yet linked to this APK signature,
  /// returns `needsOAuthSetup: true` with a clear explanation so the UI can offer a quick fallback.
  static Future<GoogleAuthResult> signInWithGoogle() async {
    try {
      final serverClientId = await StorageService.loadGoogleClientId();
      await _ensureGoogleInit(serverClientId);

      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        return const GoogleAuthResult(
          needsOAuthSetup: true,
          error:
              'Esta plataforma requiere configuración adicional de Google OAuth.',
        );
      }

      final GoogleSignInAccount gAccount =
          await GoogleSignIn.instance.authenticate(scopeHint: const ['email', 'profile']);

      final uid = generateUid(gAccount.email);
      final existing = await StorageService.loadAccount();
      final displayName = (gAccount.displayName?.trim().isNotEmpty ?? false)
          ? gAccount.displayName!.trim().toUpperCase().replaceAll(' ', '_')
          : gAccount.email.split('@').first.toUpperCase();

      final account = (existing != null && existing.email == gAccount.email)
          ? existing.copyWith(
              uid: uid,
              displayName: displayName,
              provider: AuthProviderType.google,
              photoUrl: gAccount.photoUrl,
              isGoogleVerified: true,
            )
          : UserAccount(
              uid: uid,
              displayName: displayName,
              email: gAccount.email,
              provider: AuthProviderType.google,
              photoUrl: gAccount.photoUrl,
              isGoogleVerified: true,
              gold: 5500,
              diamonds: 420,
            );

      await StorageService.saveAccount(account);
      return GoogleAuthResult(account: account);
    } on GoogleSignInException catch (e) {
      debugPrint('GoogleSignInException: ${e.code} ${e.description}');
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return const GoogleAuthResult(
          error: 'Inicio de sesión con Google cancelado.',
        );
      }
      return GoogleAuthResult(
        needsOAuthSetup: true,
        error:
            'Google OAuth necesita vincular el SHA-1 del APK en Google Cloud Console (${e.code.name}). Puedes vincular tu Client ID en Configuración o entrar con cuenta Google local.',
      );
    } catch (e) {
      debugPrint('Google OAuth fallback reason: $e');
      return GoogleAuthResult(
        needsOAuthSetup: true,
        error:
            'No se pudo completar OAuth directo con Google ($e). Puedes configurar tu Web Client ID en Ajustes o usar acceso rápido.',
      );
    }
  }

  /// Creates a local Google-style profile session when testing without Google Cloud SHA-1 linked.
  static Future<UserAccount> signInGoogleLocal({
    required String name,
    required String email,
    String heroId = 'kairo',
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanName = name.trim().isEmpty
        ? cleanEmail.split('@').first.toUpperCase()
        : name.trim().toUpperCase().replaceAll(' ', '_');
    final account = UserAccount(
      uid: generateUid(cleanEmail.isEmpty ? cleanName : cleanEmail),
      displayName: cleanName,
      email: cleanEmail.isEmpty ? '$cleanName@gmail.com' : cleanEmail,
      provider: AuthProviderType.google,
      avatarHeroId: heroId,
      isGoogleVerified: false,
      gold: 5000,
      diamonds: 380,
    );
    await StorageService.saveAccount(account);
    return account;
  }

  static Future<UserAccount> signInLocalAccount({
    required String username,
    required String email,
  }) async {
    final clean = username.trim().isEmpty ? 'WANDEL_PRO' : username.trim();
    final account = UserAccount(
      uid: generateUid('${email.trim()}:$clean'),
      displayName: clean.toUpperCase(),
      email: email.trim().isEmpty ? '$clean@wandel.inc' : email.trim(),
      provider: AuthProviderType.local,
      gold: 4800,
      diamonds: 350,
    );
    await StorageService.saveAccount(account);
    return account;
  }

  static Future<UserAccount> signInGuest() async {
    final existing = await StorageService.loadAccount();
    if (existing != null && existing.provider == AuthProviderType.guest) {
      return existing;
    }
    final rnd = Random().nextInt(9000) + 1000;
    final account = UserAccount(
      uid: 'KF-G$rnd',
      displayName: 'INVITADO_$rnd',
      email: 'invitado@wandel.inc',
      provider: AuthProviderType.guest,
      gold: 4500,
      diamonds: 320,
    );
    await StorageService.saveAccount(account);
    return account;
  }

  static Future<void> signOut() async {
    try {
      if (_googleInitialized) {
        await GoogleSignIn.instance.signOut();
      }
    } catch (_) {}
    await StorageService.clearAccount();
  }
}
