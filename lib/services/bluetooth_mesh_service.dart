import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/models.dart';

// ============================================================================
// MeshChat - Pure Dart Implementation (No Native Code Required)
//
// Strategy: Use flutter_blue_plus to scan/connect to OTHER devices'
// already-running apps, establishing mutual connections.
// ============================================================================

const _kServiceUuid    = '12345678-1234-1234-1234-123456789abc';
const _kMsgCharUuid    = '12345678-1234-1234-1234-123456789abd';
const _kIdentCharUuid  = '12345678-1234-1234-1234-123456789abe';

const _kMaxHops        = 5;
const _kMaxSeenIds     = 500;
const _kScanPeriod     = 15;
const _kScanPause      = 3;

class BluetoothMeshService extends ChangeNotifier {
  // ── Observable State ───────────────────────────────────────────────────
  final List<Peer> peers = [];
  final List<ChatMessage> messages = [];
  bool isScanning = false;
  bool isAdvertising = false;
  bool permissionRequired = false;
  String debugLog = '';

  // ── Identity ───────────────────────────────────────────────────────────
  late String nodeId;
  late String fingerprint;
  String deviceName = '';

  // ── Private State ──────────────────────────────────────────────────────
  final Set<String> _seenMessageIds = <String>{};
  final Map<String, Peer> _peersMap = {};
  final Map<String, BluetoothDevice> _connectedDevices = {};
  final Map<String, BluetoothCharacteristic> _writeChars = {};
  final List<StreamSubscription> _subscriptions = [];

  Timer? _scanTimer;
  Timer? _broadcastTimer;
  bool _isDisposed = false;

  // Queue of pending messages to broadcast
  final List<Map<String, dynamic>> _broadcastQueue = [];

  // ── Initialization ─────────────────────────────────────────────────────
  Future<void> init() async {
    _log('╔════════════════════════════════════════╗');
    _log('║   MeshChat - Pure Dart Edition         ║');
    _log('╚════════════════════════════════════════╝');

    final prefs = await SharedPreferences.getInstance();

    // Generate and persist identity
    nodeId = prefs.getString('nodeId') ?? const Uuid().v4();
    await prefs.setString('nodeId', nodeId);

    // Fingerprint = first 12 chars of nodeId (short verifiable identity)
    fingerprint = nodeId.substring(0, 12);

    // Human-readable device name
    deviceName = prefs.getString('deviceName') ??
        '${Platform.isIOS ? "iPhone" : "Android"}-${nodeId.substring(0, 4)}';

    _log('📱 Device: $deviceName');
    _log('🔑 Fingerprint: $fingerprint');
    _log('');

    // Monitor Bluetooth state
    _subscriptions.add(FlutterBluePlus.adapterState.listen((state) {
      if (state == BluetoothAdapterState.on) {
        _log('🔵 Bluetooth ON - Starting services');
        _startServices();
      } else {
        _log('⭕ Bluetooth OFF - Stopping services');
        _stopServices();
      }
    }));

    final currentState = await FlutterBluePlus.adapterState.first;
    if (currentState == BluetoothAdapterState.on) {
      _startServices();
    }

    notifyListeners();
  }

  void grantPermissions() {
    permissionRequired = false;
    notifyListeners();
    init();
  }

  Future<void> setDeviceName(String name) async {
    if (name.trim().isEmpty) return;
    deviceName = name.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('deviceName', deviceName);
    notifyListeners();
  }

  // ── Service Lifecycle ──────────────────────────────────────────────────
  void _startServices() {
    if (_isDisposed) return;
    _log('▶️  Starting BLE services...');
    _beginScanCycle();
    _startBroadcastCycle();
    isAdvertising = true;
    notifyListeners();
  }

  void _stopServices() {
    _log('⏹️  Stopping services...');
    _scanTimer?.cancel();
    _broadcastTimer?.cancel();
    for (final device in _connectedDevices.values) {
      try { device.disconnect().catchError((_) {}); } catch (_) {}
    }
    _connectedDevices.clear();
    _writeChars.clear();
  }

  // ══════════════════════════════════════════════════════════════════════════
  // PHASE 1: SCANNING FOR NEARBY DEVICES
  // ══════════════════════════════════════════════════════════════════════════

  void _beginScanCycle() {
    if (_isDisposed) return;
    _scanTimer?.cancel();
    _doScan();
  }

