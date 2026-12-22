/// Widget umum VibeChat — DESIGN SYSTEM "CARTOON" (Neo-Brutalism).
/// Komponen: NeuCard, NeuButton (primary biru / cta kuning / danger / plain),
/// NeuBadge, SectionLabel, EmptyState, ErrorBox, VAvatar, WAListTile, showSnack.
/// Ciri Cartoon: border navy 1.5px + hard shadow 0_3px_0 (tanpa blur),
/// pill rounded-full, font extra-bold. API tetap sama dengan versi lama
/// supaya seluruh layar otomatis ikut gaya Cartoon.
import 'dart:convert';

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Kartu Cartoon: surface putih + border navy 1.5px + hard shadow offset.
class NeuCard extends StatelessWidget {
  const NeuCard({
    super.key,
    required this.child,
    this.color,
    this.borderColor,
    this.padding = const EdgeInsets.all(14),
    this.radius = 16,
    this.shadowOff = 3,
    this.margin,
  });
  final Widget child;
  final Color? color;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double shadowOff;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bg = color ?? (dark ? AppTheme.dSurface : Colors.white);
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
            color: borderColor ?? (dark ? AppTheme.dBorder : AppTheme.cartoonBorder),
            width: 1.5),
        boxShadow: dark ? AppTheme.shadowDark(off: shadowOff) : AppTheme.shadowLight(off: shadowOff),
      ),
      child: child,
    );
  }
}

/// Tombol pill Cartoon dengan border navy + hard shadow 0_3px_0.
/// Varian:
///  - primary : biru solid, teks putih  (tombol nav "Masuk")
///  - cta     : KUNING solid, teks navy (CTA utama "Daftar")
///  - dark    : navy solid, teks putih
///  - danger  : merah solid, teks putih
///  - plain   : putih, teks biru, border navy
///  - success : biru solid (sama primary)
class NeuButton extends StatelessWidget {
  const NeuButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = NeuVariant.primary,
    this.expand = true,
    this.height = 50,
    this.fontSize = 14.5,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final NeuVariant variant;
  final bool expand;
  final double height;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    Color bg;
    Color fg;
    switch (variant) {
      case NeuVariant.primary:
      case NeuVariant.success:
        bg = AppTheme.cartoonBlue;
        fg = Colors.white;
        break;
      case NeuVariant.cta:
        bg = AppTheme.cartoonYellow;
        fg = AppTheme.cartoonNavyText;
        break;
      case NeuVariant.dark:
        bg = dark ? AppTheme.cartoonSky : AppTheme.cartoonNavyText;
        fg = dark ? AppTheme.cartoonNavyText : Colors.white;
        break;
      case NeuVariant.danger:
        bg = AppTheme.cartoonRed;
        fg = Colors.white;
        break;
      case NeuVariant.plain:
        bg = dark ? AppTheme.dSurface : Colors.white;
        fg = dark ? AppTheme.cartoonSky : AppTheme.cartoonBlue;
        break;
    }
    final disabled = onPressed == null;
    if (disabled) {
      bg = dark ? AppTheme.waInputDark : AppTheme.waSearchLight;
      fg = dark ? AppTheme.waTextSecDark : AppTheme.waTextSecLight;
    }
    return Opacity(
      opacity: disabled ? 0.75 : 1,
      child: SizedBox(
        height: height,
        width: expand ? double.infinity : null,
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                    color: disabled
                        ? Colors.transparent
                        : (dark ? AppTheme.dBorder : AppTheme.cartoonBorder),
                    width: 1.5),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: fontSize + 5, color: fg),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(label,
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontFamily: AppTheme.fontBody,
                            fontSize: fontSize,
                            fontWeight: FontWeight.w800,
                            color: fg)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum NeuVariant { primary, dark, danger, plain, success, cta }

/// Chip/tag Cartoon: pill dengan border navy tipis.
class NeuBadge extends StatelessWidget {
  const NeuBadge({super.key, required this.label, this.bg, this.fg, this.icon});
  final String label;
  final Color? bg;
  final Color? fg;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg ?? (dark ? AppTheme.waChipSelDark : AppTheme.waGreenSoft),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
            color: dark ? AppTheme.dBorder : AppTheme.cartoonBorder, width: 1.2),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Icon(icon, size: 13, color: fg ?? (dark ? AppTheme.cartoonSky : AppTheme.cartoonNavyText)),
          const SizedBox(width: 5),
        ],
        Text(label,
            style: TextStyle(
                fontFamily: AppTheme.fontBody,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: fg ?? (dark ? AppTheme.cartoonSky : AppTheme.cartoonNavyText))),
      ]),
    );
  }
}

