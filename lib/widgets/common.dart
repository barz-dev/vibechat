/// Widget umum VibeChat — NEOBRUTALISM (ref rcht.zip).
/// Komponen: NeuCard, NeuButton (hard shadow + efek ditekan), NeuBadge,
/// SectionLabel, EmptyState, ErrorBox, VAvatar, showSnack.
import 'dart:convert';

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Kartu neobrutalism: putih/krem, border 2px, hard shadow offset.
class NeuCard extends StatelessWidget {
  const NeuCard({
    super.key,
    required this.child,
    this.color,
    this.borderColor,
    this.padding = const EdgeInsets.all(14),
    this.radius = 12,
    this.shadowOff = 4,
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
    final bc = borderColor ?? (dark ? AppTheme.dBorder : AppTheme.ink);
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: bc, width: 2),
        boxShadow: [
          BoxShadow(
            color: dark ? Colors.black : bc,
            offset: Offset(shadowOff, shadowOff),
            blurRadius: 0,
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Tombol neobrutalism: hard shadow, saat ditekan bergeser + shadow mengecil
/// (meniru .btn:active di rcht.zip).
class NeuButton extends StatefulWidget {
  const NeuButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = NeuVariant.primary,
    this.expand = true,
    this.height = 52,
    this.fontSize = 14,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final NeuVariant variant;
  final bool expand;
  final double height;
  final double fontSize;

  @override
  State<NeuButton> createState() => _NeuButtonState();
}

class _NeuButtonState extends State<NeuButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bc = dark ? AppTheme.dBorder : AppTheme.ink;
    Color bg;
    Color fg;
    switch (widget.variant) {
      case NeuVariant.primary:
        bg = AppTheme.accent;
        fg = AppTheme.ink;
        break;
      case NeuVariant.dark:
        bg = AppTheme.ink;
        fg = Colors.white;
        break;
      case NeuVariant.danger:
        bg = AppTheme.dangerSoft;
        fg = Colors.white;
        break;
      case NeuVariant.plain:
        bg = dark ? AppTheme.dSurface : Colors.white;
        fg = dark ? AppTheme.dCream : AppTheme.ink;
        break;
      case NeuVariant.success:
        bg = AppTheme.success;
        fg = Colors.white;
        break;
    }
    final disabled = widget.onPressed == null;
    if (disabled) {
      bg = dark ? AppTheme.dSurface : AppTheme.creamSoft;
      fg = (dark ? AppTheme.dCream : AppTheme.ink).withOpacity(0.4);
    }
    final off = _pressed ? 1.0 : 3.0;
    final translate = _pressed ? 2.0 : 0.0;

    Widget content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[
          Icon(widget.icon, size: widget.fontSize + 5, color: fg),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(widget.label,
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontFamily: AppTheme.fontMono,
                  fontSize: widget.fontSize,
                  fontWeight: FontWeight.w600,
                  color: fg))),
      ],
    );

    return Opacity(
      opacity: disabled ? 0.75 : 1,
      child: Transform.translate(
        offset: Offset(translate, translate),
        child: GestureDetector(
          onTapDown: disabled ? null : (_) => setState(() => _pressed = true),
          onTapCancel: disabled ? null : () => setState(() => _pressed = false),
          onTapUp: disabled ? null : (_) => setState(() => _pressed = false),
          onTap: widget.onPressed,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 90),
            height: widget.height,
            width: widget.expand ? double.infinity : null,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: bc, width: 2),
              boxShadow: [
                BoxShadow(
                    color: bc, offset: Offset(off, off), blurRadius: 0),
              ],
            ),
            child: Center(child: content),
          ),
        ),
      ),
    );
  }
}

enum NeuVariant { primary, dark, danger, plain, success }

/// Chip/tag neobrutalism ala .tag di rcht (border, radius 20, font mono).
class NeuBadge extends StatelessWidget {
  const NeuBadge({super.key, required this.label, this.bg, this.fg, this.icon});
  final String label;
  final Color? bg;
  final Color? fg;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bc = dark ? AppTheme.dBorder : AppTheme.ink;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg ?? (dark ? AppTheme.dSurface : Colors.white),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: bc, width: 2),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Icon(icon, size: 13, color: fg ?? (dark ? AppTheme.dCream : AppTheme.ink)),
          const SizedBox(width: 5),
        ],
        Text(label,
            style: TextStyle(
                fontFamily: AppTheme.fontMono,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: fg ?? (dark ? AppTheme.dCream : AppTheme.ink))),
      ]),
    );
  }
}

/// Label seksi gaya DM Mono uppercase ala .hero-label.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fg = color ??
        (Theme.of(context).brightness == Brightness.dark
            ? AppTheme.dCream.withOpacity(0.6)
            : AppTheme.ink.withOpacity(0.55));
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text.toUpperCase(),
          style: TextStyle(
              fontFamily: AppTheme.fontMono,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.1,
              color: fg)),
    );
  }
}

