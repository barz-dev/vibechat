/// Tema VibeChat — KLON UI WHATSAPP.
/// Palet resmi WhatsApp:
///   teal interaksi  #00A884 (link, switch, tombol)
///   hijau FAB terang #25D366 · bubble keluar terang #D9FDD3 · gelap #005C4B
///   bg chat gelap    #0B141A · panel gelap #202C33 · teks gelap #E9EDEF
///   teks sekunder    #667781 (terang) / #8696A0 (gelap) · centang biru #53BDEB
/// Nama konstanta lama dipertahankan sebagai alias agar seluruh layar
/// otomatis ikut berubah menjadi gaya WhatsApp.
import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  // ===== Palet WhatsApp =====
  static const Color waTeal = Color(0xFF00A884);
  static const Color waTealDeep = Color(0xFF008069);
  static const Color waGreen = Color(0xFF25D366);
  static const Color waGreenDeep = Color(0xFF005C4B);
  static const Color waGreenSoft = Color(0xFFD9FDD3);
  static const Color waChatBgLight = Color(0xFFEFEAE2);
  static const Color waChatBgDark = Color(0xFF0B141A);
  static const Color waPanelDark = Color(0xFF202C33);
  static const Color waInputDark = Color(0xFF2A3942);
  static const Color waTextLight = Color(0xFF111B21);
  static const Color waTextDark = Color(0xFFE9EDEF);
  static const Color waTextSecLight = Color(0xFF667781);
  static const Color waTextSecDark = Color(0xFF8696A0);
  static const Color waDivider = Color(0xFFE9EDEF);
  static const Color waDividerDark = Color(0xFF222D34);
  static const Color waTickBlue = Color(0xFF53BDEB);
  static const Color waSearchLight = Color(0xFFF0F2F5);
  static const Color waSearchDark = Color(0xFF202C33);
  static const Color waChipUnselLight = Color(0xFFF0F2F5);
  static const Color waChipSelLight = Color(0xFFD9FDD3);
  static const Color waChipUnselDark = Color(0xFF1F2C34);
  static const Color waChipSelDark = Color(0xFF103529);
  static const Color waRed = Color(0xFFEA0038);

  // ===== Alias kompatibilitas (nilai lama dipetakan ke palet WA) =====
  static const Color cream = Colors.white;          // bg terang
  static const Color creamSoft = waSearchLight;     // fill input terang
  static const Color ink = waTextLight;             // teks utama terang
  static const Color accent = waTeal;               // hijau interaksi
  static const Color accentDark = waTealDeep;
  static const Color success = waTeal;
  static const Color danger = waRed;
  static const Color dangerSoft = waRed;
  static const Color purple = waGreenSoft;          // container sekunder
  static const Color purpleSoft = waGreenSoft;
  static const Color noteYellow = waGreenSoft;
  static const Color brand = waTeal;

  // Warna chat (dipakai bubble & wallpaper)
  static const Color chatBgLight = waChatBgLight;
  static const Color chatBgDark = waChatBgDark;
  static const Color bubbleOutLight = waGreenSoft;
  static const Color bubbleOutDark = waGreenDeep;
  static const Color bubbleInDark = waPanelDark;
  static const Color bubbleInLight = Colors.white;

  // Mode gelap: panel & teks
  static const Color dBg = waChatBgDark;            // scaffold gelap
  static const Color dSurface = waPanelDark;        // kartu/surface gelap
  static const Color dCream = waTextDark;           // fg gelap
  static const Color dBorder = Color(0xFF2A3942);   // garis halus gelap

  /// Shadow lembut gaya WA (bukan hard-shadow neobrutalism).
  static List<BoxShadow> shadowLight({double off = 4, Color? color}) => [
        BoxShadow(
            color: (color ?? Colors.black).withOpacity(0.08),
            offset: const Offset(0, 1),
            blurRadius: 3),
      ];

  static List<BoxShadow> shadowDark({double off = 4}) => [
        BoxShadow(
            color: Colors.black.withOpacity(0.25),
            offset: const Offset(0, 1),
            blurRadius: 3),
      ];

  /// Border halus gaya WA.
  static Border border({Color? color, double w = 1}) =>
      Border.all(color: color ?? const Color(0xFFE9EDEF), width: w);

  // === Font: default Android (Roboto) seperti WhatsApp ===
  static const String fontBody = 'Roboto';
  static const String fontMono = 'Roboto';

  static TextTheme _textTheme(Color fg, Color fgSec) => TextTheme(
        headlineSmall: TextStyle(
            fontWeight: FontWeight.w600, color: fg, height: 1.2),
        titleLarge: TextStyle(fontWeight: FontWeight.w600, color: fg),
        titleMedium: TextStyle(fontWeight: FontWeight.w500, color: fg),
        titleSmall: TextStyle(fontWeight: FontWeight.w500, color: fg),
        bodyLarge: TextStyle(color: fg, height: 1.4),
        bodyMedium: TextStyle(color: fg, height: 1.4, fontSize: 15),
        bodySmall: TextStyle(color: fgSec, fontSize: 12.5),
        labelLarge: TextStyle(fontWeight: FontWeight.w500, color: fg),
        labelMedium: TextStyle(color: fgSec, fontSize: 12),
        labelSmall: TextStyle(color: fgSec, fontSize: 11),
      );

  static ThemeData _base(Brightness b) {
    final bool dark = b == Brightness.dark;
    final Color bg = dark ? dBg : Colors.white;
    final Color surface = dark ? dSurface : Colors.white;
    final Color fg = dark ? dCream : ink;
    final Color fgSec = dark ? waTextSecDark : waTextSecLight;
    final Color borderColor = dark ? dBorder : waDivider;
    final Color fill = dark ? waSearchDark : waSearchLight;

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: ColorScheme(
        brightness: b,
        primary: dark ? waTeal : waTeal,
        onPrimary: Colors.white,
        secondary: dark ? waGreen : waTeal,
        onSecondary: dark ? waChatBgDark : Colors.white,
        error: danger,
        onError: Colors.white,
        surface: surface,
        onSurface: fg,
        surfaceContainerHighest: fill,
        onSurfaceVariant: fgSec,
        outline: borderColor,
        outlineVariant: borderColor,
        primaryContainer: dark ? waGreenDeep : waGreenSoft,
        onPrimaryContainer: dark ? waGreenSoft : waGreenDeep,
        secondaryContainer: dark ? waChipSelDark : waChipSelLight,
        onSecondaryContainer: dark ? waGreen : waGreenDeep,
        errorContainer: const Color(0x2DEA0038),
        onErrorContainer: danger,
      ),
      scaffoldBackgroundColor: bg,
      textTheme: _textTheme(fg, fgSec),
      splashFactory: InkRipple.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: dark ? const Color(0xFF1F2C34) : Colors.white,
        foregroundColor: fg,
        elevation: 0,
        scrolledUnderElevation: 0.4,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
            fontSize: 20.5, fontWeight: FontWeight.w600, color: fg),
        shape: dark
            ? Border(bottom: BorderSide(color: Colors.black.withOpacity(0.25), width: 0.5))
            : Border(bottom: BorderSide(color: waDivider, width: 1)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: fill,
        hintStyle: TextStyle(color: fgSec.withOpacity(0.85)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: waTeal, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: danger, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: danger, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: waTeal,
          foregroundColor: Colors.white,
          disabledBackgroundColor: fill,
          disabledForegroundColor: fgSec,
          minimumSize: const Size.fromHeight(50),
          elevation: 0,
          textStyle: const TextStyle(
              fontSize: 15.5, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: waTeal,
          minimumSize: const Size.fromHeight(50),
          side: const BorderSide(color: waTeal, width: 1.2),
          textStyle: const TextStyle(
              fontSize: 15.5, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: surface,
          foregroundColor: fg,
          elevation: 0,
          side: BorderSide(color: borderColor, width: 1),
          textStyle: const TextStyle(
              fontSize: 15.5, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: waTeal,
          textStyle: const TextStyle(
              fontSize: 14.5, fontWeight: FontWeight.w600),
        ),
      ),
      iconTheme: IconThemeData(color: fg, size: 24),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: dark ? const Color(0xFF1F2C34) : Colors.white,
        indicatorColor: Colors.transparent,
        elevation: 0,
        height: 64,
        labelTextStyle: WidgetStatePropertyAll(TextStyle(
            fontSize: 11.5, fontWeight: FontWeight.w500, color: fg)),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? waTeal : fgSec,
            size: 26)),
        surfaceTintColor: Colors.transparent,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: dark ? waTeal : waGreen,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        elevation: 3,
        highlightElevation: 6,
      ),
      dividerTheme: DividerThemeData(
          color: dark ? waDividerDark : waDivider, thickness: 1, space: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        titleTextStyle: TextStyle(
            fontSize: 18, fontWeight: FontWeight.w600, color: fg),
        contentTextStyle: TextStyle(
            fontSize: 14.5, color: fgSec, height: 1.45),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? waInputDark : waTextLight,
        contentTextStyle: const TextStyle(
            fontSize: 13.5, color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: fgSec,
        titleTextStyle: TextStyle(
            fontSize: 15.5, fontWeight: FontWeight.w500, color: fg),
        subtitleTextStyle: TextStyle(
            fontSize: 13, color: fgSec),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: fill,
        side: BorderSide.none,
        labelStyle: TextStyle(
            fontSize: 12.5, fontWeight: FontWeight.w500, color: fg),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
          color: waTeal, linearTrackColor: fill),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Colors.white : fgSec),
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? waTeal : (dark ? waInputDark : waSearchLight)),
        trackOutlineColor: WidgetStatePropertyAll(
            dark ? Colors.transparent : waSearchLight),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: fg,
        unselectedLabelColor: fgSec,
        labelStyle: const TextStyle(
            fontSize: 13.5, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(
            fontSize: 13.5, fontWeight: FontWeight.w500),
        indicatorColor: waTeal,
        dividerColor: borderColor,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: dark ? const Color(0xFF233138) : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: dark ? const Color(0xFF233138) : Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: TextStyle(fontSize: 14.5, color: fg),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
            color: dark ? waInputDark : waTextLight,
            borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontSize: 12, color: Colors.white),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: waTeal,
        selectionColor: waTeal.withOpacity(0.25),
      ),
    );
  }

  static ThemeData light() => _base(Brightness.light);
  static ThemeData dark() => _base(Brightness.dark);

  /// Warna avatar inisial deterministik (palet WA).
  static Color roleColor(String role) {
    switch (role) {
      case 'owner':
        return waRed;
      case 'svip':
        return waTealDeep;
      case 'vip':
        return waTeal;
      default:
        return waSearchLight;
    }
  }
}
