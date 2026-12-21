/// Model data VibeChat (plain Dart, tanpa codegen).
library models;

class AppUser {
  AppUser({
    required this.id,
    required this.username,
    this.email = '',
    this.name = '',
    this.about = '',
    this.avatar = '',
    this.role = 'user',
    this.emailVerified = false,
    this.business,
  });

  final String id;
  final String username;
  final String email;
  String name;
  String about;
  String avatar; // base64 kecil (thumbnail)
  String role;
  bool emailVerified;

  /// Profil bisnis (bila akun bisnis disetujui owner):
  /// {businessName, category, logo, address, hours, email, website, description}
  Map<String, dynamic>? business;

  bool get isBusiness => business != null && business!['businessName'] != null;

  String get displayName =>
      isBusiness && (business!['businessName'] as String?)?.isNotEmpty == true
          ? business!['businessName'] as String
          : (name.isNotEmpty ? name : username);

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: (j['id'] ?? '') as String,
        username: (j['username'] ?? '') as String,
        email: (j['email'] ?? '') as String,
        name: (j['name'] ?? '') as String,
        about: (j['about'] ?? '') as String,
        avatar: (j['avatar'] ?? '') as String,
        role: (j['role'] ?? 'user') as String,
        emailVerified: (j['emailVerified'] ?? false) as bool,
        business: j['business'] is Map<String, dynamic>
            ? j['business'] as Map<String, dynamic>
            : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'email': email,
        'name': name,
        'about': about,
        'avatar': avatar,
        'role': role,
        'emailVerified': emailVerified,
        if (business != null) 'business': business,
      };
}

class Chat {
  Chat({
    required this.id,
    required this.type,
    required this.members,
    this.memberInfo = const {},
    this.name = '',
    this.avatar = '',
    this.createdBy = '',
    this.createdAt = 0,
    this.lastMsg,
    this.lastMsgAt = 0,
    this.unread = 0,
    this.readAt = 0,
  });

  final String id;
  final String type; // 'dm' | 'group'
  final List<String> members;
  final Map<String, dynamic> memberInfo; // uid -> {id,username,name,avatar}
  final String name;
  final String avatar;
  final String createdBy;
  final int createdAt;
  final Map<String, dynamic>? lastMsg;
  final int lastMsgAt;
  final int unread;
  final int readAt;

  bool get isGroup => type == 'group';

  factory Chat.fromJson(Map<String, dynamic> j) => Chat(
        id: (j['id'] ?? '') as String,
        type: (j['type'] ?? 'dm') as String,
        members: ((j['members'] as List<dynamic>?) ?? [])
            .map((e) => e as String)
            .toList(),
        memberInfo: (j['memberInfo'] as Map<String, dynamic>?) ?? {},
        name: (j['name'] ?? '') as String,
        avatar: (j['avatar'] ?? '') as String,
        createdBy: (j['createdBy'] ?? '') as String,
        createdAt: (j['createdAt'] ?? 0) as int,
        lastMsg: j['lastMsg'] as Map<String, dynamic>?,
        lastMsgAt: (j['lastMsgAt'] ?? 0) as int,
        unread: j['unread'] is int ? j['unread'] as int : 0,
        readAt: j['readAt'] is int ? j['readAt'] as int : 0,
      );
}

class Message {
  Message({
    required this.id,
    required this.senderId,
    required this.kind,
    this.text = '',
    this.mediaId = '',
    this.mime = '',
    this.size = 0,
    this.name = '',
    this.duration = 0,
    this.senderName = '',
    this.createdAt = 0,
    this.replyTo,
    this.forwarded = false,
    this.deletedForAll = false,
    this.starred = false,
    this.pending = false,
    this.failed = false,
  });

  final String id;
  final String senderId;
  final String kind; // text|image|voice|video|file|system|deleted
  final String text;
  final String mediaId;
  final String mime;
  final int size;
  final String name;
  final int duration; // detik (voice)
  final String senderName;
  final int createdAt;
  final Map<String, dynamic>? replyTo;
  final bool forwarded;
  final bool deletedForAll;
  bool starred;
  bool pending;
  bool failed;

