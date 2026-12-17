import 'package:flutter/material.dart';

class _NotificationItem {
  final String title;
  final String message;
  final String time;
  final IconData icon;
  final Color color;

  const _NotificationItem({
    required this.title,
    required this.message,
    required this.time,
    required this.icon,
    required this.color,
  });
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const sampleNotifications = [
      _NotificationItem(
        title: 'System Ready',
        message: 'Your Smart Home Automation app is connected to Firebase.',
        time: 'Just now',
        icon: Icons.check_circle_outline,
        color: Colors.greenAccent,
      ),
      _NotificationItem(
        title: 'Remote Reset Enabled',
        message:
            'You can now safely reset your ESP32 inside the switchboard directly from the Room screen.',
        time: 'Today',
        icon: Icons.restart_alt_rounded,
        color: Colors.orangeAccent,
      ),
      _NotificationItem(
        title: 'Offline Heartbeat Monitor',
        message:
            'Real-time offline tracking is active with a 35-second stability buffer.',
        time: 'Today',
        icon: Icons.monitor_heart_outlined,
        color: Color(0xFF38BDF8),
      ),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF060B19),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Messages & Notifications',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: sampleNotifications.length,
        itemBuilder: (context, index) {
          final item = sampleNotifications[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF1E293B)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: item.color.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(item.icon, color: item.color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            item.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            item.time,
                            style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.message,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
