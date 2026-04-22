import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/bluetooth_mesh_service.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import 'chat_screen.dart';

class PeersScreen extends StatelessWidget {
  const PeersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<BluetoothMeshService>(builder: (ctx, svc, _) {
      final connected    = svc.peers.where((p) => p.status == PeerStatus.connected).toList();
      final discovered   = svc.peers.where((p) => p.status == PeerStatus.discovered).toList();
      final disconnected = svc.peers.where((p) => p.status == PeerStatus.disconnected).toList();
      final allEmpty     = svc.peers.isEmpty;

      return Scaffold(
        appBar: AppBar(
          title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Network', style: TextStyle(fontWeight: FontWeight.bold)),
            Text(
              '${svc.peers.length} device${svc.peers.length != 1 ? "s" : ""} found',
              style: const TextStyle(color: kOnSurfaceDim, fontSize: 11),
            ),
          ]),
          actions: [
            IconButton(
              icon: Icon(Icons.refresh, color: svc.isScanning ? kPrimary : kOnSurfaceDim),
              onPressed: () => svc.init(),
              tooltip: 'Re-scan',
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(30),
            child: NetworkStatusBar(
              peersOnline: connected.length,
              isScanning: svc.isScanning,
              isAdvertising: svc.isAdvertising,
            ),
          ),
        ),
        body: allEmpty
            ? _EmptyState(isScanning: svc.isScanning, onScan: () => svc.init())
            : ListView(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                children: [
                  if (connected.isNotEmpty) ...[
                    SectionLabel('Connected (${connected.length})'),
                    ...connected.map((p) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: PeerCard(peer: p, onTap: () => _openDM(context, p)),
                        )),
                  ],
                  if (discovered.isNotEmpty) ...[
                    SectionLabel('In Range (${discovered.length})'),
                    ...discovered.map((p) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: PeerCard(peer: p, onTap: () => _openDM(context, p)),
                        )),
                  ],
                  if (disconnected.isNotEmpty) ...[
                    SectionLabel('Previously Seen (${disconnected.length})'),
                    ...disconnected.map((p) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: PeerCard(peer: p, onTap: () => _openDM(context, p)),
                        )),
                  ],
                ],
              ),
      );
    });
  }

  void _openDM(BuildContext context, Peer peer) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ChatScreen(selectedPeer: peer),
    ));
  }
}

class _EmptyState extends StatelessWidget {
  final bool isScanning;
  final VoidCallback onScan;
  const _EmptyState({required this.isScanning, required this.onScan});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (isScanning) ...[
              const SizedBox(
                width: 52, height: 52,
                child: CircularProgressIndicator(color: kPrimary, strokeWidth: 2.5),
              ),
              const SizedBox(height: 16),
              const Text('Scanning for peers…', style: TextStyle(color: kOnSurfaceDim)),
            ] else ...[
              const Icon(Icons.bluetooth_disabled, color: kOnSurfaceDim, size: 58),
              const SizedBox(height: 14),
              const Text('No devices found',
                  style: TextStyle(color: kOnSurface, fontSize: 17, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text(
                'Make sure other MeshChat devices are nearby with Bluetooth on.',
                textAlign: TextAlign.center,
                style: TextStyle(color: kOnSurfaceDim, fontSize: 13),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: onScan,
                icon: const Icon(Icons.search, color: kNeutralBg),
                label: const Text('Scan Now',
                    style: TextStyle(color: kNeutralBg, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              ),
            ],
          ]),
        ),
      );
}
