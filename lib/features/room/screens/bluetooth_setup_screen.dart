import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class BluetoothSetupScreen extends StatefulWidget {
  final String roomId;
  final String roomName;

  const BluetoothSetupScreen({
    super.key,
    required this.roomId,
    required this.roomName,
  });

  @override
  State<BluetoothSetupScreen> createState() => _BluetoothSetupScreenState();
}

class _BluetoothSetupScreenState extends State<BluetoothSetupScreen> {
  List<ScanResult> _scanResults = [];
  bool _isScanning = false;
  BluetoothDevice? _connectedDevice;
  BluetoothCharacteristic? _txCharacteristic;
  StreamSubscription<List<ScanResult>>? _scanSubscription;

  final _ssidController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _startScan();
  }

  @override
  void dispose() {
    _scanSubscription?.cancel();
    _ssidController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _startScan() async {
    setState(() {
      _scanResults.clear();
      _isScanning = true;
    });

    try {
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 8));
      _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
        if (mounted) {
          setState(() {
            _scanResults = results
                .where((r) => r.device.platformName.isNotEmpty)
                .toList();
          });
        }
      });

      await Future.delayed(const Duration(seconds: 8));
    } catch (e) {
      _showSnackBar('Scan Error: $e', Colors.redAccent);
    } finally {
      if (mounted) {
        setState(() => _isScanning = false);
      }
    }
  }

  Future<void> _connectToDevice(BluetoothDevice device) async {
    try {
      await FlutterBluePlus.stopScan();
      await device.connect(
        license: License.free,
        timeout: const Duration(seconds: 10),
      );
      await device.requestMtu(256);

      List<BluetoothService> services = await device.discoverServices();
      BluetoothCharacteristic? writeChar;

      for (var service in services) {
        for (var char in service.characteristics) {
          if (char.properties.write || char.properties.writeWithoutResponse) {
            writeChar = char;
            break;
          }
        }
        if (writeChar != null) break;
      }

      setState(() {
        _connectedDevice = device;
        _txCharacteristic = writeChar;
      });

      _showSnackBar('Connected to ${device.platformName}', Colors.green);
    } catch (e) {
      _showSnackBar('Connection Failed: $e', Colors.redAccent);
    }
  }

  Future<void> _sendWifiCredentials() async {
    final ssid = _ssidController.text.trim();
    final password = _passwordController.text.trim();

    if (ssid.isEmpty) {
      _showSnackBar('Please enter Wi-Fi Name (SSID)', Colors.orange);
      return;
    }

    if (_txCharacteristic == null) {
      _showSnackBar('BLE characteristic not found!', Colors.redAccent);
      return;
    }

    setState(() => _isSending = true);

    try {
      final payload = jsonEncode({
        'ssid': ssid,
        'password': password,
        'roomId': widget.roomId,
      });

      await _txCharacteristic!.write(
        utf8.encode(payload),
        withoutResponse: _txCharacteristic!.properties.writeWithoutResponse,
      );

      _showSnackBar(
        'Wi-Fi & Room ID saved to ESP32 permanently!',
        Colors.green,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _showSnackBar('Failed to send data: $e', Colors.redAccent);
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _deletePreviousData() async {
    if (_txCharacteristic == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0F172A),
        title: const Text(
          'Delete Previous Data?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'This will erase saved Wi-Fi & Room ID from ESP32 storage and restart the device.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.white54),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isSending = true);
    try {
      final payload = jsonEncode({'action': 'reset'});
      await _txCharacteristic!.write(
        utf8.encode(payload),
        withoutResponse: _txCharacteristic!.properties.writeWithoutResponse,
      );

      _showSnackBar(
        'Previous data deleted! ESP32 is restarting...',
        Colors.orange,
      );
      setState(() {
        _connectedDevice = null;
        _txCharacteristic = null;
      });
      await Future.delayed(const Duration(seconds: 2));
      _startScan();
    } catch (e) {
      _showSnackBar('Reset failed: $e', Colors.redAccent);
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _showSnackBar(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060B19),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          'Bluetooth Setup (${widget.roomName})',
          style: const TextStyle(color: Colors.white, fontSize: 18),
        ),
        actions: [
          IconButton(
            icon: _isScanning
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF38BDF8),
                    ),
                  )
                : const Icon(Icons.refresh, color: Color(0xFF38BDF8)),
            onPressed: _isScanning ? null : _startScan,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _connectedDevice != null
            ? _buildWifiConfigForm()
            : _buildDeviceList(),
      ),
    );
  }

  Widget _buildDeviceList() {
    if (_scanResults.isEmpty) {
      return Center(
        child: Text(
          _isScanning
              ? 'Scanning for ESP32 devices...'
              : 'No Bluetooth devices found.\nNote: If ESP32 is already connected to Wi-Fi, hold BOOT button for 5s to reset.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white54, fontSize: 14),
        ),
      );
    }

    return ListView.builder(
      itemCount: _scanResults.length,
      itemBuilder: (context, index) {
        final device = _scanResults[index].device;
        return Card(
          color: const Color(0xFF0F172A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFF1E293B)),
          ),
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: Color(0xFF1E293B),
              child: Icon(Icons.bluetooth, color: Color(0xFF38BDF8)),
            ),
            title: Text(
              device.platformName,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Text(
              device.remoteId.toString(),
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
            trailing: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
              ),
              onPressed: () => _connectToDevice(device),
              child: const Text(
                'Connect',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildWifiConfigForm() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF38BDF8)),
            ),
            child: Row(
              children: [
                const Icon(Icons.bluetooth_connected, color: Color(0xFF38BDF8)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Connected: ${_connectedDevice!.platformName}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    await _connectedDevice?.disconnect();
                    setState(() {
                      _connectedDevice = null;
                      _txCharacteristic = null;
                    });
                  },
                  child: const Text(
                    'Disconnect',
                    style: TextStyle(color: Colors.redAccent),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Configure ESP32 Wi-Fi',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _ssidController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Wi-Fi Name (SSID)',
              labelStyle: const TextStyle(color: Colors.white54),
              filled: true,
              fillColor: const Color(0xFF0F172A),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _passwordController,
            obscureText: true,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Wi-Fi Password',
              labelStyle: const TextStyle(color: Colors.white54),
              filled: true,
              fillColor: const Color(0xFF0F172A),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _isSending ? null : _sendWifiCredentials,
              child: _isSending
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text(
                      'Save & Connect Wi-Fi',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.redAccent),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _isSending ? null : _deletePreviousData,
              icon: const Icon(Icons.delete_forever, color: Colors.redAccent),
              label: const Text(
                'Delete Previous Data',
                style: TextStyle(
                  color: Colors.redAccent,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
