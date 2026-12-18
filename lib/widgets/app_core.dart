import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// HTB x THM inspired color palette for Smart CYBERLAB.
class AppColors {
  AppColors._();
  static const background = Color(0xFF0B121F);
  static const navSurface = Color(0xFF212C42);
  static const cardSurface = Color(0xFF161F30);
  static const border = Color(0xFF273449);
  static const lime = Color(0xFF9FEF00);
  static const thmRed = Color(0xFFA20606);
  static const criticalBright = Color(0xFFEF4444);
  static const info = Color(0xFF38BDF8);
  static const warning = Color(0xFFF59E0B);
  static const highRisk = Color(0xFFF97316);
  static const safe = Color(0xFF22C55E);
  static const textPrimary = Color(0xFFF1F5F9);
  static const textSecondary = Color(0xFF94A3B8);
}

class AppTheme {
  AppTheme._();

  static ThemeData get darkTheme {
    final head = GoogleFonts.spaceGrotesk(color: AppColors.textPrimary);
    final body = GoogleFonts.plusJakartaSans(color: AppColors.textPrimary);
    final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    OutlineInputBorder border([Color c = AppColors.border, double w = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c, width: w),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: body.fontFamily,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.lime,
        onPrimary: AppColors.background,
        secondary: AppColors.navSurface,
        onSecondary: AppColors.textPrimary,
        error: AppColors.criticalBright,
        surface: AppColors.cardSurface,
        onSurface: AppColors.textPrimary,
        outline: AppColors.border,
      ),
      textTheme: TextTheme(
        headlineLarge: head.copyWith(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.5),
        headlineMedium: head.copyWith(fontSize: 22, fontWeight: FontWeight.w700),
        titleLarge: head.copyWith(fontSize: 18, fontWeight: FontWeight.w600),
        titleMedium: body.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
        bodyLarge: body.copyWith(fontSize: 15),
        bodyMedium: body.copyWith(color: AppColors.textSecondary, fontSize: 13.5),
        labelLarge: body.copyWith(fontWeight: FontWeight.w700, fontSize: 14),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: head.copyWith(fontSize: 19, fontWeight: FontWeight.w700),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.cardSurface,
        hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: border(),
        enabledBorder: border(),
        focusedBorder: border(AppColors.lime, 1.5),
        errorBorder: border(AppColors.criticalBright),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.lime,
          foregroundColor: AppColors.background,
          minimumSize: const Size.fromHeight(50),
          shape: rounded,
          textStyle: head.copyWith(
            color: AppColors.background,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          side: const BorderSide(color: AppColors.border),
          minimumSize: const Size.fromHeight(48),
          shape: rounded,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.navSurface,
        indicatorColor: AppColors.lime.withValues(alpha: 0.16),
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? AppColors.lime : AppColors.textSecondary)),
        labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
              color: s.contains(WidgetState.selected) ? AppColors.lime : AppColors.textSecondary,
              fontSize: 11.5,
              fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            )),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.navSurface,
        contentTextStyle: const TextStyle(color: AppColors.textPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static TextStyle monoStyle({
    double fontSize = 12.5,
    Color color = AppColors.textPrimary,
    FontWeight fontWeight = FontWeight.w400,
  }) =>
      GoogleFonts.jetBrainsMono(fontSize: fontSize, color: color, fontWeight: fontWeight);
}

class AppFailure implements Exception {
  final String message;
  final String? code;
  const AppFailure(this.message, {this.code});

  @override
  String toString() => message;

  factory AppFailure.fromException(Object error) {
    if (error is AppFailure) return error;
    if (error is FirebaseAuthException) {
      return AppFailure(switch (error.code) {
        'user-not-found' || 'invalid-credential' => 'Invalid email or password.',
        'wrong-password' => 'Incorrect password.',
        'email-already-in-use' => 'An account already exists with this email.',
        'weak-password' => 'Password is too weak (min 6 characters).',
        'invalid-email' => 'Please enter a valid email address.',
        'network-request-failed' => 'No internet connection.',
        'too-many-requests' => 'Too many attempts. Please wait and retry.',
        _ => 'Authentication failed (${error.code}).',
      }, code: error.code);
    }
    if (error is FirebaseException) {
      if (error.code == 'permission-denied') {
        return const AppFailure('Access denied by security rules.', code: 'permission-denied');
      }
      if (error.code == 'unavailable') {
        return const AppFailure('Service unavailable. Offline cache active.', code: 'unavailable');
      }
      return AppFailure(error.message ?? 'Firebase error occurred.', code: error.code);
    }
    if (error is DioException) {
      return switch (error.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout =>
          const AppFailure('Request timed out. Check your network and Retry.', code: 'timeout'),
        DioExceptionType.connectionError =>
          const AppFailure('No internet connection. Reconnect and retry.', code: 'offline'),
        DioExceptionType.badResponse => switch (error.response?.statusCode) {
            429 => const AppFailure('API rate limit reached. Wait and retry.', code: 'rate_limit'),
            401 || 403 => const AppFailure('Invalid API key. Check Settings.', code: 'unauthorized'),
            final s => AppFailure('Server returned HTTP $s.', code: 'http_$s'),
          },
        _ => const AppFailure('Network request failed. Please try again.'),
      };
    }
    return AppFailure(error.toString().replaceFirst('Exception: ', ''));
  }
}

class Validators {
  Validators._();
  static final _emailRe = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');

  static String? email(String? v) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return 'Email is required';
    return _emailRe.hasMatch(t) ? null : 'Enter a valid email address';
  }

  static String? password(String? v) =>
      (v ?? '').isEmpty ? 'Password is required' : (v!.length < 6 ? 'Minimum 6 characters required' : null);

  static String? requiredField(String? v, String label) =>
      (v?.trim() ?? '').isEmpty ? '$label is required' : null;
}

class InputSanitizer {
  InputSanitizer._();

  static String cleanText(String raw, {int maxLength = 4000}) {
    final t = raw.trim().replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '');
    return t.length <= maxLength ? t : t.substring(0, maxLength);
  }

  /// Redacts API keys and bearer tokens before sending logs to external AI services.
  static String redactSensitiveData(String logText) => cleanText(logText, maxLength: 6000)
      .replaceAll(RegExp(r'\bAIza[0-9A-Za-z\-_]{20,}\b'), '[REDACTED_API_KEY]')
      .replaceAll(RegExp(r'\bBearer\s+[A-Za-z0-9\-._~+/]+=*\b', caseSensitive: false), 'Bearer [REDACTED_TOKEN]');
}
