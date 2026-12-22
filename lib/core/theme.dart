/// Tema VibeChat — DESIGN SYSTEM "CARTOON" (Neo-Brutalism).
/// Struktur & alur tetap KLON WHATSAPP (tab, list, bubble, centang),
/// tapi visual memakai sistem "Cartoon":
///   border navy 1.5px  : hsl(210 70% 25%)  -> #13406C
///   primary blue       : hsl(210 85% 42%)  -> #106BC6
///   CTA yellow         : hsl(42 100% 60%)  -> #FFC233
///   aksen sky          : hsl(199 92% 82%)  -> #A7E1FB
///   background terang  : hsl(203 100% 96%) -> #EBF7FF
///   teks navy          : #10233B
///   hard shadow        : 0 3px 0 (tanpa blur) — gaya cartoon-sticker
/// Font: Plus Jakarta Sans (400-800; heading pakai font-black/w800).
/// Nama konstanta lama (waTeal, waGreen, dst.) dipertahankan sebagai alias
/// agar SELURUH layar otomatis ikut gaya Cartoon tanpa ubah tiap file.
import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  // ===== Palet CARTOON (nilai sumber) =====
  static const Color cartoonBorder = Color(0xFF13406C);
  static const Color cartoonShadow = Color(0xFF13406C);
  static const Color cartoonNavyText = Color(0xFF10233B);
  static const Color cartoonBlue = Color(0xFF106BC6);
  static const Color cartoonBlueDeep = Color(0xFF0D57A0);
  static const Color cartoonYellow = Color(0xFFFFC233);
  static const Color cartoonSky = Color(0xFFA7E1FB);
  static const Color cartoonBg = Color(0xFFEBF7FF);
  static const Color cartoonYellowSoft = Color(0xFFFFE8B3);
  static const Color cartoonRed = Color(0xFFE5484D);

  // ===== Alias kompatibilitas (semua layar lama otomatis ikut) =====
  // waTeal  -> biru interaksi Cartoon
  // waGreen -> kuning CTA Cartoon (FAB / tombol utama)
  // waGreenSoft -> kuning lembut (container highlight / bubble keluar terang)
  // waGreenDeep -> navy tua (teks di atas kuning / bubble keluar gelap)
  static const Color waTeal = cartoonBlue;
  static const Color waTealDeep = cartoonBlueDeep;
  static const Color waGreen = cartoonYellow;
  static const Color waGreenDeep = cartoonNavyText;
  static const Color waGreenSoft = cartoonYellowSoft;
  static const Color waChatBgLight = cartoonBg;
  static const Color waChatBgDark = Color(0xFF0A1B30);
  static const Color waPanelDark = Color(0xFF122C4A);
  static const Color waInputDark = Color(0xFF16344F);
  static const Color waTextLight = cartoonNavyText;
  static const Color waTextDark = Color(0xFFEAF4FF);
  static const Color waTextSecLight = Color(0xFF5E7391);
  static const Color waTextSecDark = Color(0xFF8FB0D4);
  static const Color waDivider = Color(0xFFCFE2F7);
  static const Color waDividerDark = Color(0xFF1E4266);
  static const Color waTickBlue = Color(0xFF3D9BE9);
  static const Color waSearchLight = Color(0xFFDCEBFF);
  static const Color waSearchDark = Color(0xFF0F2440);
  static const Color waChipUnselLight = Color(0xFFDCEBFF);
  static const Color waChipSelLight = cartoonYellowSoft;
  static const Color waChipUnselDark = Color(0xFF0F2440);
  static const Color waChipSelDark = Color(0xFF14508E);
  static const Color waRed = cartoonRed;

  // ===== Alias kompatibilitas lama (nilai dipetakan ke Cartoon) =====
  static const Color cream = cartoonBg;              // bg terang
  static const Color creamSoft = waSearchLight;      // fill input terang
  static const Color ink = cartoonNavyText;          // teks utama terang
  static const Color accent = cartoonBlue;           // biru interaksi
  static const Color accentDark = cartoonBlueDeep;
  static const Color success = cartoonBlue;
  static const Color danger = cartoonRed;
  static const Color dangerSoft = cartoonRed;
  static const Color purple = cartoonSky;            // container sekunder
  static const Color purpleSoft = cartoonSky;
  static const Color noteYellow = cartoonYellowSoft;
  static const Color brand = cartoonBlue;

  // Warna chat (bubble & wallpaper) — struktur WA, warna Cartoon.
  static const Color chatBgLight = cartoonBg;
  static const Color chatBgDark = waChatBgDark;
  static const Color bubbleOutLight = cartoonYellowSoft;
  static const Color bubbleOutDark = Color(0xFF14508E);
  static const Color bubbleInDark = waPanelDark;
  static const Color bubbleInLight = Colors.white;

  // Mode gelap (navy gelap)
  static const Color dBg = waChatBgDark;
  static const Color dSurface = waPanelDark;
  static const Color dCream = waTextDark;
  static const Color dBorder = Color(0xFF1E4266);

  /// HARD SHADOW khas Cartoon: offset 3px ke bawah, TANPA blur,
  /// warna navy 30% (mirip shadow-[0_3px_0_.../0.3] di web).
  static List<BoxShadow> shadowLight({double off = 3, Color? color}) => [
        BoxShadow(
            color: color ?? const Color(0x4D13406C),
            offset: Offset(0, off),
            blurRadius: 0),
      ];

  static List<BoxShadow> shadowDark({double off = 3}) => [
        BoxShadow(
            color: Colors.black.withOpacity(0.45),
            offset: Offset(0, off),
            blurRadius: 0),
      ];

  /// Border kartun: navy 1.5px.
  static Border border({Color? color, double w = 1.5}) =>
      Border.all(color: color ?? cartoonBorder, width: w);

  // === Font: Plus Jakarta Sans ===
  static const String fontBody = 'PlusJakartaSans';
  static const String fontMono = 'PlusJakartaSans';

  static TextTheme _textTheme(Color fg, Color fgSec) => TextTheme(
        headlineSmall: TextStyle(
            fontWeight: FontWeight.w800, color: fg, height: 1.15),
        headlineMedium: TextStyle(
            fontWeight: FontWeight.w800, color: fg, height: 1.15),
        titleLarge: TextStyle(fontWeight: FontWeight.w800, color: fg),
        titleMedium: TextStyle(fontWeight: FontWeight.w700, color: fg),
        titleSmall: TextStyle(fontWeight: FontWeight.w600, color: fg),
        bodyLarge: TextStyle(color: fg, height: 1.4),
        bodyMedium: TextStyle(color: fg, height: 1.4, fontSize: 15),
        bodySmall: TextStyle(color: fgSec, fontSize: 12.5),
        labelLarge: TextStyle(fontWeight: FontWeight.w700, color: fg),
        labelMedium: TextStyle(fontWeight: FontWeight.w600, color: fgSec, fontSize: 12),
        labelSmall: TextStyle(fontWeight: FontWeight.w500, color: fgSec, fontSize: 11),
      );

  static ThemeData _base(Brightness b) {
    final bool dark = b == Brightness.dark;
    final Color bg = dark ? dBg : cartoonBg;
    final Color surface = dark ? dSurface : Colors.white;
    final Color fg = dark ? dCream : ink;
    final Color fgSec = dark ? waTextSecDark : waTextSecLight;
    final Color borderColor = dark ? dBorder : cartoonBorder;
    final Color fill = dark ? waSearchDark : waSearchLight;

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      fontFamily: fontBody,
      colorScheme: ColorScheme(
        brightness: b,
        primary: dark ? cartoonSky : cartoonBlue,
        onPrimary: dark ? cartoonNavyText : Colors.white,
        secondary: dark ? cartoonYellow : cartoonBlue,
        onSecondary: dark ? cartoonNavyText : Colors.white,
        error: danger,
        onError: Colors.white,
        surface: surface,
        onSurface: fg,
        surfaceContainerHighest: fill,
        onSurfaceVariant: fgSec,
        outline: borderColor,
        outlineVariant: borderColor,
        primaryContainer: dark ? waChipSelDark : waGreenSoft,
        onPrimaryContainer: dark ? waTextDark : cartoonNavyText,
        secondaryContainer: dark ? waChipSelDark : cartoonSky,
        onSecondaryContainer: dark ? waTextDark : cartoonNavyText,
        errorContainer: const Color(0x2DE5484D),
        onErrorContainer: danger,
      ),
      scaffoldBackgroundColor: bg,
      textTheme: _textTheme(fg, fgSec),
      splashFactory: InkRipple.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: dark ? const Color(0xFF0F2440) : Colors.white,
        foregroundColor: fg,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
            fontSize: 21, fontWeight: FontWeight.w800, color: fg),
        shape: Border(bottom: BorderSide(color: dark ? dBorder : cartoonBorder,
            width: dark ? 1 : 1.5)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? waInputDark : Colors.white,
        hintStyle: TextStyle(color: fgSec.withOpacity(0.85)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: dark ? dBorder : cartoonBorder, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: dark ? dBorder : cartoonBorder, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: dark ? cartoonSky : cartoonBlue, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: cartoonRed, width: 1.4),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: cartoonRed, width: 1.8),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: cartoonBlue,
          foregroundColor: Colors.white,
          disabledBackgroundColor: fill,
          disabledForegroundColor: fgSec,
          minimumSize: const Size.fromHeight(50),
          elevation: 0,
          textStyle: const TextStyle(
              fontFamily: fontBody, fontSize: 15, fontWeight: FontWeight.w800),
          side: BorderSide(color: dark ? dBorder : cartoonBorder, width: 1.5),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(999)),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: dark ? cartoonSky : cartoonBlue,
          minimumSize: const Size.fromHeight(50),
          side: BorderSide(color: dark ? dBorder : cartoonBorder, width: 1.5),
          textStyle: const TextStyle(
              fontFamily: fontBody, fontSize: 15, fontWeight: FontWeight.w800),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(999)),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: surface,
          foregroundColor: fg,
          elevation: 0,
          side: BorderSide(color: dark ? dBorder : cartoonBorder, width: 1.5),
          textStyle: const TextStyle(
              fontFamily: fontBody, fontSize: 15, fontWeight: FontWeight.w800),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(999)),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: dark ? cartoonSky : cartoonBlue,
          textStyle: const TextStyle(
              fontFamily: fontBody, fontSize: 14.5, fontWeight: FontWeight.w700),
        ),
      ),
      iconTheme: IconThemeData(color: fg, size: 24),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: dark ? const Color(0xFF0F2440) : Colors.white,
        indicatorColor: Colors.transparent,
        elevation: 0,
        height: 64,
        labelTextStyle: WidgetStatePropertyAll(TextStyle(
            fontFamily: fontBody,
            fontSize: 11.5, fontWeight: FontWeight.w700, color: fg)),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? (dark ? cartoonSky : cartoonBlue)
                : fgSec,
            size: 26)),
        surfaceTintColor: Colors.transparent,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: cartoonYellow,
        foregroundColor: cartoonNavyText,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: const BorderSide(color: cartoonBorder, width: 1.5),
        ),
        elevation: 0,
        highlightElevation: 0,
      ),
      dividerTheme: DividerThemeData(
          color: dark ? waDividerDark : waDivider, thickness: 1, space: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: dark ? dBorder : cartoonBorder, width: 1.5),
        ),
        titleTextStyle: TextStyle(
            fontFamily: fontBody,
            fontSize: 18, fontWeight: FontWeight.w800, color: fg),
        contentTextStyle: TextStyle(
            fontFamily: fontBody,
            fontSize: 14.5, color: fgSec, height: 1.45),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? waInputDark : cartoonNavyText,
        contentTextStyle: const TextStyle(
            fontFamily: fontBody, fontSize: 13.5, color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: dark ? dBorder : cartoonBorder, width: 1.5),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: fgSec,
        titleTextStyle: TextStyle(
            fontFamily: fontBody,
            fontSize: 15.5, fontWeight: FontWeight.w700, color: fg),
        subtitleTextStyle: TextStyle(
            fontFamily: fontBody, fontSize: 13, color: fgSec),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: fill,
        side: BorderSide(color: dark ? dBorder : cartoonBorder, width: 1.2),
        labelStyle: TextStyle(
            fontFamily: fontBody,
            fontSize: 12.5, fontWeight: FontWeight.w700, color: fg),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
          color: cartoonBlue, linearTrackColor: fill),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Colors.white : fgSec),
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? (dark ? cartoonSky : cartoonBlue)
                : (dark ? waInputDark : waSearchLight)),
        trackOutlineColor: WidgetStatePropertyAll(
            dark ? Colors.transparent : cartoonBorder),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: fg,
        unselectedLabelColor: fgSec,
        labelStyle: const TextStyle(
            fontFamily: fontBody,
            fontSize: 13.5, fontWeight: FontWeight.w800),
        unselectedLabelStyle: const TextStyle(
            fontFamily: fontBody,
            fontSize: 13.5, fontWeight: FontWeight.w500),
        indicatorColor: dark ? cartoonSky : cartoonBlue,
        dividerColor: borderColor,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: dark ? const Color(0xFF0F2440) : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          side: BorderSide(color: cartoonBorder, width: 1.5),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: dark ? const Color(0xFF0F2440) : Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: dark ? dBorder : cartoonBorder, width: 1.5),
        ),
        textStyle: TextStyle(
            fontFamily: fontBody, fontSize: 14.5, color: fg),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
            color: dark ? waInputDark : cartoonNavyText,
            borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(
            fontFamily: fontBody, fontSize: 12, color: Colors.white),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: dark ? cartoonSky : cartoonBlue,
        selectionColor: (dark ? cartoonSky : cartoonBlue).withOpacity(0.25),
      ),
    );
  }

  static ThemeData light() => _base(Brightness.light);
  static ThemeData dark() => _base(Brightness.dark);

  /// Warna avatar inisial deterministik (palet Cartoon).
  static Color roleColor(String role) {
    switch (role) {
      case 'owner':
        return cartoonRed;
      case 'svip':
        return cartoonBlueDeep;
      case 'vip':
        return cartoonBlue;
      default:
        return waSearchLight;
    }
  }
}