/// Label seksi gaya WA (teks sekunder kecil).
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fgSec = color ??
        (Theme.of(context).brightness == Brightness.dark
            ? AppTheme.waTextSecDark
            : AppTheme.waTextSecLight);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text,
          style: TextStyle(
              fontFamily: AppTheme.fontBody,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: fgSec)),
    );
  }
}

/// Avatar lingkaran: gambar base64 atau inisial berwarna + ring navy Cartoon.
class VAvatar extends StatelessWidget {
  const VAvatar({super.key, this.base64, this.name, this.size = 48});
  final String? base64;
  final String? name;
  final double size;

  static const _palette = [
    Color(0xFF106BC6), Color(0xFF3D9BE9), Color(0xFF7C66DC),
    Color(0xFFFFC233), Color(0xFFE5484D), Color(0xFF13406C),
    Color(0xFF2FA36B), Color(0xFFDE7BA8),
  ];

  Color _colorFor(String key) {
    var h = 0;
    for (final c in key.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return _palette[h % _palette.length];
  }

  @override
  Widget build(BuildContext context) {
    Widget inner;
    if (base64 != null && base64!.isNotEmpty) {
      try {
        final clean = base64!.contains(',') ? base64!.split(',').last : base64!;
        inner = ClipOval(
          child: Image.memory(
            const Base64Decoder().convert(clean),
            width: size, height: size, fit: BoxFit.cover,
            gaplessPlayback: true,
          ),
        );
      } catch (_) {
        inner = _initial(context);
      }
    } else {
      inner = _initial(context);
    }
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppTheme.cartoonBorder, width: 1.5),
        ),
        position: DecorationPosition.foreground,
        child: inner,
      ),
    );
  }

  Widget _initial(BuildContext context) {
    final letter = (name ?? '?').isNotEmpty ? (name ?? '?')[0].toUpperCase() : '?';
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: _colorFor(name ?? '?'),
      child: Text(letter,
          style: TextStyle(
              fontFamily: AppTheme.fontBody,
              color: Colors.white,
              fontSize: size * 0.42,
              fontWeight: FontWeight.w800)),
    );
  }
}

/// Empty state Cartoon: kartu ber-border + ikon + CTA opsional.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fgSec = dark ? AppTheme.waTextSecDark : AppTheme.waTextSecLight;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: dark ? AppTheme.dSurface : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                    color: dark ? AppTheme.dBorder : AppTheme.cartoonBorder,
                    width: 1.5),
                boxShadow: dark
                    ? AppTheme.shadowDark(off: 3)
                    : AppTheme.shadowLight(off: 3),
              ),
              child: Icon(icon, size: 42,
                  color: dark ? AppTheme.cartoonSky : AppTheme.cartoonBlue),
            ),
            const SizedBox(height: 18),
            Text(title,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: AppTheme.fontBody,
                    fontSize: 16.5, fontWeight: FontWeight.w800,
                    color: dark ? AppTheme.dCream : AppTheme.ink)),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: AppTheme.fontBody,
                      color: fgSec, fontSize: 13.5, height: 1.5)),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              NeuButton(
                label: actionLabel!,
                onPressed: onAction,
                variant: NeuVariant.cta,
                expand: false,
                height: 44,
                icon: Icons.add_rounded,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Kotak error Cartoon (merah lembut + border merah).
class ErrorBox extends StatelessWidget {
  const ErrorBox({super.key, this.message});
  final String? message;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cartoonRed.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.cartoonRed, width: 1.5),
      ),
      child: Row(children: [
        const Icon(Icons.error_outline, color: AppTheme.cartoonRed, size: 22),
        const SizedBox(width: 10),
        Expanded(child: Text(message ?? 'Terjadi kesalahan',
            style: TextStyle(
                fontFamily: AppTheme.fontBody,
                color: dark ? AppTheme.dCream : AppTheme.ink,
                fontSize: 13.5))),
      ]),
    );
  }
}

