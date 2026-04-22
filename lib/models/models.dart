import 'dart:convert';

enum PeerStatus { connected, discovered, disconnected }

enum MessageType { broadcast, direct }

class Peer {
  final String id;
  final String name;
  final String address;
  final PeerStatus status;
  final int rssi;
  final int hopCount;
  final DateTime lastSeen;

  const Peer({
    required this.id,
    required this.name,
    required this.address,
    this.status = PeerStatus.discovered,
    this.rssi = 0,
    this.hopCount = 1,
    required this.lastSeen,
  });

  Peer copyWith({
    String? id,
    String? name,
    String? address,
    PeerStatus? status,
    int? rssi,
    int? hopCount,
    DateTime? lastSeen,
  }) =>
      Peer(
        id: id ?? this.id,
        name: name ?? this.name,
        address: address ?? this.address,
        status: status ?? this.status,
        rssi: rssi ?? this.rssi,
        hopCount: hopCount ?? this.hopCount,
        lastSeen: lastSeen ?? this.lastSeen,
      );
}

class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String? recipientId; // null = broadcast
  final String content;
  final DateTime timestamp;
  final MessageType type;
  final bool isOwn;
  final int hops;

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    this.recipientId,
    required this.content,
    required this.timestamp,
    this.isOwn = false,
    this.hops = 0,
  }) : type = recipientId == null ? MessageType.broadcast : MessageType.direct;

  Map<String, dynamic> toJson() => {
        'id': id,
        'senderId': senderId,
        'senderName': senderName,
        'recipientId': recipientId ?? '',
        'content': content,
        'timestamp': timestamp.millisecondsSinceEpoch,
        'hops': hops,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json, {bool isOwn = false}) {
    final rid = (json['recipientId'] as String?)?.isEmpty == true
        ? null
        : json['recipientId'] as String?;
    return ChatMessage(
      id: json['id'] as String,
      senderId: json['senderId'] as String,
      senderName: json['senderName'] as String,
      recipientId: rid,
      content: json['content'] as String,
      timestamp: DateTime.fromMillisecondsSinceEpoch(json['timestamp'] as int),
      isOwn: isOwn,
      hops: (json['hops'] as int?) ?? 0,
    );
  }

  String toJsonString() => jsonEncode(toJson());

  ChatMessage withHopIncrement() => ChatMessage(
        id: id,
        senderId: senderId,
        senderName: senderName,
        recipientId: recipientId,
        content: content,
        timestamp: timestamp,
        isOwn: false,
        hops: hops + 1,
      );
}