  bool get isMedia =>
      ['image', 'voice', 'video', 'file'].contains(kind);

  factory Message.fromJson(Map<String, dynamic> j) => Message(
        id: (j['id'] ?? '') as String,
        senderId: (j['senderId'] ?? '') as String,
        kind: (j['kind'] ?? 'text') as String,
        text: (j['text'] ?? '') as String,
        mediaId: (j['mediaId'] ?? '') as String,
        mime: (j['mime'] ?? '') as String,
        size: (j['size'] ?? 0) as int,
        name: (j['name'] ?? '') as String,
        duration: (j['duration'] ?? 0) as int,
        senderName: (j['senderName'] ?? '') as String,
        createdAt: (j['createdAt'] ?? 0) as int,
        replyTo: j['replyTo'] as Map<String, dynamic>?,
        forwarded: (j['forwarded'] ?? false) as bool,
        deletedForAll: (j['deletedForAll'] ?? false) as bool,
        starred: (j['starred'] ?? false) as bool,
      );
}

class StatusItem {
  StatusItem({
    required this.id,
    required this.owner,
    required this.ownerName,
    required this.kind,
    this.text = '',
    this.mediaId = '',
    this.mime = '',
    this.bg = '',
    this.createdAt = 0,
    this.expiresAt = 0,
  });

  final String id;
  final String owner;
  final String ownerName;
  final String kind; // text|image|video
  final String text;
  final String mediaId;
  final String mime;
  final String bg;
  final int createdAt;
  final int expiresAt;

  bool get isExpired =>
      expiresAt > 0 && DateTime.now().millisecondsSinceEpoch > expiresAt;

  factory StatusItem.fromJson(Map<String, dynamic> j) => StatusItem(
        id: (j['id'] ?? '') as String,
        owner: (j['owner'] ?? '') as String,
        ownerName: (j['ownerName'] ?? '') as String,
        kind: (j['kind'] ?? 'text') as String,
        text: (j['text'] ?? '') as String,
        mediaId: (j['mediaId'] ?? '') as String,
        mime: (j['mime'] ?? '') as String,
        bg: (j['bg'] ?? '') as String,
        createdAt: (j['createdAt'] ?? 0) as int,
        expiresAt: (j['expiresAt'] ?? 0) as int,
      );
}

class StatusUser {
  StatusUser({
    required this.uid,
    required this.name,
    this.username = '',
    this.avatar = '',
    this.items = const [],
    this.isMine = false,
  });

  final String uid;
  final String name;
  final String username;
  final String avatar;
  final List<StatusItem> items;
  final bool isMine;

  factory StatusUser.fromJson(Map<String, dynamic> j) => StatusUser(
        uid: (j['uid'] ?? '') as String,
        name: (j['name'] ?? '') as String,
        username: (j['username'] ?? '') as String,
        avatar: (j['avatar'] ?? '') as String,
        items: ((j['items'] as List<dynamic>?) ?? [])
            .map((e) => StatusItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        isMine: (j['isMine'] ?? false) as bool,
      );
}

class Channel {
  Channel({
    required this.id,
    required this.name,
    this.handle = '',
    this.desc = '',
    this.avatar = '',
    this.ownerUid = '',
    this.ownerName = '',
    this.createdAt = 0,
    this.followersCount = 0,
    this.isOwner = false,
    this.isFollowing = false,
  });

  final String id;
  final String name;
  final String handle;
  final String desc;
  final String avatar;
  final String ownerUid;
  final String ownerName;
  final int createdAt;
  final int followersCount;
  final bool isOwner;
  final bool isFollowing;

