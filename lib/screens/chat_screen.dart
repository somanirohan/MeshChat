import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/bluetooth_mesh_service.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class ChatScreen extends StatefulWidget {
  final Peer? selectedPeer; // null = broadcast channel
  const ChatScreen({super.key, this.selectedPeer});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final _scroll     = ScrollController();
  final _focusNode  = FocusNode();

  bool get _isBroadcast => widget.selectedPeer == null;

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _send(BluetoothMeshService svc) {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    if (_isBroadcast) {
      svc.sendMessage(text);
    } else {
      svc.sendMessage(text, recipientId: widget.selectedPeer!.id);
    }
    _controller.clear();
    _focusNode.requestFocus();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  void _scrollToBottom() {
    if (_scroll.hasClients) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  List<ChatMessage> _filteredMessages(BluetoothMeshService svc) {
    if (_isBroadcast) {
      return svc.messages.where((m) => m.type == MessageType.broadcast).toList();
    }
    final peerId = widget.selectedPeer!.id;
    return svc.messages.where((m) {
      return (m.senderId == peerId && m.recipientId == svc.nodeId) ||
          (m.senderId == svc.nodeId && m.recipientId == peerId);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BluetoothMeshService>(builder: (ctx, svc, _) {
      final msgs         = _filteredMessages(svc);
      final connCount    = svc.peers.where((p) => p.status == PeerStatus.connected).length;

      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

      return Scaffold(
        appBar: AppBar(
          leading: widget.selectedPeer != null
              ? IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.of(context).pop(),
                )
              : null,
          title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_isBroadcast ? '# broadcast' : widget.selectedPeer!.name,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            Text(
              _isBroadcast
                  ? '$connCount connected'
                  : widget.selectedPeer!.address,
              style: const TextStyle(color: kOnSurfaceDim, fontSize: 11),
            ),
          ]),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Icon(
                _isBroadcast ? Icons.campaign : Icons.person,
                color: _isBroadcast ? kTertiary : kSecondary,
                size: 22,
              ),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(30),
            child: NetworkStatusBar(
              peersOnline: connCount,
              isScanning: svc.isScanning,
              isAdvertising: svc.isAdvertising,
            ),
          ),
        ),
        body: Column(children: [
          // Messages
          Expanded(
            child: msgs.isEmpty
                ? _EmptyHint(isBroadcast: _isBroadcast)
                : ListView.separated(
                    controller: _scroll,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    itemCount: msgs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (_, i) => MessageBubble(msg: msgs[i]),
                  ),
          ),
          // Input bar
          _InputBar(
            controller: _controller,
            focusNode: _focusNode,
            isBroadcast: _isBroadcast,
            onSend: () => _send(svc),
          ),
        ]),
      );
    });
  }
}

class _InputBar extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isBroadcast;
  final VoidCallback onSend;
  const _InputBar({
    required this.controller,
    required this.focusNode,
    required this.isBroadcast,
    required this.onSend,
  });

  @override
  State<_InputBar> createState() => _InputBarState();
}

class _InputBarState extends State<_InputBar> {
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(() {
      final has = widget.controller.text.trim().isNotEmpty;
      if (has != _hasText) setState(() => _hasText = has);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: kSurfaceDark,
      padding: EdgeInsets.only(
        left: 12, right: 12, top: 8,
        bottom: MediaQuery.of(context).viewInsets.bottom + 8,
      ),
      child: Row(children: [
        Expanded(
          child: TextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            maxLines: 4,
            minLines: 1,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => widget.onSend(),
            style: const TextStyle(color: kOnSurface, fontSize: 14),
            decoration: InputDecoration(
              hintText: widget.isBroadcast
                  ? 'Broadcast to network…'
                  : 'Send direct message…',
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: widget.onSend,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 46, height: 46,
            decoration: BoxDecoration(
              color: _hasText ? kPrimary : kSurfaceMid,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              widget.isBroadcast ? Icons.campaign : Icons.send_rounded,
              color: _hasText ? kNeutralBg : kOnSurfaceDim,
              size: 22,
            ),
          ),
        ),
      ]),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  final bool isBroadcast;
  const _EmptyHint({required this.isBroadcast});

  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(
            isBroadcast ? Icons.campaign_outlined : Icons.chat_bubble_outline,
            color: kOnSurfaceDim, size: 52,
          ),
          const SizedBox(height: 12),
          Text(
            isBroadcast ? 'No broadcasts yet' : 'No messages yet',
            style: const TextStyle(color: kOnSurface, fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            isBroadcast
                ? 'Be the first to broadcast to the mesh'
                : 'Start a private conversation',
            style: const TextStyle(color: kOnSurfaceDim, fontSize: 13),
          ),
        ]),
      );
}