/// Avatar lingkaran: gambar base64 atau inisial berwarna (dengan border tegas).
class VAvatar extends StatelessWidget {
  const VAvatar({super.key, this.base64, this.name, this.size = 48});
  final String? base64;
  final String? name;
  final double size;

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
          ),
        );
      } catch (_) {
        inner = _initial(context);
      }
    } else {
      inner = _initial(context);
    }
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
            color: Theme.of(context).brightness == Brightness.dark
                ? AppTheme.dBorder
                : AppTheme.ink,
            width: size >= 48 ? 2 : 1.6),
      ),
      child: inner,
    );
  }

  Widget _initial(BuildContext context) {
    final letter = (name ?? '?').isNotEmpty ? (name ?? '?')[0].toUpperCase() : '?';
    return CircleAvatar(
      radius: (size - 3) / 2,
      backgroundColor: AppTheme.accent,
      child: Text(letter,
          style: TextStyle(
              color: AppTheme.ink, fontSize: size * 0.4,
              fontFamily: AppTheme.fontBody, fontWeight: FontWeight.w700)),
    );
  }
}

/// Empty state neobrutalism: panel dashed + kotak ikon kuning hard-shadow.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.subtitle});
  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = dark ? AppTheme.dCream : AppTheme.ink;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76, height: 76,
              decoration: BoxDecoration(
                color: AppTheme.accent,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: dark ? AppTheme.dBorder : AppTheme.ink, width: 2),
                boxShadow: [
                  BoxShadow(
                      color: dark ? Colors.black : AppTheme.ink,
                      offset: const Offset(3, 3), blurRadius: 0),
                ],
              ),
              child: Icon(icon, size: 36, color: AppTheme.ink),
            ),
            const SizedBox(height: 18),
            Text(title,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: AppTheme.fontBody,
                    fontSize: 17, fontWeight: FontWeight.w700, color: fg)),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: AppTheme.fontBody,
                      color: fg.withOpacity(0.55), fontSize: 13, height: 1.45)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Kotak error neobrutalism (merah, border tegas).
class ErrorBox extends StatelessWidget {
  const ErrorBox({super.key, this.message});
  final String? message;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bc = dark ? AppTheme.dBorder : AppTheme.ink;
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.dangerSoft.withOpacity(0.16),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: bc, width: 2),
        boxShadow: [
          BoxShadow(
              color: AppTheme.danger, offset: const Offset(3, 3), blurRadius: 0),
        ],
      ),
      child: Row(children: [
        const Icon(Icons.error_outline, color: AppTheme.danger),
        const SizedBox(width: 10),
        Expanded(child: Text(message ?? 'Terjadi kesalahan',
            style: TextStyle(
                color: dark ? AppTheme.dCream : AppTheme.ink,
                fontFamily: AppTheme.fontBody, fontSize: 13))),
      ]),
    );
  }
}

/// Ikon dalam kotak warna (menu item gaya neobrutalism).
class IconBox extends StatelessWidget {
  const IconBox({super.key, required this.icon, this.bg, this.size = 40});
  final IconData icon;
  final Color? bg;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bc = dark ? AppTheme.dBorder : AppTheme.ink;
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        color: bg ?? AppTheme.accent,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: bc, width: 2),
      ),
      child: Icon(icon, size: size * 0.52, color: AppTheme.ink),
    );
  }
}

/// Indikator loading neobrutalism: kotak kuning + spinner.
class NeuLoading extends StatelessWidget {
  const NeuLoading({super.key, this.label});
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 64, height: 64,
          decoration: BoxDecoration(
            color: AppTheme.accent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.dBorder
                    : AppTheme.ink, width: 2),
            boxShadow: [
              BoxShadow(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.black
                      : AppTheme.ink,
                  offset: const Offset(3, 3), blurRadius: 0),
            ],
          ),
          child: const Padding(
            padding: EdgeInsets.all(14),
            child: CircularProgressIndicator(color: AppTheme.ink, strokeWidth: 3),
          ),
        ),
        if (label != null) ...[
          const SizedBox(height: 14),
          Text(label!,
              style: TextStyle(
                  fontFamily: AppTheme.fontMono, fontSize: 12.5,
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ],
      ]),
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
  if (diff.inDays < 1) return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  if (diff.inDays < 7) return '${diff.inDays} hari';
  return '${d.day}/${d.month}/${d.year}';
}

String clockOf(int ms) {
  if (ms <= 0) return '';
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

/// SnackBar neobrutalism: border + hard shadow + font mono.
void showSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Row(children: [
      Icon(error ? Icons.warning_amber_rounded : Icons.check_circle_outline,
          size: 18,
          color: error ? AppTheme.dangerSoft : AppTheme.accent),
      const SizedBox(width: 10),
      Expanded(child: Text(message)),
    ]),
    backgroundColor: Theme.of(context).brightness == Brightness.dark
        ? AppTheme.dSurface
        : AppTheme.ink,
    behavior: SnackBarBehavior.floating,
    elevation: 0,
    duration: const Duration(seconds: 3),
  ));
}
