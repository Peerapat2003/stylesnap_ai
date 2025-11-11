import 'package:flutter/material.dart';
// Splash screen now not directly depending on HomeScreen; navigation handled via callback.

class SplashScreen extends StatefulWidget {
  final VoidCallback? onFinished;
  const SplashScreen({super.key, this.onFinished});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _navigated = false;
  @override
  void initState() {
    super.initState();
    // Schedule the delayed navigation after the first frame so the navigator
    // is fully attached and we avoid triggering during build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Wait a short time to show the splash before navigating. Keep a guard
      // to avoid performing navigation more than once (tap vs automatic).
      if (!mounted) return;
      Future.delayed(const Duration(seconds: 3), () {
        if (!mounted) return;
        if (!_navigated) {
          _navigated = true;
          debugPrint('SplashScreen: timeout reached, navigating to /login');
          Navigator.of(context, rootNavigator: true).pushReplacementNamed('/login');
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('SplashScreen: build');
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 255, 255),
      body: GestureDetector(
        onTap: () {
          // Allow quick skip for testing. Use guard to prevent double navigation.
          if (mounted && !_navigated) {
            _navigated = true;
            Navigator.of(context, rootNavigator: true).pushReplacementNamed('/login');
          }
        },
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset('assets/images/logo.png', width: 230),
              const SizedBox(height: 20),
              const CircularProgressIndicator(
                color: Colors.blueAccent,
                strokeWidth: 3,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
