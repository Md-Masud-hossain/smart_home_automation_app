import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubit/room_cubit.dart';
import '../models/room_model.dart';
import 'bluetooth_setup_screen.dart';

class RoomDetailScreen extends StatefulWidget {
  final String roomId;
  const RoomDetailScreen({super.key, required this.roomId});

  @override
  State<RoomDetailScreen> createState() => _RoomDetailScreenState();
}

class _RoomDetailScreenState extends State<RoomDetailScreen> {
  static const Map<String, Map<String, dynamic>> _deviceInfo = {
    'switch_1': {'name': 'Fan', 'icon': Icons.toys_outlined},
    'switch_2': {'name': 'Light', 'icon': Icons.lightbulb_outline},
    'switch_3': {'name': 'Air Conditioner', 'icon': Icons.ac_unit},
    'switch_4': {'name': '2-Pin Socket', 'icon': Icons.power_outlined},
  };

  StreamSubscription<DatabaseEvent>? _heartbeatSub;
  Timer? _offlineTimer;
  bool _isDeviceOnline = true;
  bool _hasShownOfflineAlert = false;
  int? _lastHeartbeatValue;

  @override
  void initState() {
    super.initState();
    _monitorEsp32Heartbeat();
  }

  void _monitorEsp32Heartbeat() {
    final ref = FirebaseDatabase.instance.ref(
      'rooms/${widget.roomId}/heartbeat',
    );
    _resetOfflineTimer();

    _heartbeatSub = ref.onValue.listen((event) {
      final val = event.snapshot.value;
      if (val != null) {
        final currentVal = int.tryParse(val.toString());
        if (_lastHeartbeatValue == null || currentVal != _lastHeartbeatValue) {
          _lastHeartbeatValue = currentVal;
          if (mounted) {
            setState(() {
              _isDeviceOnline = true;
              _hasShownOfflineAlert = false;
            });
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          }
          _resetOfflineTimer();
        }
      }
    });
  }

