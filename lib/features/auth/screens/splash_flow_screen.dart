import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';
import 'login_screen.dart';
import '../../room/screens/home_screen.dart';

class SplashFlowScreen extends StatefulWidget {
  const SplashFlowScreen({super.key});

  @override
  State<SplashFlowScreen> createState() => _SplashFlowScreenState();
}

class _SplashFlowScreenState extends State<SplashFlowScreen> {
  // 0 = CircleAvatar & Internet Check, 1 = Splash 1 (App Logo), 2 = Splash 2 (Vaizans Tech)
  int _currentStep = 0;
  bool _hasNoInternet = false;
  bool _isCheckingNet = true;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _checkInternetAndStartFlow();
  }

  Future<void> _checkInternetAndStartFlow() async {
    setState(() {
      _isCheckingNet = true;
      _hasNoInternet = false;
    });

    // ১. প্রথমে CircleAvatar লোডার ১.৫ সেকেন্ড দেখাবে এবং নেট চেক করবে
    await Future.delayed(const Duration(milliseconds: 1500));

    bool isConnected = await _hasInternetConnection();

    if (!mounted || _hasNavigated) return;

    if (!isConnected) {
      setState(() {
        _isCheckingNet = false;
        _hasNoInternet = true;
      });
      return;
    }

    // ২. নেট কানেকশন থাকলে Splash Screen 1-এ যাবে
    setState(() {
      _isCheckingNet = false;
      _currentStep = 1;
    });

    // ৩. ২.৫ সেকেন্ড পর Splash Screen 2 (Vaizans Tech)-এ যাবে
    await Future.delayed(const Duration(milliseconds: 2500));
    if (!mounted || _hasNavigated) return;
    setState(() {
      _currentStep = 2;
    });

    // ৪. ৩ সেকেন্ড পর AuthCubit-এর অবস্থা অনুযায়ী HomeScreen বা LoginScreen-এ যাবে
    await Future.delayed(const Duration(seconds: 3));
    if (!mounted || _hasNavigated) return;
    _navigateToNextScreen();
  }

  Future<bool> _hasInternetConnection() async {
    try {
      final result = await InternetAddress.lookup(
        'google.com',
      ).timeout(const Duration(seconds: 4));
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  void _navigateToNextScreen() {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;

    final authState = context.read<AuthCubit>().state;
    final Widget nextScreen = authState is AuthAuthenticated
        ? const HomeScreen()
        : const LoginScreen();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => nextScreen),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060B19),
      body: SafeArea(
        child: Stack(
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              child: _buildCurrentView(),
            ),
            // Splash 1 এবং Splash 2 পেজে উপরে ডানপাশে Skip বাটন দেখাবে
            if (_currentStep == 1 || _currentStep == 2)
              Positioned(
                top: 12,
                right: 16,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: const BorderSide(color: Color(0xFF1E293B)),
                    ),
                  ),
                  onPressed: _navigateToNextScreen,
                  icon: const Text(
                    'Skip',
                    style: TextStyle(
                      color: Color(0xFF38BDF8),
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  label: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 13,
                    color: Color(0xFF38BDF8),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentView() {
    // ধাপ ০: শুরুতে CircleAvatar এবং ইন্টারনেট না থাকলে Retry পেজ
    if (_currentStep == 0) {
      return Center(
        key: const ValueKey('step_0'),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 48,
                backgroundColor: const Color(0xFF1E293B),
                child: _isCheckingNet
                    ? const CircularProgressIndicator(
                        color: Color(0xFF38BDF8),
                        strokeWidth: 3,
                      )
                    : const Icon(
                        Icons.wifi_off_rounded,
                        size: 42,
                        color: Colors.redAccent,
                      ),
              ),
              const SizedBox(height: 24),
              if (_isCheckingNet)
                const Text(
                  'Checking Internet Connection...',
                  style: TextStyle(color: Colors.white70, fontSize: 15),
                ),
              if (_hasNoInternet) ...[
                const Text(
                  'No Internet Connection!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Please turn on Wi-Fi or Mobile Data to continue using Smart Home.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54, fontSize: 14),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _checkInternetAndStartFlow,
                  icon: const Icon(Icons.refresh, color: Colors.white),
                  label: const Text(
                    'Retry Connection',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    // ধাপ ১: ১ম Splash Screen (অ্যাপের নাম + ডিজাইন করা স্মার্ট হোম লোগো)
    if (_currentStep == 1) {
      return Center(
        key: const ValueKey('step_1'),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFF0EA5E9), Color(0xFF1D4ED8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF38BDF8).withOpacity(0.4),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: const Icon(
                Icons.home_max_rounded,
                size: 72,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              'Smart Home',
              style: TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Control Your World Smartly',
              style: TextStyle(
                color: Color(0xFF38BDF8),
                fontSize: 14,
                letterSpacing: 1.1,
              ),
            ),
          ],
        ),
      );
    }

    // ধাপ ২: ২য় Splash Screen (উপরে অ্যাপের নাম, Produce by Vaizans Tech, নিচে ৩টি লাল লাইট ও Vaizans Tech লোগো)
    return Center(
      key: const ValueKey('step_2'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // উপরের অংশ: অ্যাপের নাম ও Produce by Vaizans Tech
            Column(
              children: [
                const SizedBox(height: 40),
                const Text(
                  'Smart Home',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF1E293B)),
                  ),
                  child: const Text(
                    'Produced by Vaizans Tech',
                    style: TextStyle(
                      color: Color(0xFF38BDF8),
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),

            // মাঝের অংশ: ৩টি লাল ব্যাডমিন্টন মাঠের ফ্লাডলাইট/স্টেডিয়াম লাইটের লোগো
            Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildRedStadiumLight(),
                    const SizedBox(width: 24),
                    _buildRedStadiumLight(isCenter: true),
                    const SizedBox(width: 24),
                    _buildRedStadiumLight(),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Smart Lighting & Automation',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),

            // নিচের অংশ: Vaizans Tech-এর লোগো
            Column(
              children: [
                Container(
                  width: 95,
                  height: 95,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF38BDF8).withOpacity(0.3),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Image.asset(
                    'assets/images/vaizans_logo.png',
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(
                        Icons.bolt_rounded,
                        size: 54,
                        color: Color(0xFF0284C7),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'VAIZANS TECH',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2.0,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRedStadiumLight({bool isCenter = false}) {
    return Container(
      padding: EdgeInsets.all(isCenter ? 16 : 12),
      decoration: BoxDecoration(
        color: Colors.redAccent.withOpacity(0.12),
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.redAccent.withOpacity(0.6),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.red.withOpacity(0.45),
            blurRadius: isCenter ? 22 : 14,
            spreadRadius: isCenter ? 3 : 1,
          ),
        ],
      ),
      child: Icon(
        Icons.stadium_rounded,
        color: Colors.redAccent,
        size: isCenter ? 38 : 30,
      ),
    );
  }
}
