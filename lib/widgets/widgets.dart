import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

// ── Status dot ────────────────────────────────────────────────────────────
class StatusDot extends StatelessWidget {
  final PeerStatus status;
  final double size;
  const StatusDot({super.key, required this.status, this.size = 8});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      PeerStatus.connected    => kPrimary,
      PeerStatus.discovered   => kTertiary,
      PeerStatus.disconnected => kOnSurfaceDim,
    };
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

// ── Peer card ─────────────────────────────────────────────────────────────
class PeerCard extends StatelessWidget {
  final Peer peer;
  final VoidCallback onTap;
  const PeerCard({super.key, required this.peer, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isConn = peer.status == PeerStatus.connected;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            // Avatar circle
            Container(
              width: 42, height: 42,
              decoration: BoxDecoration(
                color: isConn ? kPrimary.withOpacity(0.14) : kOnSurfaceDim.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                peer.name.isNotEmpty ? peer.name[0].toUpperCase() : '?',
                style: TextStyle(
                  color: isConn ? kPrimary : kOnSurfaceDim,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Name + address
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(peer.name, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  '${peer.address.length > 17 ? peer.address.substring(0, 17) : peer.address}'
                  ' · ${peer.hopCount} hop${peer.hopCount != 1 ? "s" : ""}',
                  style: Theme.of(context).textTheme.labelSmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ]),
            ),
            // RSSI + status
            Column(children: [
              StatusDot(status: peer.status),
              const SizedBox(height: 4),
              Text(
                '${peer.rssi} dBm',
                style: const TextStyle(color: kOnSurfaceDim, fontSize: 9),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

// ── Message bubble ────────────────────────────────────────────────────────
class MessageBubble extends StatelessWidget {
  final ChatMessage msg;
  const MessageBubble({super.key, required this.msg});

  @override
  Widget build(BuildContext context) {
    final isBroadcast = msg.type == MessageType.broadcast;
    final isOwn = msg.isOwn;
    final timeStr = DateFormat('HH:mm').format(msg.timestamp);

    return Align(
      alignment: isOwn ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        child: Column(
          crossAxisAlignment: isOwn ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (!isOwn) ...[
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 3),
                child: Text(
                  msg.senderName,
                  style: TextStyle(
                    color: isBroadcast ? kTertiary : kSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            // Bubble
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              decoration: BoxDecoration(
                color: isOwn
                    ? kPrimary.withOpacity(0.92)
                    : isBroadcast
                        ? kSurfaceMid
                        : kSecondary.withOpacity(0.14),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isOwn ? 16 : 4),
                  bottomRight: Radius.circular(isOwn ? 4 : 16),
                ),
                border: !isOwn && !isBroadcast
                    ? Border.all(color: kSecondary.withOpacity(0.35))
                    : null,
              ),
              child: Text(
                msg.content,
                style: TextStyle(
                  color: isOwn ? kNeutralBg : kOnSurface,
                  fontSize: 14,
                ),
              ),
            ),
            // Timestamp + meta
            Padding(
              padding: const EdgeInsets.only(top: 3, left: 4, right: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (msg.hops > 0) ...[
                    const Icon(Icons.device_hub, size: 10, color: kOnSurfaceDim),
                    const SizedBox(width: 2),
                    Text(
                      '${msg.hops} hop${msg.hops != 1 ? "s" : ""}',
                      style: const TextStyle(color: kOnSurfaceDim, fontSize: 9),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Text(timeStr, style: const TextStyle(color: kOnSurfaceDim, fontSize: 9)),
                  if (isBroadcast) ...[
                    const SizedBox(width: 4),
                    Text(
                      '· broadcast',
                      style: TextStyle(color: kTertiary.withOpacity(0.8), fontSize: 9),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Network status bar ────────────────────────────────────────────────────
class NetworkStatusBar extends StatelessWidget {
  final int peersOnline;
  final bool isScanning;
  final bool isAdvertising;
  const NetworkStatusBar({
    super.key,
    required this.peersOnline,
    required this.isScanning,
    required this.isAdvertising,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: kSurfaceMid,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      child: Row(children: [
        Icon(
          isScanning ? Icons.bluetooth_searching : Icons.bluetooth,
          color: isAdvertising ? kPrimary : kOnSurfaceDim,
          size: 15,
        ),
        const SizedBox(width: 6),
        Text(
          '$peersOnline peer${peersOnline != 1 ? "s" : ""} in range',
          style: TextStyle(
            color: peersOnline > 0 ? kPrimary : kOnSurfaceDim,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const Spacer(),
        if (isScanning)
          SizedBox(
            width: 60,
            height: 2,
            child: LinearProgressIndicator(
              backgroundColor: kSurfaceDark,
              color: kPrimary,
            ),
          ),
        if (isAdvertising) ...[
          const SizedBox(width: 8),
          const Text('● Visible', style: TextStyle(color: kPrimary, fontSize: 10)),
        ],
      ]),
    );
  }
}

// ── Section label ─────────────────────────────────────────────────────────
class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 4, top: 8, bottom: 4),
        child: Text(text,
            style: const TextStyle(
                color: kPrimary, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.5)),
      );
}
