import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Campo — Color Design Tokens
/// แปลงมาจาก CSS custom properties ชุดเดียวกับที่ใช้ใน wireframe/mockup
class AppColors {
  AppColors._();

  // Brand
  static const primary = Color(0xFF3B82F6);
  static const primaryDark = Color(0xFF1E3A8A);
  static const accent = Color(0xFFFBBF24);

  // Status
  static const success = Color(0xFF22C55E);
  static const error = Color(0xFFEF4444);

  // Light surface
  static const bgLight = Color(0xFFF8FAFC);
  static const surfaceLight = Color(0xFFFFFFFF);
  static const borderLight = Color(0xFFE2E8F0);
  static const textLight = Color(0xFF1E293B);
  static const mutedLight = Color(0xFF64748B);

  // Dark surface (ค่าเดียวกับ --bg/--surface/... ใน @media (prefers-color-scheme: dark))
  static const bgDark = Color(0xFF0F172A);
  static const surfaceDark = Color(0xFF1E293B);
  static const borderDark = Color(0xFF334155);
  static const textDark = Color(0xFFF1F5F9);
  static const mutedDark = Color(0xFF94A3B8);
}

class AppTheme {
  AppTheme._();

  static ThemeData get light => _buildTheme(
    brightness: Brightness.light,
    bg: AppColors.bgLight,
    surface: AppColors.surfaceLight,
    border: AppColors.borderLight,
    text: AppColors.textLight,
    muted: AppColors.mutedLight,
  );

  static ThemeData get dark => _buildTheme(
    brightness: Brightness.dark,
    bg: AppColors.bgDark,
    surface: AppColors.surfaceDark,
    border: AppColors.borderDark,
    text: AppColors.textDark,
    muted: AppColors.mutedDark,
  );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color bg,
    required Color surface,
    required Color border,
    required Color text,
    required Color muted,
  }) {
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: AppColors.primary,
      onPrimary: Colors.white,
      secondary: AppColors.accent,
      onSecondary: AppColors.textLight, // accent พื้นเหลือง ใช้ตัวอักษรเข้มเสมอ
      error: AppColors.error,
      onError: Colors.white,
      surface: surface,
      onSurface: text,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: bg,
      // --- AppBar: header ใช้ primaryDark ตาม token ---
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: text,
        elevation: 0,
        centerTitle: true,
        // ใช้ฟอนต์ Kanit กับหัวข้อบน AppBar ให้ดูหนาชัด เป็นจุดเด่นของหน้า
        titleTextStyle: GoogleFonts.kanit(
          color: text,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      // --- ปุ่มหลัก: btn-primary / :hover -> primaryDark ---
      elevatedButtonTheme: ElevatedButtonThemeData(
        style:
            ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.5),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ).copyWith(
              overlayColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.pressed)
                    ? AppColors.primaryDark.withValues(alpha: 0.2)
                    : null,
              ),
            ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.primary),
      ),
      // --- Input field: ตาม input border ใน mockup ---
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: TextStyle(color: muted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.error),
        ),
      ),
      // --- Card: .card { surface + border } ---
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: border),
        ),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1),
      // --- Bottom nav: ตาม mockup (active = primary, inactive = muted) ---
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: muted,
        type: BottomNavigationBarType.fixed,
        showUnselectedLabels: true,
      ),
      // --- FAB: ปุ่มเพิ่มโพสต์กลมสีฟ้ากลางแถบล่าง ---
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      // GoogleFonts.kanitTextTheme ครอบฟอนต์ Kanit ทับทุกสไตล์ข้อความ
      // (headline, title, body, label ฯลฯ) ในครั้งเดียว โดยยังคงสี/ขนาด
      // ที่กำหนดไว้ในแต่ละ TextStyle เดิมไว้ครบ ไม่ต้องเขียนซ้ำทีละสไตล์
      textTheme: GoogleFonts.kanitTextTheme(
        TextTheme(
          bodyLarge: TextStyle(color: text),
          bodyMedium: TextStyle(color: text),
          bodySmall: TextStyle(color: muted),
          labelSmall: TextStyle(color: muted),
          titleLarge: TextStyle(color: text, fontWeight: FontWeight.bold),
          titleMedium: TextStyle(color: text, fontWeight: FontWeight.w600),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: text,
        contentTextStyle: TextStyle(color: surface),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

/// ---- วิธีใช้ใน main.dart ----
/// MaterialApp(
///   theme: AppTheme.light,
///   darkTheme: AppTheme.dark,
///   themeMode: ThemeMode.system, // ตาม @media (prefers-color-scheme: dark)
///   ...
/// )
///
/// ใช้สี success/error ตรง ๆ เวลาจำเป็น (เช่น badge, lockout message):
///   Text('ผิดครบ 3 ครั้ง', style: TextStyle(color: AppColors.error))
///   Icon(Icons.check_circle, color: AppColors.success)
