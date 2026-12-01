import 'package:flutter/material.dart';

import 'bluetooth.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _playerController = TextEditingController();
  bool _connected = false;
  bool _isConnecting = false;

  @override
  void initState() {
    super.initState();
    _connected = BluetoothPeripheral.isConnected();
  }

  Future<void> _toggleBluetooth() async {
    if (_isConnecting) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isConnecting = true);
    try {
      late final bool connected;
      if (_connected) {
        await BluetoothPeripheral.endConnection();
        connected = false;
      } else {
        connected = await BluetoothPeripheral.connectBluetooth();
      }
      if (!mounted) return;

      setState(() => _connected = connected);

      messenger
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              connected ? 'Bluetooth Connected' : BluetoothPeripheral.status,
            ),
            duration: const Duration(seconds: 2),
          ),
        );
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _connected = BluetoothPeripheral.isConnected());
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text('Bluetooth operation failed: $error')),
        );
    } finally {
      if (mounted) setState(() => _isConnecting = false);
    }
  }

  @override
  void dispose() {
    _playerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Cloud Storage',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _playerController,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Connection String',
              prefixIcon: Icon(Icons.cloud_upload),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Privacy Settings',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          Text(
            'Bluetooth Settings',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _isConnecting ? null : _toggleBluetooth,
            icon: Icon(
              _connected ? Icons.bluetooth_connected : Icons.bluetooth,
            ),
            label: Text(
              _isConnecting
                  ? 'Connecting...'
                  : _connected
                  ? 'Disconnect Bluetooth Device'
                  : 'Connect Bluetooth Device',
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('Settings Saved')));
            },
            icon: const Icon(Icons.save_outlined),
            label: const Text('Save Settings'),
          ),
        ],
      ),
    );
  }
}
