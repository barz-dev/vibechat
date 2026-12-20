/// Tema VibeChat — NEOBRUTALISM (referensi rcht.zip).
/// Palet: krem #FCF9F2, tinta #1A1A1A, aksen kuning #FFD026,
/// border 2px, hard shadow (blur 0), font Space Grotesk + DM Mono.
import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  // === Palet neobrutalism ===
  static const Color cream = Color(0xFFFCF9F2);
  static const Color creamSoft = Color(0xFFF5F2EB); // input fill
  static const Color ink = Color(0xFF1A1A1A);
  static const Color accent = Color(0xFFFFD026); // kuning
  static const Color accentDark = Color(0xFFE8B900);
  static const Color success = Color(0xFF059669);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFF6B6B);
  static const Color purple = Color(0xFFC4B5FD);
  static const Color purpleSoft = Color(0xFFFDE68A);
  static const Color noteYellow = Color(0xFFFFF4BF); // copybox bg

  /// Alias kompatibilitas: warna brand utama (= aksen kuning neobrutalism).
  static const Color brand = accent;

  // warna chat (tetap nuansa WA)
  static const Color chatBgLight = Color(0xFFECE5DD);
  static const Color chatBgDark = Color(0xFF0B141A);
  static const Color bubbleOutLight = Color(0xFFD7F5C8);
  static const Color bubbleOutDark = Color(0xFF005C4B);
  static const Color bubbleInDark = Color(0xFF202C33);
  static const Color bubbleInLight = Color(0xFFFFFFFF);

  // dark neobrutalism
  static const Color dBg = Color(0xFF141414);
  static const Color dSurface = Color(0xFF1F1F1F);
  static const Color dCream = Color(0xFFF5F2EB); // fg gelap
  static const Color dBorder = Color(0xFFF5F2EB);

  /// Hard shadow neobrutalism: offset + blur 0.
  static List<BoxShadow> shadowLight({double off = 4, Color? color}) =>
      [BoxShadow(color: color ?? ink, offset: Offset(off, off), blurRadius: 0)];

  static List<BoxShadow> shadowDark({double off = 4}) => const [
        BoxShadow(color: Colors.black, offset: Offset(4, 4), blurRadius: 0),
      ];

  static Border border({Color? color, double w = 2}) =>
      Border.all(color: color ?? ink, width: w);

  // === Font ===
  static const String fontBody = 'SpaceGrotesk';
  static const String fontMono = 'DMMono';

  static TextTheme _textTheme(Color fg) => TextTheme(
        displaySmall: TextStyle(
            fontFamily: fontBody, fontWeight: FontWeight.w700, color: fg, height: 1.1),
        headlineMedium: TextStyle(
            fontFamily: fontBody, fontWeight: FontWeight.w700, color: fg, height: 1.15),
        headlineSmall: TextStyle(
            fontFamily: fontBody, fontWeight: FontWeight.w700, color: fg, height: 1.15),
        titleLarge: TextStyle(
            fontFamily: fontBody, fontWeight: FontWeight.w700, color: fg),
        titleMedium: TextStyle(
            fontFamily: fontBody, fontWeight: FontWeight.w600, color: fg),
        titleSmall: TextStyle(
            fontFamily: fontBody, fontWeight: FontWeight.w600, color: fg),
        bodyLarge: TextStyle(fontFamily: fontBody, color: fg, height: 1.45),
        bodyMedium: TextStyle(fontFamily: fontBody, color: fg, height: 1.45),
        bodySmall: TextStyle(fontFamily: fontMono, color: fg, fontSize: 12),
        labelLarge: TextStyle(
            fontFamily: fontMono, fontWeight: FontWeight.w600, color: fg),
        labelMedium: TextStyle(fontFamily: fontMono, color: fg, fontSize: 12),
        labelSmall: TextStyle(fontFamily: fontMono, color: fg, fontSize: 10.5),
      );

  static ThemeData _base(Brightness b) {
    final bool dark = b == Brightness.dark;
    final Color bg = dark ? dBg : cream;
    final Color surface = dark ? dSurface : Colors.white;
    final Color fg = dark ? dCream : ink;
    final Color borderColor = dark ? dBorder : ink;
    final Color fill = dark ? dSurface : creamSoft;

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: ColorScheme(
        brightness: b,
        primary: dark ? accent : ink,
        onPrimary: dark ? ink : Colors.white,
        secondary: accent,
        onSecondary: ink,
        error: danger,
        onError: Colors.white,
        surface: surface,
        onSurface: fg,
        surfaceContainerHighest: fill,
        onSurfaceVariant: dark ? Colors.white70 : const Color(0xFF55524C),
        outline: borderColor,
        outlineVariant: borderColor,
        primaryContainer: accent,
        onPrimaryContainer: ink,
        secondaryContainer: purple,
        onSecondaryContainer: ink,
        errorContainer: const Color(0x33DC2626),
        onErrorContainer: danger,
      ),
      scaffoldBackgroundColor: bg,
      textTheme: _textTheme(fg),
      splashFactory: InkRipple.splashFactory,
      // AppBar krem + garis bawah tegas
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: fg,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
            fontFamily: fontBody, fontSize: 21, fontWeight: FontWeight.w700, color: fg),
        shape: Border(bottom: BorderSide(color: borderColor, width: 2)),
      ),
      // Input: fill krem, border 2px
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: fill,
        hintStyle: TextStyle(color: fg.withOpacity(0.38), fontFamily: fontBody),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderColor, width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderColor, width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderColor, width: 2.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: danger, width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: danger, width: 2.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      // Tombol utama: kuning, border, teks mono
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: ink,
          disabledBackgroundColor: fill,
          disabledForegroundColor: fg.withOpacity(0.4),
          minimumSize: const Size.fromHeight(52),
          elevation: 0,
          textStyle: const TextStyle(
              fontFamily: fontMono, fontSize: 15, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: borderColor, width: 2),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: fg,
          minimumSize: const Size.fromHeight(52),
          side: BorderSide(color: borderColor, width: 2),
          textStyle: const TextStyle(
              fontFamily: fontMono, fontSize: 15, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: surface,
          foregroundColor: fg,
          elevation: 0,
          side: BorderSide(color: borderColor, width: 2),
          textStyle: const TextStyle(
              fontFamily: fontMono, fontSize: 15, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: fg,
          textStyle: const TextStyle(
              fontFamily: fontMono, fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      iconTheme: IconThemeData(color: fg, size: 24),
      // Bottom nav
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: bg,
        indicatorColor: accent,
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStatePropertyAll(TextStyle(
            fontFamily: fontMono,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: fg)),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            color: fg, size: states.contains(WidgetState.selected) ? 24 : 22)),
        surfaceTintColor: Colors.transparent,
      ),
      // FAB kuning kotak-ish
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: ink,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: borderColor, width: 2),
        ),
        elevation: 0,
        highlightElevation: 0,
      ),
      dividerTheme: DividerThemeData(
          color: fg.withOpacity(0.16), thickness: 1.2, space: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: borderColor, width: 2),
        ),
        titleTextStyle: TextStyle(
            fontFamily: fontBody, fontSize: 18, fontWeight: FontWeight.w700, color: fg),
        contentTextStyle: TextStyle(
            fontFamily: fontBody, fontSize: 14.5, color: fg, height: 1.45),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: ink,
        contentTextStyle: const TextStyle(
            fontFamily: fontMono, fontSize: 13, color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: dark ? dBorder : ink, width: 2),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: fg,
        titleTextStyle: TextStyle(
            fontFamily: fontBody, fontSize: 15.5, fontWeight: FontWeight.w600, color: fg),
        subtitleTextStyle: TextStyle(
            fontFamily: fontBody, fontSize: 12.5, color: fg.withOpacity(0.55)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        side: BorderSide(color: borderColor, width: 2),
        labelStyle: TextStyle(
            fontFamily: fontMono, fontSize: 12, fontWeight: FontWeight.w600, color: fg),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: accent, linearTrackColor: fill),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? ink : surface),
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? accent : fill),
        trackOutlineColor: WidgetStatePropertyAll(borderColor),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: fg,
        unselectedLabelColor: fg.withOpacity(0.55),
        labelStyle: const TextStyle(
            fontFamily: fontMono, fontSize: 13, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(
            fontFamily: fontMono, fontSize: 13, fontWeight: FontWeight.w500),
        indicatorColor: accent,
        dividerColor: borderColor,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: borderColor, width: 2),
        ),
        textStyle: TextStyle(fontFamily: fontBody, fontSize: 14, color: fg),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
            color: ink, borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontFamily: fontMono, fontSize: 12, color: Colors.white),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: accent,
        selectionColor: accent.withOpacity(0.35),
      ),
    );
  }

  static ThemeData light() => _base(Brightness.light);
  static ThemeData dark() => _base(Brightness.dark);

  /// Warna peran/role ala tag rcht (vip/svip/owner/free).
  static Color roleColor(String role) {
    switch (role) {
      case 'owner':
        return dangerSoft;
      case 'svip':
        return purple;
      case 'vip':
        return accent;
      default:
        return creamSoft;
    }
  }
}
