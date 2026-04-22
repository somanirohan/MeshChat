import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../theme/app_theme.dart';

class PermissionScreen extends StatefulWidget {
  final VoidCallback onGranted;
  const PermissionScreen({super.key, required this.onGranted});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  bool _requesting = false;

  Future<void> _request() async {
    setState(() => _requesting = true);

    final results = await [
      Permission.bluetooth,
      Permission.bluetoothScan,
      Permission.bluetoothAdvertise,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();

    final allGranted = results.values.every(
      (s) => s == PermissionStatus.granted || s == PermissionStatus.limited,
    );

    if (mounted) setState(() => _requesting = false);

    if (allGranted) {
      widget.onGranted();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Some permissions were denied. Please grant them in Settings.'),
            backgroundColor: kErrorRed,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNeutralBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: kPrimary.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.bluetooth, color: kPrimary, size: 46),
              ),
              const SizedBox(height: 28),
              const Text(
                'Bluetooth Access Required',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: kOnSurface,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'MeshChat uses Bluetooth LE to discover nearby devices, '
                'advertise your presence on the mesh, and exchange messages '
                'without any internet connection.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: kOnSurfaceDim, fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 28),
              const _PermItem(Icons.bluetooth_searching, 'Bluetooth Scan',
                  'Find nearby MeshChat devices'),
              const _PermItem(Icons.bluetooth, 'Bluetooth Advertise',
                  'Make yourself visible on the mesh'),
              const _PermItem(Icons.bluetooth_connected, 'Bluetooth Connect',
                  'Exchange messages with peers'),
              const _PermItem(Icons.location_on_outlined, 'Location',
                  'Required by Android for BLE scanning'),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _requesting ? null : _request,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimary,
                    disabledBackgroundColor: kPrimary.withOpacity(0.5),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _requesting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              color: kNeutralBg, strokeWidth: 2.5),
                        )
                      : const Text(
                          'Grant Permissions',
                          style: TextStyle(
                              color: kNeutralBg,
                              fontSize: 16,
                              fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PermItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _PermItem(this.icon, this.title, this.subtitle);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Icon(icon, color: kSecondary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: kOnSurface, fontWeight: FontWeight.w500)),
                  Text(subtitle,
                      style: const TextStyle(
                          color: kOnSurfaceDim, fontSize: 11)),
                ]),
          ),
        ]),
      );
}
