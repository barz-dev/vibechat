/// Unit test VibeChat — model parsing, formatting, logika lokal.
import 'package:flutter_test/flutter_test.dart';

import 'package:vibechat/models/models.dart';
import 'package:vibechat/widgets/common.dart' show timeAgo, clockOf;

void main() {
  group('Message', () {
    test('parse dari JSON lengkap', () {
      final m = Message.fromJson({
        'id': 'm1',
        'senderId': 'u1',
        'kind': 'image',
        'text': 'lihat',
        'mediaId': 'm_media1',
        'mime': 'image/jpeg',
        'size': 123456,
        'senderName': 'Budi',
        'createdAt': 1700000000000,
        'replyTo': {'id': 'm0', 'senderName': 'Ani', 'preview': 'halo'},
        'forwarded': true,
      });
      expect(m.id, 'm1');
      expect(m.isMedia, isTrue);
      expect(m.replyTo?['senderName'], 'Ani');
      expect(m.forwarded, isTrue);
    });

    test('pesan deletedForAll dianggap teks', () {
      final m = Message.fromJson({'id': 'x', 'senderId': 'u', 'kind': 'deleted',
          'deletedForAll': true, 'createdAt': 1});
      expect(m.isMedia, isFalse);
      expect(m.deletedForAll, isTrue);
    });
  });

  group('Chat', () {
    test('parse dm + unread', () {
      final c = Chat.fromJson({
        'id': 'dm_a_b', 'type': 'dm',
        'members': ['a', 'b'],
        'memberInfo': {'a': {'id': 'a', 'name': 'A'}, 'b': {'id': 'b', 'name': 'B'}},
        'lastMsg': {'kind': 'text', 'text': 'hai', 'senderId': 'b', 'at': 5},
        'lastMsgAt': 5, 'unread': 3, 'readAt': {},
      });
      expect(c.isGroup, isFalse);
      expect(c.members, ['a', 'b']);
      expect(c.unread, 3);
    });
  });

  group('StatusItem', () {
    test('expired check 24 jam', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final fresh = StatusItem.fromJson({'id': 'i1', 'owner': 'u', 'kind': 'text',
          'text': 'halo', 'createdAt': now, 'expiresAt': now + 3600 * 1000});
      final old = StatusItem.fromJson({'id': 'i2', 'owner': 'u', 'kind': 'text',
          'text': 'lama', 'createdAt': now - 25 * 3600 * 1000,
          'expiresAt': now - 3600 * 1000});
      expect(fresh.isExpired, isFalse);
      expect(old.isExpired, isTrue);
    });
  });

  group('ChannelPost', () {
    test('like state', () {
      final p = ChannelPost.fromJson({'id': 'p1', 'kind': 'text', 'text': 'post',
        'likes': {'u1': 'U1'}, 'likesCount': 1, 'likedByMe': true, 'createdAt': 1});
      expect(p.likedByMe, isTrue);
      expect(p.likesCount, 1);
    });
  });

  group('Formatting', () {
    test('clockOf format HH:MM', () {
      final ms = DateTime(2026, 1, 1, 9, 5).millisecondsSinceEpoch;
      expect(clockOf(ms), '09:05');
    });
    test('timeAgo baru saja / menit', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      expect(timeAgo(now), 'baru saja');
      expect(timeAgo(now - 5 * 60 * 1000), '5 mnt');
    });
  });
}
