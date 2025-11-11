import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:stylesnap_ai/screens/auth/forgot_password_screen.dart';
import 'firebase_options.dart';
import 'package:stylesnap_ai/screens/favourites_screen.dart';
import 'package:stylesnap_ai/screens/home_screen.dart';
import 'package:stylesnap_ai/screens/scan_screen.dart';
import 'package:stylesnap_ai/screens/search_screen.dart';
import 'package:stylesnap_ai/screens/settings_screen.dart';
import 'package:stylesnap_ai/screens/navigation_bar.dart';
import 'package:stylesnap_ai/theme/design_tokens.dart';
import 'package:stylesnap_ai/screens/splash_screen.dart';
import 'package:stylesnap_ai/screens/auth/login_screen.dart';
import 'package:stylesnap_ai/screens/auth/register_screen.dart';
import 'package:stylesnap_ai/screens/edit_profile_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // NOTE: Your android/google-services.json (project stylesnap-ai-cc2c1) and
  // firebase_options.dart (project stylesnap-ai-4cb1f) are from DIFFERENT Firebase projects.
  // This causes a duplicate-app error when trying to initialize with explicit options
  // while a default app is already configured natively. Short-term we catch the error
  // so the app doesn't crash. Long-term: regenerate firebase_options.dart to match
  // google-services.json OR replace google-services.json with the one from stylesnap-ai-4cb1f to unify.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } on FirebaseException catch (e) {
    if (e.code == 'duplicate-app') {
      // Safe to ignore: Firebase default app already initialized natively.
    } else {
      rethrow;
    }
  }
  runApp(const StyleSnapApp());
}

class StyleSnapApp extends StatefulWidget {
  const StyleSnapApp({super.key});
  @override
  State<StyleSnapApp> createState() => _StyleSnapAppState();
}

class _StyleSnapAppState extends State<StyleSnapApp> {
  ThemeMode _mode = ThemeMode.system;
  // kept for RootShell's onThemeChanged callbacks (may be used later)
  // ignore: unused_element
  void _toggle(bool dark) =>
    setState(() => _mode = dark ? ThemeMode.dark : ThemeMode.light);
  // Navigator key to allow navigation from callbacks without relying on an out-of-scope context.
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navKey,
      title: 'StyleSnap-AI',
      debugShowCheckedModeBanner: false,
      themeMode: _mode,
      // Primary (accent) color: #0CC0DF
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0CC0DF)),
        scaffoldBackgroundColor: Colors.white,
        textTheme: GoogleFonts.poppinsTextTheme().copyWith(
          headlineMedium: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.w700),
          titleLarge: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600),
          bodyLarge: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w400),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0CC0DF),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            minimumSize: const Size(140, 48),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            textStyle: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF0CC0DF),
            side: const BorderSide(color: Color(0xFF0CC0DF)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            minimumSize: const Size(140, 48),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            textStyle: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        progressIndicatorTheme: const ProgressIndicatorThemeData(color: Color(0xFF0CC0DF)),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Colors.white,
          selectedItemColor: Color(0xFF0CC0DF),
          unselectedItemColor: Colors.grey,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Tokens.primary, brightness: Brightness.dark),
        scaffoldBackgroundColor: const Color(0xFF0B0F12),
        cardColor: const Color(0xFF121418),
        textTheme: GoogleFonts.poppinsTextTheme().copyWith(
          headlineMedium: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white),
          titleLarge: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white),
          bodyLarge: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w400, color: Colors.white70),
        ),
        progressIndicatorTheme: const ProgressIndicatorThemeData(color: Tokens.primary),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0B0F12),
          foregroundColor: Colors.white,
          elevation: 0,
          iconTheme: IconThemeData(color: Colors.white70),
        ),
        iconTheme: const IconThemeData(color: Colors.white70),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF0F1416),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Tokens.primary,
            foregroundColor: Colors.black,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            minimumSize: const Size(140, 48),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            textStyle: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: Tokens.primary,
            side: BorderSide(color: Tokens.primary.withOpacity(0.16)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            minimumSize: const Size(140, 48),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            textStyle: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        bottomNavigationBarTheme: BottomNavigationBarThemeData(
          backgroundColor: const Color(0xFF0B0F12),
          selectedItemColor: Tokens.primary,
          unselectedItemColor: Colors.white54,
        ),
        switchTheme: SwitchThemeData(thumbColor: WidgetStateProperty.all(Tokens.primary), trackColor: WidgetStateProperty.all(Tokens.primary.withOpacity(0.5))),
        checkboxTheme: CheckboxThemeData(fillColor: WidgetStateProperty.all(Tokens.primary)),
      ),
      // Show only the in-app SplashScreen. Do not auto-navigate anywhere so
      // the splash remains the visible page until you change it manually.
      home: const SplashScreen(),
      routes: {
        '/login': (_) => const LoginScreen(),
        '/register': (_) => const RegisterScreen(),
        '/forgot-password': (context) => const ForgotPasswordScreen(),
        '/edit-profile': (context) => const EditProfileScreen(),
        // Root shell (main app) route used after successful login.
        '/root': (context) => RootShell(onThemeChanged: _toggle),
      },
    );
  }
}

class RootShell extends StatefulWidget {
  final void Function(bool dark) onThemeChanged;
  const RootShell({super.key, required this.onThemeChanged});
  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _idx = 0;
  late final List<Widget> _pages = [
    const HomeScreen(),
    const SearchScreen(),
    const ScanScreen(),
    const FavouritesScreen(),
    SettingsScreen(onThemeChanged: widget.onThemeChanged),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_idx],
      bottomNavigationBar: CustomNavigationBar(currentIndex: _idx, onTap: (i) => setState(() => _idx = i)),
    );
  }
}