  Future<void> _doScan() async {
    if (_isDisposed) return;

    isScanning = true;
    notifyListeners();
    _log('🔍 Scanning for peers...');

    try {
      final sub = FlutterBluePlus.onScanResults.listen((results) {
        for (final r in results) {
          final addr = r.device.remoteId.str;
          final rssi = r.rssi;
          final advName = r.device.advName;

          // Skip our own advertisements (avoid connecting to self)
          if (advName == deviceName) {
            continue;
          }

          if (!_peersMap.containsKey(addr)) {
            _log('👤 Found peer: ${addr.substring(0, 12)}... (RSSI: $rssi)');
            _peersMap[addr] = Peer(
              id: addr,
              name: advName.isEmpty
                  ? 'Device-${addr.substring(addr.length - 5)}'
                  : advName,
              address: addr,
              status: PeerStatus.discovered,
              rssi: rssi,
              lastSeen: DateTime.now(),
            );
            _updatePeersFlow();

            // Attempt connection
            _connectToPeer(r.device);
          } else {
            // Update RSSI
            _peersMap[addr] = _peersMap[addr]!.copyWith(rssi: rssi);
          }
        }
      });

      await FlutterBluePlus.startScan(
        timeout: Duration(seconds: _kScanPeriod),
      );

      await Future.delayed(Duration(seconds: _kScanPeriod));
      await FlutterBluePlus.stopScan();
      sub.cancel();

      _log('✓ Scan phase complete');
    } catch (e) {
      _log('✗ Scan error: $e');
    }

    isScanning = false;
    notifyListeners();

    // Schedule next scan cycle
    if (!_isDisposed) {
      _scanTimer = Timer(Duration(seconds: _kScanPause), _doScan);
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // PHASE 2: CONNECTING TO DISCOVERED PEERS
  // ══════════════════════════════════════════════════════════════════════════

  Future<void> _connectToPeer(BluetoothDevice device) async {
    final addr = device.remoteId.str;

    // Skip if already connected
    if (_connectedDevices.containsKey(addr)) {
      return;
    }

    try {
      _connectedDevices[addr] = device;

      // Watch connection state changes
      _subscriptions.add(device.connectionState.listen((state) {
        _log('📶 ${addr.substring(0, 12)}: ${state.name}');

        if (state == BluetoothConnectionState.disconnected) {
          _peersMap[addr] = _peersMap[addr]!.copyWith(status: PeerStatus.disconnected);
          _updatePeersFlow();
          _connectedDevices.remove(addr);
          _writeChars.remove(addr);
        } else if (state == BluetoothConnectionState.connected) {
          _peersMap[addr] = _peersMap[addr]!.copyWith(status: PeerStatus.connected);
          _updatePeersFlow();
        }
      }));

      // Establish BLE connection
      _log('🔗 Connecting to ${addr.substring(0, 12)}...');
      await device.connect(timeout: const Duration(seconds: 5), autoConnect: false);
      _log('✓ Connected to ${addr.substring(0, 12)}');

      // Wait for connection to stabilize
      await Future.delayed(const Duration(milliseconds: 500));

      // Discover GATT services
      final services = await device.discoverServices();
      _log('📡 Discovered ${services.length} services on ${addr.substring(0, 12)}');

      // Find our MeshChat service
      final meshService = services.firstWhereOrNull(
            (s) => s.serviceUuid == Guid(_kServiceUuid),
      );

      if (meshService == null) {
        // This device doesn't have our service yet (it's still starting up)
        // Don't disconnect - we'll stay connected and wait for it
        _log('⏳ ${addr.substring(0, 12)}: Service not ready yet, staying connected...');
        return;
      }

      _log('✓ Found MeshChat service on ${addr.substring(0, 12)}');

      // Find message characteristic
      final msgChar = meshService.characteristics.firstWhereOrNull(
            (c) => c.characteristicUuid == Guid(_kMsgCharUuid),
      );

      if (msgChar == null) {
        _log('✗ Message characteristic not found on ${addr.substring(0, 12)}');
        return;
      }

      // Store for writing
      if (msgChar.properties.write || msgChar.properties.writeWithoutResponse) {
        _writeChars[addr] = msgChar;
        _log('✓ Can write to ${addr.substring(0, 12)}');
      }

      // Subscribe to notifications (receive messages from this peer)
      if (msgChar.properties.notify || msgChar.properties.indicate) {
        try {
          await msgChar.setNotifyValue(true);
          _log('✓ Subscribed to ${addr.substring(0, 12)}');

          // Listen for incoming messages
          _subscriptions.add(msgChar.onValueReceived.listen(
                (value) {
              _processIncomingMessage(addr, value);
            },
            onError: (e) {
              _log('✗ Notification error from ${addr.substring(0, 12)}: $e');
            },
          ));
        } catch (e) {
          _log('✗ Failed to subscribe to ${addr.substring(0, 12)}: $e');
        }
      }

      // Update peer status
      _peersMap[addr] = _peersMap[addr]!.copyWith(status: PeerStatus.connected);
      _updatePeersFlow();

    } catch (e) {
      _log('✗ Connection failed for ${addr.substring(0, 12)}: $e');
      _connectedDevices.remove(addr);
      _peersMap[addr] = _peersMap[addr]!.copyWith(status: PeerStatus.disconnected);
      _updatePeersFlow();
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // PHASE 3: BROADCASTING MESSAGES
  // ══════════════════════════════════════════════════════════════════════════

  void _startBroadcastCycle() {
    if (_isDisposed) return;
    _broadcastTimer?.cancel();
    _doBroadcast();
  }

  Future<void> _doBroadcast() async {
    if (_isDisposed) return;

    // If we have queued messages, broadcast them
    if (_broadcastQueue.isNotEmpty && _writeChars.isNotEmpty) {
      final packet = _broadcastQueue.removeAt(0);
      final bytes = utf8.encode(jsonEncode(packet));

      _log('📤 Broadcasting: "${packet['content']?.toString().substring(0, 20) ?? "packet"}"');

      // Send to all connected peers
      for (final char in _writeChars.values) {
        _sendBytes(char, bytes);
      }
    }

    // Schedule next broadcast check
    _broadcastTimer = Timer(const Duration(milliseconds: 500), _doBroadcast);
  }

  Future<void> _sendBytes(BluetoothCharacteristic char, List<int> bytes) async {
    try {
      await char.write(bytes, withoutResponse: !char.properties.write);
    } catch (e) {
      _log('✗ Write error: $e');
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // PHASE 4: SENDING USER MESSAGES
  // ══════════════════════════════════════════════════════════════════════════

  void sendMessage(String content, {String? recipientId}) {
    if (content.trim().isEmpty) return;

    // Create ChatMessage (application layer)
    final msg = ChatMessage(
      id: const Uuid().v4(),
      senderId: nodeId,
      senderName: deviceName,
      recipientId: recipientId,
      content: content,
      timestamp: DateTime.now(),
      isOwn: true,
    );

    // Add to local chat
    _addMessage(msg);
    _markSeen(msg.id);

    // Create BitchatPacket (session layer with TTL & routing)
    final packet = {
      'id': msg.id,
      'sender': fingerprint,
      'recipient': recipientId ?? 'broadcast',
      'content': msg.toJsonString(),
      'ttl': _kMaxHops,
      'ts': DateTime.now().millisecondsSinceEpoch,
    };

    // Queue for broadcast
    _broadcastQueue.add(packet);
    _log('📝 Queued message: "${content.substring(0, 20)}"');
  }

  // ══════════════════════════════════════════════════════════════════════════
  // PHASE 5: RECEIVING & ROUTING MESSAGES
  // ══════════════════════════════════════════════════════════════════════════

  void _processIncomingMessage(String fromAddr, List<int> bytes) {
    try {
      final json = utf8.decode(bytes);
      final packet = jsonDecode(json) as Map<String, dynamic>;

      final messageId = packet['id'] as String? ?? '';
      final ttl = (packet['ttl'] as int?) ?? 0;
      final recipient = packet['recipient'] as String? ?? '';
      final sender = packet['sender'] as String? ?? '';

      // ─ LOOP PREVENTION: Check Bloom filter ─────────────────────────────
      if (_seenMessageIds.contains(messageId)) {
        _log('🔄 Dropped duplicate: ${messageId.substring(0, 8)}');
        return;
      }
      _markSeen(messageId);

      // ─ RECIPIENT CHECK: Is this message for us? ───────────────────────
      final isForUs = recipient == 'broadcast' || recipient == fingerprint;

      if (isForUs) {
        // Deliver to application layer
        try {
          final contentJson = packet['content'] as String;
          final msgData = jsonDecode(contentJson) as Map<String, dynamic>;
          final msg = ChatMessage.fromJson(msgData, isOwn: false);
          _addMessage(msg);
          _log('📨 Received from $sender: "${msg.content.substring(0, 20)}"');
        } catch (e) {
          _log('✗ Failed to parse message: $e');
        }
      } else {
        _log('🚫 Message for $recipient, skipping');
      }

      // ─ MESH RELAY: Forward if TTL > 0 ─────────────────────────────────
      if (ttl > 0) {
        packet['ttl'] = ttl - 1;
        _broadcastQueue.add(packet);
        _log('🔀 Queued relay (TTL: $ttl → ${ttl - 1})');
      }

    } catch (e) {
      _log('✗ Message processing error: $e');
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // HELPERS
  // ══════════════════════════════════════════════════════════════════════════

  void _addMessage(ChatMessage msg) {
    messages.add(msg);
    if (messages.length > 300) messages.removeAt(0);
    notifyListeners();
  }

  void _markSeen(String id) {
    if (_seenMessageIds.length >= _kMaxSeenIds) {
      _seenMessageIds.remove(_seenMessageIds.first);
    }
    _seenMessageIds.add(id);
  }

  void _updatePeersFlow() {
    peers.clear();
    peers.addAll(_peersMap.values);
    notifyListeners();
  }

  void _log(String msg) {
    final ts = DateTime.now().toString().split('.')[1].substring(0, 3);
    final line = '[$ts] $msg';
    final allLines = debugLog.split('\n').where((s) => s.isNotEmpty).toList();
    if (allLines.length > 50) allLines.removeAt(0);
    debugLog = (allLines + [line]).join('\n');
    debugPrint('[MeshChat] $msg');
  }

  @override
  void dispose() {
    _isDisposed = true;
    _scanTimer?.cancel();
    _broadcastTimer?.cancel();
    _stopServices();
    for (final sub in _subscriptions) {
      try { sub.cancel(); } catch (_) {}
    }
    super.dispose();
  }
}