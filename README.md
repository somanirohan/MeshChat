# MeshChat 🟢 — Flutter / Dart

A peer-to-peer **Bluetooth LE mesh messaging** app built with Flutter. No internet, no servers, no infrastructure required. Works on **Android and iOS**.

## Features

| Feature | Description |
|---|---|
| 📡 **Broadcast** | Send to everyone in the mesh; messages hop up to 5 nodes |
| 💬 **Direct Message** | Tap any peer in the Peers tab for a private conversation |
| 🔗 **Mesh Relay** | Flood routing — reach beyond direct BLE range |
| 🛡️ **Loop prevention** | Seen-message ID cache (500 entries) stops relaying loops |
| 🎨 **Dark theme** | `#00FF41` green · `#32CD32` lime · `#FFB100` amber · `#0D1117` black |
| 🔒 **No account needed** | Stable Node ID generated locally, stored in SharedPreferences |

## Color Palette (from design spec)

| Token | Hex | Usage |
|---|---|---|
| Primary | `#00FF41` | Own messages, active states, key CTA |
| Secondary | `#32CD32` | DM accent, connected status |
| Tertiary | `#FFB100` | Broadcast labels, discovered peers |
| Neutral BG | `#0D1117` | App background |
| Surface Dark | `#161B22` | AppBar, bottom bar |
| Surface Mid | `#1C2128` | Cards, input fields |

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) ≥ 3.22.0
- Dart ≥ 3.3.0
- Android Studio **or** VS Code with Flutter extension
- A **physical Android or iOS device** (BLE does not work on emulators)

### Setup

```bash
# 1. Navigate into the project folder
cd meshchat_flutter

# 2. Fetch dependencies
flutter pub get

# 3. Connect a physical device and run
flutter run
```

### Building a release APK (Android)

```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

### Building for iOS

```bash
flutter build ios --release
# Then open ios/Runner.xcworkspace in Xcode to archive & distribute
```

## Project Structure

```
lib/
├── main.dart                    # Entry point, Provider setup
├── theme/
│   └── app_theme.dart           # Colors, MaterialTheme, TextTheme
├── models/
│   └── models.dart              # Peer, ChatMessage, enums
├── services/
│   └── bluetooth_mesh_service.dart  # BLE engine (scan, advertise, GATT, relay)
├── widgets/
│   └── widgets.dart             # StatusDot, PeerCard, MessageBubble, NetworkStatusBar
└── screens/
    ├── home_screen.dart         # Bottom NavigationBar shell
    ├── chat_screen.dart         # Broadcast + DM chat view
    ├── peers_screen.dart        # Discovered devices list
    ├── settings_screen.dart     # Node name, protocol info, stats
    └── permission_screen.dart   # BT permission request UI
```

## Mesh Protocol

| Property | Value |
|---|---|
| Transport | Bluetooth LE GATT |
| Service UUID | `12345678-1234-1234-1234-123456789abc` |
| Routing | Flood with TTL = 5 hops |
| Loop prevention | Seen-ID LRU cache (500 entries) |
| Message format | UTF-8 JSON over BLE characteristic write + notify |
| Addressing | `recipientId: ""` = broadcast; `recipientId: <nodeId>` = direct |

## Permissions

### Android
| Permission | Reason |
|---|---|
| `BLUETOOTH_SCAN` | Discover peers |
| `BLUETOOTH_ADVERTISE` | Be visible on the mesh |
| `BLUETOOTH_CONNECT` | Exchange messages |
| `ACCESS_FINE_LOCATION` | Required by Android < 12 for BLE scan |

### iOS
- `NSBluetoothAlwaysUsageDescription` — declared in `ios/Runner/Info.plist`

## Roadmap

- [ ] End-to-end encryption (X25519 + AES-GCM)
- [ ] Store-and-forward for temporarily unreachable peers
- [ ] Message delivery acknowledgements
- [ ] Bluetooth Classic (SPP) fallback for longer range
- [ ] Group channels beyond the global broadcast
