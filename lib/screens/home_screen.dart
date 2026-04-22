import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/bluetooth_mesh_service.dart';
import '../theme/app_theme.dart';
import 'chat_screen.dart';
import 'peers_screen.dart';
import 'permission_screen.dart';
import 'settings_screen.dart';
import 'debug_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  static const _pages = [
    ChatScreen(),
    PeersScreen(),
    SettingsScreen(),
    DebugScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Consumer<BluetoothMeshService>(builder: (ctx, svc, _) {
      if (svc.permissionRequired) {
        return PermissionScreen(
          onGranted: () {
            svc.grantPermissions();
          },
        );
      }

      return Scaffold(
        body: IndexedStack(index: _currentIndex, children: _pages),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (i) => setState(() => _currentIndex = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.campaign_outlined),
              selectedIcon: Icon(Icons.campaign),
              label: 'Broadcast',
            ),
            NavigationDestination(
              icon: Icon(Icons.bluetooth_outlined),
              selectedIcon: Icon(Icons.bluetooth),
              label: 'Peers',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'Settings',
            ),
            NavigationDestination(
              icon: Icon(Icons.bug_report_outlined),
              selectedIcon: Icon(Icons.bug_report),
              label: 'Debug',
            ),
          ],
        ),
      );
    });
  }
}