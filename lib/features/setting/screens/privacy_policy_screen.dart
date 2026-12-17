import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  Widget _section(String title, String body) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF1E293B)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF38BDF8),
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060B19),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Privacy Policy',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _section(
            '1. Data We Collect',
            'We collect only your email address and basic account details via Firebase Authentication to manage room access and device ownership securely.',
          ),
          _section(
            '2. Bluetooth & Location Permissions',
            'Bluetooth (BLE) and Location permissions are strictly used during the initial provisioning of your ESP32 smart switchboard to transfer Wi-Fi credentials locally.',
          ),
          _section(
            '3. Wi-Fi Credentials Security',
            'Your Wi-Fi SSID and password are stored directly inside the local non-volatile memory (NVS) of your ESP32 hardware and are never shared with third parties.',
          ),
          _section(
            '4. Cloud Storage & Real-Time Sync',
            'Switch states, heartbeat statuses, and allowed user lists are synced via Google Firebase Realtime Database under authenticated access rules.',
          ),
          _section(
            '5. Contact Us',
            'If you have any questions about this privacy policy or wish to delete your account data, please contact Vaizans Tech through the Contact Us page.',
          ),
        ],
      ),
    );
  }
}
