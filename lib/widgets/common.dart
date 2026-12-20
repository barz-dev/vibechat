/// Widget umum VibeChat.
import 'dart:convert';

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Avatar lingkaran: gambar base64 atau inisial berwarna.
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
        inner = _initial();
      }
    } else {
      inner = _initial();
    }
    return SizedBox(width: size, height: size, child: inner);
  }

  Widget _initial() {
    final letter = (name ?? '?').isNotEmpty ? (name ?? '?')[0].toUpperCase() : '?';
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: AppTheme.brand.withOpacity(0.15),
      child: Text(letter,
          style: TextStyle(
              color: AppTheme.brand, fontSize: size * 0.42,
              fontWeight: FontWeight.w600)),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.subtitle});
  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 72, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
          ],
        ],
      ),
    );
  }
}

class ErrorBox extends StatelessWidget {
  const ErrorBox({super.key, this.message});
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(children: [
        const Icon(Icons.error_outline, color: Colors.red),
        const SizedBox(width: 10),
        Expanded(child: Text(message ?? 'Terjadi kesalahan',
            style: const TextStyle(color: Colors.red, fontSize: 13))),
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

void showSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(message),
    backgroundColor: error ? Colors.red : null,
    behavior: SnackBarBehavior.floating,
  ));
}