  void _resetOfflineTimer() {
    _offlineTimer?.cancel();
    _offlineTimer = Timer(const Duration(seconds: 35), () {
      if (mounted) {
        setState(() => _isDeviceOnline = false);
        if (!_hasShownOfflineAlert) {
          _hasShownOfflineAlert = true;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                '⚠️ ESP32 Offline: No Internet Access or Power Lost!',
              ),
              backgroundColor: Colors.redAccent,
              duration: Duration(seconds: 4),
            ),
          );
        }
      }
    });
  }

  // অ্যাপ থেকে রিমোটলি ESP32 রিসেট করার ডায়ালগ
  void _confirmRemoteReset(BuildContext context, RoomModel room) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF0F172A),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
            SizedBox(width: 8),
            Text('Reset ESP32?', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: const Text(
          'This will erase saved Wi-Fi & Room data from the ESP32 inside the switchboard and switch it back to Bluetooth Setup mode.',
          style: TextStyle(color: Colors.white70, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              Navigator.pop(dialogContext);
              await FirebaseDatabase.instance
                  .ref('rooms/${room.id}/reset')
                  .set(true);

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Reset signal sent! ESP32 will restart in Bluetooth mode within 5 seconds.',
                    ),
                    backgroundColor: Colors.orangeAccent,
                    duration: Duration(seconds: 5),
                  ),
                );
              }
            },
            child: const Text(
              'Reset Now',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _heartbeatSub?.cancel();
    _offlineTimer?.cancel();
    super.dispose();
  }

  void _showManageUsersSheet(BuildContext context, RoomModel room) {
    final controller = TextEditingController();
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F172A),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: BlocBuilder<RoomCubit, List<RoomModel>>(
            builder: (context, rooms) {
              final updatedRoom = rooms.firstWhere(
                (r) => r.id == room.id,
                orElse: () => room,
              );
              final otherUsers = updatedRoom.allowedUsers.keys
                  .where((uid) => uid != updatedRoom.ownerId)
                  .toList();

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Manage Room Users',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: controller,
                          keyboardType: TextInputType.emailAddress,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'Enter User Gmail (e.g. abc@gmail.com)',
                            hintStyle: const TextStyle(
                              color: Colors.white54,
                              fontSize: 13,
                            ),
                            filled: true,
                            fillColor: const Color(0xFF1E293B),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () async {
                          final email = controller.text.trim();
                          if (email.isEmpty) return;

                          final error = await context
                              .read<RoomCubit>()
                              .addAllowedUserByEmail(room.id, email);

                          if (sheetContext.mounted) {
                            if (error != null) {
                              ScaffoldMessenger.of(sheetContext).showSnackBar(
                                SnackBar(
                                  content: Text(error),
                                  backgroundColor: Colors.redAccent,
                                ),
                              );
                            } else {
                              controller.clear();
                              ScaffoldMessenger.of(sheetContext).showSnackBar(
                                const SnackBar(
                                  content: Text('User added successfully!'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          }
                        },
                        child: const Text(
                          'Add',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Allowed Users:',
                    style: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (otherUsers.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'No other users added yet.',
                        style: TextStyle(color: Colors.white54),
                      ),
                    )
                  else
                    ...otherUsers.map(
                      (uid) => FutureBuilder<DataSnapshot>(
                        future: FirebaseDatabase.instance
                            .ref('users/$uid/email')
                            .get(),
                        builder: (context, snapshot) {
                          final displayEmail =
                              snapshot.data?.value?.toString() ?? uid;
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const CircleAvatar(
                              backgroundColor: Color(0xFF1E293B),
                              child: Icon(
                                Icons.person,
                                color: Color(0xFF38BDF8),
                              ),
                            ),
                            title: Text(
                              displayEmail,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.redAccent,
                              ),
                              tooltip: 'Remove User',
                              onPressed: () {
                                context.read<RoomCubit>().removeAllowedUser(
                                  room.id,
                                  uid,
                                );
                              },
                            ),
                          );
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    return BlocBuilder<RoomCubit, List<RoomModel>>(
      builder: (context, rooms) {
        final room = rooms.firstWhere(
          (r) => r.id == widget.roomId,
          orElse: () => RoomModel(
            id: widget.roomId,
            roomName: 'Room',
            ownerId: '',
            isOnline: false,
            allowedUsers: {},
            switches: {},
          ),
        );

        final isOwner = room.ownerId == currentUserId;

        return Scaffold(
          backgroundColor: const Color(0xFF060B19),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
            title: Row(
              children: [
                Flexible(
                  child: Text(
                    room.roomName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isDeviceOnline
                        ? Colors.greenAccent
                        : Colors.redAccent,
                  ),
                ),
              ],
            ),
            actions: [
              // রিমোট রিসেট বাটন (সুইচবোর্ড না খুলেই ESP32 রিসেট করার জন্য)
              if (isOwner)
                IconButton(
                  icon: const Icon(
                    Icons.restart_alt_rounded,
                    color: Colors.redAccent,
                  ),
                  tooltip: 'Reset ESP32 Data',
                  onPressed: () => _confirmRemoteReset(context, room),
                ),
              IconButton(
                icon: const Icon(Icons.bluetooth, color: Color(0xFF38BDF8)),
                tooltip: 'Bluetooth Setup',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BluetoothSetupScreen(
                        roomId: room.id,
                        roomName: room.roomName,
                      ),
                    ),
                  );
                },
              ),
              if (isOwner)
                IconButton(
                  icon: const Icon(
                    Icons.group_add_rounded,
                    color: Color(0xFF38BDF8),
                  ),
                  tooltip: 'Manage Users',
                  onPressed: () => _showManageUsersSheet(context, room),
                ),
            ],
          ),
          body: Column(
            children: [
              if (!_isDeviceOnline)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.redAccent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.redAccent),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.wifi_off, color: Colors.redAccent, size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'ESP32 Offline: No internet access or device disconnected.',
                          style: TextStyle(color: Colors.white, fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: room.switches.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: 0.95,
                  ),
                  itemBuilder: (context, index) {
                    final entry = room.switches.entries.elementAt(index);
                    final key = entry.key;
                    final isOn = entry.value;
                    final info =
                        _deviceInfo[key] ??
                        {'name': key.toUpperCase(), 'icon': Icons.power};

                    return GestureDetector(
                      onTap: () => context.read<RoomCubit>().toggleSwitch(
                        room.id,
                        key,
                        isOn,
                      ),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isOn
                              ? const Color(0xFF1E3A8A)
                              : const Color(0xFF0F172A),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isOn
                                ? const Color(0xFF38BDF8)
                                : const Color(0xFF1E293B),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: isOn
                                        ? const Color(0xFF3B82F6)
                                        : const Color(0xFF1E293B),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    info['icon'] as IconData,
                                    color: isOn ? Colors.white : Colors.white54,
                                    size: 26,
                                  ),
                                ),
                                Switch(
                                  value: isOn,
                                  activeThumbColor: const Color(0xFF38BDF8),
                                  onChanged: (_) => context
                                      .read<RoomCubit>()
                                      .toggleSwitch(room.id, key, isOn),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  info['name'] as String,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  isOn ? 'ON' : 'OFF',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: isOn
                                        ? const Color(0xFF38BDF8)
                                        : Colors.white54,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