  factory Channel.fromJson(Map<String, dynamic> j) => Channel(
        id: (j['id'] ?? '') as String,
        name: (j['name'] ?? '') as String,
        handle: (j['handle'] ?? '') as String,
        desc: (j['desc'] ?? '') as String,
        avatar: (j['avatar'] ?? '') as String,
        ownerUid: (j['ownerUid'] ?? '') as String,
        ownerName: (j['ownerName'] ?? '') as String,
        createdAt: (j['createdAt'] ?? 0) as int,
        followersCount: (j['followersCount'] ?? 0) as int,
        isOwner: (j['isOwner'] ?? false) as bool,
        isFollowing: (j['isFollowing'] ?? false) as bool,
      );
}

class ChannelPost {
  ChannelPost({
    required this.id,
    required this.kind,
    this.text = '',
    this.mediaId = '',
    this.mime = '',
    this.size = 0,
    this.name = '',
    this.authorUid = '',
    this.authorName = '',
    this.createdAt = 0,
    this.likesCount = 0,
    this.likedByMe = false,
  });

  final String id;
  final String kind;
  final String text;
  final String mediaId;
  final String mime;
  final int size;
  final String name;
  final String authorUid;
  final String authorName;
  final int createdAt;
  final int likesCount;
  final bool likedByMe;

  factory ChannelPost.fromJson(Map<String, dynamic> j) => ChannelPost(
        id: (j['id'] ?? '') as String,
        kind: (j['kind'] ?? 'text') as String,
        text: (j['text'] ?? '') as String,
        mediaId: (j['mediaId'] ?? '') as String,
        mime: (j['mime'] ?? '') as String,
        size: (j['size'] ?? 0) as int,
        name: (j['name'] ?? '') as String,
        authorUid: (j['authorUid'] ?? '') as String,
        authorName: (j['authorName'] ?? '') as String,
        createdAt: (j['createdAt'] ?? 0) as int,
        likesCount: (j['likesCount'] ?? 0) as int,
        likedByMe: (j['likedByMe'] ?? false) as bool,
      );
}

class CallInfo {
  CallInfo({
    required this.callId,
    required this.type,
    this.chatId = '',
    this.chatName = '',
    required this.participants,
    this.caller = '',
    this.callerName = '',
    this.state = 'ringing',
    this.acceptedBy = const [],
  });

  final String callId;
  final String type; // audio|video
  final String chatId;
  final String chatName;
  final List<String> participants;
  final String caller;
  final String callerName;
  final String state; // ringing|active|ended|declined
  final List<String> acceptedBy;

  bool get isVideo => type == 'video';

  factory CallInfo.fromJson(Map<String, dynamic> j) => CallInfo(
        callId: (j['callId'] ?? j['_id'] ?? '') as String,
        type: (j['type'] ?? 'audio') as String,
        chatId: (j['chatId'] ?? '') as String,
        chatName: (j['chatName'] ?? '') as String,
        participants: ((j['participants'] as List<dynamic>?) ?? [])
            .map((e) => e as String)
            .toList(),
        caller: (j['caller'] ?? '') as String,
        callerName: (j['callerName'] ?? '') as String,
        state: (j['state'] ?? 'ringing') as String,
        acceptedBy: ((j['acceptedBy'] as List<dynamic>?) ?? [])
            .map((e) => e as String)
            .toList(),
      );
}

class MediaMeta {
  MediaMeta({
    required this.id,
    required this.kind,
    required this.mime,
    required this.size,
    required this.chunkCount,
    this.name = '',
    this.duration = 0,
    this.owner = '',
  });

  final String id;
  final String kind;
  final String mime;
  final int size;
  final int chunkCount;
  final String name;
  final int duration;
  final String owner;

  factory MediaMeta.fromJson(Map<String, dynamic> j) => MediaMeta(
        id: (j['id'] ?? '') as String,
        kind: (j['kind'] ?? 'file') as String,
        mime: (j['mime'] ?? '') as String,
        size: (j['size'] ?? 0) as int,
        chunkCount: (j['chunkCount'] ?? 1) as int,
        name: (j['name'] ?? '') as String,
        duration: (j['duration'] ?? 0) as int,
        owner: (j['owner'] ?? '') as String,
      );
}
