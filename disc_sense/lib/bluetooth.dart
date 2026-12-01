import 'dart:async';
import 'dart:convert';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class BluetoothPeripheral {
  static final _serviceUUID = Guid('6E400001-B5A3-F393-E0A9-E50E24DCCA9E');
  static final _rxcharacteristicUUID = Guid('6E400002-B5A3-F393-E0A9-E50E24DCCA9E');
  static final _txcharacteristicUUID = Guid('6E400003-B5A3-F393-E0A9-E50E24DCCA9E');
  static dynamic _services;
  static dynamic _service;
  static dynamic _ch;
  static dynamic _device;
  static String status = '';

  BluetoothPeripheral();

  // Report Connection Status
  static bool isConnected() {
    return _device != null && _ch != null && _device.isConnected;
  }

  // Setup Bluetooth communication with the Raspberry Pi
  static Future<bool> connectBluetooth() async {
    if (isConnected()) {
      status = 'Bluetooth Connected';
      return true;
    }

    // Verify Bluetooth is enabled
    final state = await FlutterBluePlus.adapterState
        .where((s) => s != BluetoothAdapterState.unknown)
        .first;

    if (state != BluetoothAdapterState.on) {
      status = 'Error: Bluetooth Not Enabled';
      return false;
    }

    // Request User permissions
    Map<Permission, PermissionStatus> statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();

    if (statuses[Permission.bluetoothScan] != PermissionStatus.granted ||
        statuses[Permission.bluetoothConnect] != PermissionStatus.granted) {
      status = 'Error: Permissions Not Granted';
      return false;
    }

    if (_device != null && _device.isConnected) {
      await _device.disconnect();
    }
    _device = null;
    _services = null;
    _service = null;
    _ch = null;

    // Scan for device
    await FlutterBluePlus.startScan(
      withServices: [_serviceUUID],
      timeout: const Duration(seconds: 5),
    );

    dynamic results;
    try {
      results = await FlutterBluePlus.scanResults
          .firstWhere((r) => r.isNotEmpty)
          .timeout(Duration(seconds: 5));
      await FlutterBluePlus.stopScan();

      if (results.isEmpty) {
        status = 'Error: No Matching Devices Found';
        return false;
      }
    } on TimeoutException {
      status = 'Error: No Matching Devices Found';
      return false;
    }

    try {
      // Connect to device
      _device = results.first.device;
      await _device.connect(license: License.nonprofit);
      _services = await _device.discoverServices();

      // call firstWhere inside try-catch to gracefully handle errors
      _service = _services.firstWhere(
        (s) => s.uuid == _serviceUUID,
        orElse: () => throw Exception("Error: Service Not Found"),
      );

      _ch = _service.characteristics.firstWhere(
        (c) => c.uuid == _rxcharacteristicUUID,
        orElse: () => throw Exception("Error: Characteristic Not Found"),
      );

      // Check if device is connected or not and return it's state (bool)
      (_device.isConnected)
          ? status = 'Bluetooth Connected'
          : status = 'Error: Bluetooth Failed to Connect';
      return _device.isConnected;
    } on FlutterBluePlusException {
      status = 'Error: Connection Failed';
      if (_device.isConnected) {
        await _device.disconnect();
      }
      _device = null;
      _services = null;
      _service = null;
      _ch = null;
    } catch (err) {
      status = err.toString();
      if (_device.isConnected) {
        await _device.disconnect();
      }
      _device = null;
      _services = null;
      _service = null;
      _ch = null;
    }
    return false;
  }

  // Send data to Pi
  static Future<void> sendData(String data) async {
    if (_ch.properties.write == true) {
      await _ch.write(utf8.encode(data), withoutResponse: false);
    } else {
      print('Error: Characteristics Missing for Writes');
    }
  }

  // Get raw byte data from Bluetooth Peripheral and verify it before returning it
  // TODO: Verify Correct Information (no interference or intrusion)
  // TODO: Return a Stream instead of a one-shot Future<dynamic> type and edit the subscription stuff
  // Note: BLE includes 24-bit CRC which automatically handles corruption
  // Note: Tentative incomming data format should be three bytes (state, time byte1, time byte2)
  // This depends on the timestamp that is sent by the pi, which hasn't been implemented yet

  static Future<dynamic> receiveData() async {
    dynamic state = -1;
    dynamic time = -1;

    // Check proper characteristics
    if (_ch.properties.notify || _ch.properties.indicate) {
      // Listen first to catch the first notification (each emission is a List<int> type)
      _ch.onValueReceived.listen((bytes) {
        if (bytes.length != 3) {
          throw Exception("Incorrect Message Size");
        }
        state = bytes[0];
        time = (bytes[2] << 8) | bytes[1];

        // Handle incoming data from Bluetooth Peripheral
        // Verify little-endian order (TODO: Using Checksum Byte?)
        /*
        if (time > 10000) {
          throw Exception("Bytes are not in Little-Endian Order");
        }
        */
      }, onError: (e) => print('Error: $e'));

      // Enable Notifications
      await _ch.setNotifyValue(true);
    } else {
      print("Error: Missing Notification Support Characteristics");
    }
    return (state, time);
  }

  static Future<void> endConnection() async {
    final device = _device;
    if (device != null && device.isConnected) {
      await device.disconnect();
    }
    _device = null;
    _services = null;
    _service = null;
    _ch = null;
    status = 'Bluetooth Disconnected';
  }
}
