/// Widget umum VibeChat — gaya UI WHATSAPP.
/// Komponen: NeuCard, NeuButton (varian hijau/merah/plane), NeuBadge,
/// SectionLabel, EmptyState, ErrorBox, VAvatar, WAListTile, showSnack.
/// API tetap sama dengan versi lama supaya seluruh layar otomatis ikut gaya WA.
import 'dart:convert';

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Kartu gaya WA: surface polos, sudut membulat, shadow lembut.
class NeuCard extends StatelessWidget {
  const NeuCard({
    super.key,
    required this.child,
    this.color,
    this.borderColor,
    this.padding = const EdgeInsets.all(14),
    this.radius = 14,
    this.shadowOff = 0,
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
        border: borderColor != null ? Border.all(color: borderColor!, width: 1) : null,
        boxShadow: AppTheme.shadowDark(off: 1),
      ),
      child: child,
    );
  }
}

/// Tombol gaya WA: pill hijau teal (primary), merah (danger), dsb.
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
    Color bg;
    Color fg;
    switch (variant) {
      case NeuVariant.primary:
        bg = AppTheme.waTeal;
        fg = Colors.white;
        break;
      case NeuVariant.dark:
        bg = Theme.of(context).brightness == Brightness.dark
            ? AppTheme.waInputDark
            : AppTheme.waTextLight;
        fg = Theme.of(context).brightness == Brightness.dark
            ? AppTheme.dCream
            : Colors.white;
        break;
      case NeuVariant.danger:
        bg = AppTheme.waRed;
        fg = Colors.white;
        break;
      case NeuVariant.plain:
        bg = Theme.of(context).brightness == Brightness.dark
            ? AppTheme.waInputDark
            : AppTheme.waSearchLight;
        fg = Theme.of(context).brightness == Brightness.dark
            ? AppTheme.waGreen
            : AppTheme.waTeal;
        break;
      case NeuVariant.success:
        bg = AppTheme.waTeal;
        fg = Colors.white;
        break;
    }
    final disabled = onPressed == null;
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (disabled) {
      bg = dark ? AppTheme.waInputDark : AppTheme.waSearchLight;
      fg = dark ? AppTheme.waTextSecDark : AppTheme.waTextSecLight;
    }
    return SizedBox(
      height: height,
      width: expand ? double.infinity : null,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(height / 2.4),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18),
        ),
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
                      fontSize: fontSize,
                      fontWeight: FontWeight.w600,
                      color: fg)),
            ),
          ],
        ),
      ),
    );
  }
}

enum NeuVariant { primary, dark, danger, plain, success }

/// Chip/tag gaya WA (pill kecil tanpa border).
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
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Icon(icon, size: 13, color: fg ?? (dark ? AppTheme.waGreen : AppTheme.waGreenDeep)),
          const SizedBox(width: 5),
        ],
        Text(label,
            style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: fg ?? (dark ? AppTheme.waGreen : AppTheme.waGreenDeep))),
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
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: fgSec)),
    );
  }
}

/// Avatar lingkaran: gambar base64 atau inisial berwarna (tanpa border).
class VAvatar extends StatelessWidget {
  const VAvatar({super.key, this.base64, this.name, this.size = 48});
  final String? base64;
  final String? name;
  final double size;

  static const _palette = [
    Color(0xFF00A884), Color(0xFF53BDEB), Color(0xFF7C66DC),
    Color(0xFFF5A623), Color(0xFFEF6C6C), Color(0xFF3B8AB8),
    Color(0xFF607D8B), Color(0xFFDE7BA8),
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
    return SizedBox(width: size, height: size, child: inner);
  }

  Widget _initial(BuildContext context) {
    final letter = (name ?? '?').isNotEmpty ? (name ?? '?')[0].toUpperCase() : '?';
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: _colorFor(name ?? '?'),
      child: Text(letter,
          style: TextStyle(
              color: Colors.white,
              fontSize: size * 0.42,
              fontWeight: FontWeight.w500)),
    );
  }
}

/// Empty state gaya WA: ikon besar abu + teks tengah.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.subtitle});
  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fgSec = dark ? AppTheme.waTextSecDark : AppTheme.waTextSecLight;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 74, color: fgSec.withOpacity(0.6)),
            const SizedBox(height: 18),
            Text(title,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 16.5, fontWeight: FontWeight.w600,
                    color: dark ? AppTheme.dCream : AppTheme.ink)),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: fgSec, fontSize: 13.5, height: 1.5)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Kotak error gaya WA (merah lembut, tanpa border tebal).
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
        color: AppTheme.waRed.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [
        const Icon(Icons.error_outline, color: AppTheme.waRed, size: 22),
        const SizedBox(width: 10),
        Expanded(child: Text(message ?? 'Terjadi kesalahan',
            style: TextStyle(
                color: dark ? AppTheme.dCream : AppTheme.ink,
                fontSize: 13.5))),
      ]),
    );
  }
}

/// Ikon dalam lingkaran berwarna (menu item gaya WA).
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
        color: bg ?? (dark ? AppTheme.waInputDark : AppTheme.waSearchLight),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: size * 0.5,
          color: bg != null ? Colors.white : (dark ? AppTheme.waGreen : AppTheme.waTeal)),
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
          child: CircularProgressIndicator(strokeWidth: 2.6, color: AppTheme.waTeal),
        ),
        if (label != null) ...[
          const SizedBox(height: 14),
          Text(label!, style: TextStyle(fontSize: 12.5, color: fgSec)),
        ],
      ]),
    );
  }
}

/// Baris list gaya WhatsApp: tanpa padding sisi atas-bawah berlebih, avatar 49.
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
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        child: title,
      ),
      subtitle: subtitle != null
          ? DefaultTextStyle.merge(
              style: TextStyle(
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

/// SnackBar gaya WA: gelap polos, sudut membulat.
void showSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Row(children: [
      Icon(error ? Icons.warning_amber_rounded : Icons.check_circle_outline,
          size: 18,
          color: error ? Colors.redAccent.shade100 : AppTheme.waGreen),
      const SizedBox(width: 10),
      Expanded(child: Text(message)),
    ]),
    backgroundColor: Theme.of(context).brightness == Brightness.dark
        ? AppTheme.waInputDark
        : AppTheme.waTextLight,
    behavior: SnackBarBehavior.floating,
    elevation: 2,
    duration: const Duration(seconds: 3),
  ));
}
