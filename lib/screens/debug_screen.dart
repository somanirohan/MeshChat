import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/bluetooth_mesh_service.dart';
import '../theme/app_theme.dart';

class DebugScreen extends StatelessWidget {
  const DebugScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Debug Log', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Consumer<BluetoothMeshService>(builder: (ctx, svc, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          reverse: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Summary
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: kSurfaceMid,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Peers: ${svc.peers.length}', style: const TextStyle(color: kPrimary, fontWeight: FontWeight.bold)),
                    Text('Messages: ${svc.messages.length}', style: const TextStyle(color: kPrimary, fontWeight: FontWeight.bold)),
                    Text('Scanning: ${svc.isScanning}', style: const TextStyle(color: kSecondary)),
                    Text('Advertising: ${svc.isAdvertising}', style: const TextStyle(color: kSecondary)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Log entries (scrolled to bottom)
              SelectableText(
                svc.debugLog,
                style: const TextStyle(
                  fontFamily: 'Courier New',
                  fontSize: 11,
                  color: kOnSurface,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  // Manually trigger scan
                  svc.init();
                },
                style: ElevatedButton.styleFrom(backgroundColor: kPrimary),
                child: const Text('Re-init Service', style: TextStyle(color: kNeutralBg, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      }),
    );
  }
}