/// Ikon dalam lingkaran berwarna + border navy (menu item gaya WA).
class IconBox extends StatelessWidget {
  const IconBox({super.key, required this.icon, this.bg, this.size = 40});
  final IconData icon;
  final Color? bg;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        color: bg ?? (dark ? AppTheme.dSurface : Colors.white),
        shape: BoxShape.circle,
        border: Border.all(
            color: dark ? AppTheme.dBorder : AppTheme.cartoonBorder, width: 1.5),
      ),
      child: Icon(icon, size: size * 0.5,
          color: bg != null
              ? Colors.white
              : (dark ? AppTheme.cartoonSky : AppTheme.cartoonBlue)),
    );
  }
}

/// Indikator loading sederhana.
class NeuLoading extends StatelessWidget {
  const NeuLoading({super.key, this.label});
  final String? label;

  @override
  Widget build(BuildContext context) {
    final fgSec = Theme.of(context).brightness == Brightness.dark
        ? AppTheme.waTextSecDark
        : AppTheme.waTextSecLight;
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(
          width: 30, height: 30,
          child: CircularProgressIndicator(strokeWidth: 2.6, color: AppTheme.cartoonBlue),
        ),
        if (label != null) ...[
          const SizedBox(height: 14),
          Text(label!, style: TextStyle(
              fontFamily: AppTheme.fontBody, fontSize: 12.5, color: fgSec)),
        ],
      ]),
    );
  }
}

/// Baris list gaya WhatsApp: padding ringan, avatar 49.
class WAListTile extends StatelessWidget {
  const WAListTile({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.onLongPress,
  });
  final Widget leading;
  final Widget title;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 1),
      leading: leading,
      title: DefaultTextStyle.merge(
        style: const TextStyle(
            fontFamily: AppTheme.fontBody,
            fontSize: 16, fontWeight: FontWeight.w700),
        child: title,
      ),
      subtitle: subtitle != null
          ? DefaultTextStyle.merge(
              style: TextStyle(
                  fontFamily: AppTheme.fontBody,
                  fontSize: 13.5,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppTheme.waTextSecDark
                      : AppTheme.waTextSecLight),
              child: subtitle!)
          : null,
      trailing: trailing,
      onTap: onTap,
      onLongPress: onLongPress,
    );
  }
}

String timeAgo(int ms) {
  if (ms <= 0) return '';
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  final now = DateTime.now();
  final diff = now.difference(d);
  if (diff.inMinutes < 1) return 'baru saja';
  if (diff.inHours < 1) return '${diff.inMinutes} mnt';
  final today = DateTime(now.year, now.month, now.day);
  final that = DateTime(d.year, d.month, d.day);
  if (that == today) {
    return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
  if (that == today.subtract(const Duration(days: 1))) return 'kemarin';
  if (diff.inDays < 7) return '${diff.inDays} hari';
  return '${d.day}/${d.month}/${d.year}';
}

String clockOf(int ms) {
  if (ms <= 0) return '';
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

/// SnackBar Cartoon: navy solid + border + hard shadow.
void showSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Row(children: [
      Icon(error ? Icons.warning_amber_rounded : Icons.check_circle_outline,
          size: 18,
          color: error ? Colors.redAccent.shade100 : AppTheme.cartoonYellow),
      const SizedBox(width: 10),
      Expanded(child: Text(message,
          style: const TextStyle(fontFamily: AppTheme.fontBody))),
    ]),
    backgroundColor: Theme.of(context).brightness == Brightness.dark
        ? AppTheme.waInputDark
        : AppTheme.cartoonNavyText,
    behavior: SnackBarBehavior.floating,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: AppTheme.cartoonBorder, width: 1.5),
    ),
    duration: const Duration(seconds: 3),
  ));
}
