import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ชุดค่าสีหลักของ Campo ที่ใช้ร่วมกันทั้งธีมสว่างและธีมมืด
/// แปลงมาจาก CSS custom properties ชุดเดียวกับที่ใช้ใน wireframe/mockup
class AppColors {
  AppColors._();

  // Brand
  // Week 5 (accessibility): เดิม primary = #3B82F6 ให้ contrast กับขาวแค่ 3.68:1
  // (ต่ำกว่าเกณฑ์ WCAG AA 4.5:1 สำหรับตัวอักษรปกติ) จึงเข้มขึ้นเป็น #2563EB = 5.17:1
  // ยังเป็นโทนฟ้าเดิม ใช้ได้ทั้งปุ่ม (ตัวอักษรขาวบนฟ้า) และตัวอักษรสีฟ้าบนพื้นขาว
  static const primary = Color(0xFF2563EB);
  static const primaryDark = Color(0xFF1E3A8A);
  static const accent = Color(
    0xFFFBBF24,
  ); // ใช้เป็นพื้นเท่านั้น ห้ามใช้เป็นสีตัวอักษรบนขาว (1.67:1)

  // Dark mode: ฟ้าต้อง "สว่างขึ้น" ถึงจะอ่านบนพื้นเข้มได้ (#60A5FA บน #1E293B = 5.75:1)
  // และตัวอักษรบนปุ่มฟ้าอ่อนใช้สีเข้ม (7.0:1) แทนขาว
  static const primaryOnDark = Color(0xFF60A5FA);

  // Status
  // success เดิม #22C55E ให้ contrast 2.28:1 บนขาว -> ใช้ #15803D (5.02:1) ถ้าเป็นตัวอักษร/ไอคอนสำคัญ
  static const success = Color(0xFF15803D);
  // error เดิม #EF4444 = 3.76:1 -> #DC2626 = 4.83:1 (dark mode ใช้ #F87171 = 5.29:1)
  static const error = Color(0xFFDC2626);
  static const errorOnDark = Color(0xFFF87171);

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
    final isDark = brightness == Brightness.dark;
    // สีที่ต้องต่างกันระหว่างโหมดสว่าง/มืด เพื่อให้ผ่าน contrast ทั้งสองโหมด
    final primary = isDark ? AppColors.primaryOnDark : AppColors.primary;
    final onPrimary = isDark ? AppColors.bgDark : Colors.white;
    final error = isDark ? AppColors.errorOnDark : AppColors.error;
    final onError = isDark ? AppColors.bgDark : Colors.white;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      secondary: AppColors.accent,
      onSecondary: AppColors.textLight, // accent พื้นเหลือง ใช้ตัวอักษรเข้มเสมอ
      error: error,
      onError: onError,
      surface: surface,
      onSurface: text,
      // ข้อความ/ไอคอนรอง (เช่น เวลา, ป้ายวันที่, แท็บที่ไม่ได้เลือก) ใช้สี muted
      // ที่ผ่าน AA ทั้งสองโหมด แทนที่จะไปใช้ Colors.grey ที่ contrast ต่ำ (2.68:1)
      onSurfaceVariant: muted,
      outline: border,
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
              backgroundColor: primary,
              foregroundColor: onPrimary,
              disabledBackgroundColor: primary.withOpacity(0.5),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ).copyWith(
              overlayColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.pressed)
                    ? AppColors.primaryDark.withOpacity(0.2)
                    : null,
              ),
            ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: BorderSide(color: primary),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: primary),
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
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: error),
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
        selectedItemColor: primary,
        unselectedItemColor: muted,
        type: BottomNavigationBarType.fixed,
        showUnselectedLabels: true,
      ),
      // --- FAB: ปุ่มเพิ่มโพสต์กลมสีฟ้ากลางแถบล่าง ---
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: onPrimary,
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
