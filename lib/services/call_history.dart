/// Riwayat panggilan lokal (seperti riwayat Panggilan WA) — disimpan di
/// SharedPreferences per device. Dicatat dari HomeShell (incoming) dan
/// CallScreen (outgoing/hasil).
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class CallEntry {
  CallEntry({
    required this.uid,
    required this.name,
    required this.video,
    required this.outgoing,
    required this.missed,
    required this.at,
  });
  final String uid;
  final String name;
  final bool video;
  final bool outgoing;
  final bool missed;
  final int at;

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'name': name,
        'video': video,
        'outgoing': outgoing,
        'missed': missed,
        'at': at,
      };

  factory CallEntry.fromJson(Map<String, dynamic> j) => CallEntry(
        uid: (j['uid'] ?? '') as String,
        name: (j['name'] ?? '') as String,
        video: (j['video'] ?? false) as bool,
        outgoing: (j['outgoing'] ?? false) as bool,
        missed: (j['missed'] ?? false) as bool,
        at: (j['at'] ?? 0) as int,
      );
}

class CallHistory {
  CallHistory._();
  static final CallHistory instance = CallHistory._();

  static const _key = 'vibechat_call_history';
  List<CallEntry>? _cache;

  Future<List<CallEntry>> load() async {
    if (_cache != null) return _cache!;
    try {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_key) ?? '[]';
      final list = (jsonDecode(raw) as List<dynamic>)
          .map((e) => CallEntry.fromJson(e as Map<String, dynamic>))
          .toList();
      list.sort((a, b) => b.at.compareTo(a.at));
      _cache = list;
      return list;
    } catch (_) {
      _cache = [];
      return _cache!;
    }
  }

  Future<void> add(CallEntry e) async {
    final list = await load();
    list.insert(0, e);
    if (list.length > 100) list.removeRange(100, list.length);
    _cache = list;
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString(_key, jsonEncode(list.map((x) => x.toJson()).toList()));
    } catch (_) {}
  }

  Future<void> clear() async {
    _cache = [];
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.remove(_key);
    } catch (_) {}
  }
}
