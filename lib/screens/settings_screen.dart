import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/bluetooth_mesh_service.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _editing = false;
  late TextEditingController _nameCtrl;

  @override
  void initState() {
    super.initState();
    final svc = context.read<BluetoothMeshService>();
    _nameCtrl = TextEditingController(text: svc.deviceName);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BluetoothMeshService>(builder: (ctx, svc, _) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Identity card
            _Card(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const _CardTitle('Node Identity', color: kPrimary),
                const SizedBox(height: 10),
                _InfoRow('Node ID', '${svc.nodeId.substring(0, 18)}…'),
                const Divider(height: 20),
                if (_editing) ...[
                  TextField(
                    controller: _nameCtrl,
                    autofocus: true,
                    style: const TextStyle(color: kOnSurface),
                    decoration: const InputDecoration(labelText: 'Display Name'),
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    OutlinedButton(
                      onPressed: () {
                        setState(() { _editing = false; _nameCtrl.text = svc.deviceName; });
                      },
                      style: OutlinedButton.styleFrom(foregroundColor: kOnSurfaceDim),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: () {
                        svc.setDeviceName(_nameCtrl.text);
                        setState(() => _editing = false);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kPrimary,
                        foregroundColor: kNeutralBg,
                      ),
                      child: const Text('Save', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ]),
                ] else
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Display Name', style: TextStyle(color: kOnSurfaceDim, fontSize: 11)),
                      const SizedBox(height: 2),
                      Text(svc.deviceName, style: const TextStyle(color: kOnSurface, fontSize: 14)),
                    ]),
                    IconButton(
                      icon: const Icon(Icons.edit, color: kPrimary),
                      onPressed: () => setState(() => _editing = true),
                    ),
                  ]),
              ]),
            ),
            const SizedBox(height: 14),

            // Protocol card
            _Card(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const _CardTitle('Mesh Protocol', color: kSecondary),
                const SizedBox(height: 10),
                const _InfoRow('Transport', 'Bluetooth LE (BLE)'),
                const _InfoRow('Topology', 'Mesh / Flood routing'),
                const _InfoRow('Max TTL (hops)', '5'),
                const _InfoRow('Seen-ID cache', '500 messages'),
                const _InfoRow('Encryption', 'Coming soon'),
              ]),
            ),
            const SizedBox(height: 14),

            // Stats card
            _Card(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const _CardTitle('Session Stats', color: kTertiary),
                const SizedBox(height: 10),
                _InfoRow('Messages received', '${svc.messages.where((m) => !m.isOwn).length}'),
                _InfoRow('Messages sent', '${svc.messages.where((m) => m.isOwn).length}'),
                _InfoRow('Peers discovered', '${svc.peers.length}'),
              ]),
            ),
            const SizedBox(height: 14),

            // About card
            _Card(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const _CardTitle('About', color: kTertiary),
                const SizedBox(height: 8),
                const Text(
                  'MeshChat v1.0 — Peer-to-peer Bluetooth LE mesh messaging. '
                  'No internet or servers required. Works offline, off-grid, and in crowds.',
                  style: TextStyle(color: kOnSurfaceDim, fontSize: 13, height: 1.5),
                ),
              ]),
            ),
          ],
        ),
      );
    });
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: kSurfaceMid,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(16),
        child: child,
      );
}

class _CardTitle extends StatelessWidget {
  final String text;
  final Color color;
  const _CardTitle(this.text, {required this.color});

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w600),
      );
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: const TextStyle(color: kOnSurfaceDim, fontSize: 12)),
          Text(value, style: const TextStyle(color: kOnSurface, fontSize: 13)),
        ]),
      );
}
