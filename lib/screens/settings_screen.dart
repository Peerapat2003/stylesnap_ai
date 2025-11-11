import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class SettingsScreen extends StatefulWidget {
  final void Function(bool dark) onThemeChanged;
  const SettingsScreen({super.key, required this.onThemeChanged});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _nameCtrl = TextEditingController();
  User? _user;
  bool? _isDark;

  @override
  void initState() {
    super.initState();
    _user = FirebaseAuth.instance.currentUser;
    _nameCtrl.text = _user?.displayName ?? '';
    // If user is anonymous and has no displayName, generate a guest name
    // and persist it to the Firebase user so the UI shows a friendly name.
    if (_user != null && _user!.isAnonymous && (_user!.displayName == null || _user!.displayName!.isEmpty)) {
      final guestName = _generateGuestName(_user!.uid);
      _nameCtrl.text = guestName;
      // update displayName in Firebase (best-effort)
      _user!.updateDisplayName(guestName).catchError((e) {
        // ignore errors, UI still shows generated name
        debugPrint('Failed to update anonymous displayName: $e');
      });
    }
  }

  String _generateGuestName(String uid) {
    // Use last 3 chars of uid as a stable short suffix. Fallback to random if too short.
    final suf = uid.length >= 3 ? uid.substring(uid.length - 3) : (DateTime.now().millisecondsSinceEpoch % 1000).toString().padLeft(3, '0');
    return 'guest$suf';
  }

  // Show profile image in a dialog (view-only). Picking/changing photo from
  // Settings is intentionally disabled — profile images are managed in Edit Profile.
  void _showProfileImagePreview() {
    final url = _user?.photoURL;
    if (url == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No profile image')));
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: GestureDetector(
            onTap: () => Navigator.of(ctx).pop(),
            child: InteractiveViewer(
              child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.network(url, fit: BoxFit.contain)),
            ),
          ),
        );
      },
    );
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return AlertDialog(
          backgroundColor: theme.dialogTheme.backgroundColor ?? theme.colorScheme.surface,
          title: Text('Log out', style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.onSurface)),
          content: Text('Are you sure you want to log out?', style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.9))),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              style: TextButton.styleFrom(foregroundColor: theme.colorScheme.primary),
              child: Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: TextButton.styleFrom(foregroundColor: theme.colorScheme.primary),
              child: Text('Log out'),
            ),
          ],
        );
      },
    );
    if (confirm != true) return;

    bool gCleared = false;
    try {
      // Sign out from Firebase
      await FirebaseAuth.instance.signOut();
      // Also sign out and disconnect GoogleSignIn to force account chooser next time
      try {
        final g = GoogleSignIn();
        await g.signOut();
        await g.disconnect();
        gCleared = true;
      } catch (e) {
        debugPrint('GoogleSignIn signOut/disconnect error: $e');
        gCleared = false;
      }
    } catch (e) {
      debugPrint('Logout error: $e');
    }
    if (!mounted) return;
    // show feedback
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(gCleared ? 'Logged out — Google cache cleared' : 'Logged out'),
      duration: const Duration(seconds: 2),
    ));
    Navigator.of(context).pushReplacementNamed('/login');
  }

  // 📘 About Dialog
  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          backgroundColor: theme.dialogTheme.backgroundColor ?? theme.colorScheme.surface,
          title: Text(
            'About StyleSnap-AI',
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface),
          ),
          content: Text(
            'StyleSnap-AI is a Flutter-based mobile application that uses AI (TensorFlow Lite & MobileNetV2) '
            'to automatically classify fashion styles from uploaded images.\n\n'
            'Version: 1.0.3\nDeveloped by: Peerapat and Pongsapat\nPowered by Firebase & Flutter',
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.5, color: theme.colorScheme.onSurface.withOpacity(0.95)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              style: TextButton.styleFrom(foregroundColor: theme.colorScheme.primary),
              child: Text('Close'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final accentColor = Theme.of(context).colorScheme.primary;
    final email = _user?.email ?? "";
    _isDark ??= Theme.of(context).brightness == Brightness.dark;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Helper to slightly lighten a color (blend towards white) for dark mode
    Color lighten(Color c, [double amount = 0.12]) {
      final hsl = HSLColor.fromColor(c);
      final lightness = (hsl.lightness + amount).clamp(0.0, 1.0);
      return hsl.withLightness(lightness).toColor();
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          // 🟦 กล่องสี่เหลี่ยมมุมมนด้านบน
          Container(
            height: 280, // พอดีกับอีเมลและชื่อ
            width: double.infinity,
            decoration: BoxDecoration(
              // In dark mode use a slightly lightened accent so it reads better
              color: isDark ? lighten(accentColor, 0.14) : accentColor,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(0),
                bottomRight: Radius.circular(0),
              ),
            ),
          ),

          // 🔹 เนื้อหา
          SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 120),
                GestureDetector(
                  onTap: _showProfileImagePreview,
                  child: CircleAvatar(
                    radius: 45,
                    backgroundColor: Theme.of(context).colorScheme.onPrimary,
                    backgroundImage: (_user?.photoURL != null ? NetworkImage(_user!.photoURL!) : null) as ImageProvider?,
                    child: (_user?.photoURL == null)
                        ? Icon(
                            Icons.person,
                            size: 45,
                            color: isDark ? Colors.white : Theme.of(context).disabledColor,
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _nameCtrl.text.isNotEmpty ? _nameCtrl.text : 'admin',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                ),
                Text(
                  email,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontSize: 14,
                    color: Theme.of(context).colorScheme.onPrimary.withOpacity(0.9),
                  ),
                ),
                const SizedBox(height: 20),

                // Edit Profile / Create Account button (only allow edit for signed-in non-anonymous users)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 48.0),
                  child: SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Theme.of(context).colorScheme.onPrimary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () async {
                        if (_user != null && !_user!.isAnonymous) {
                          // navigate to edit profile
                          final res = await Navigator.of(context).pushNamed('/edit-profile');
                          // if profile updated, refresh display name and user
                          if (res == true) {
                            final u = FirebaseAuth.instance.currentUser;
                            setState(() {
                              _user = u;
                              _nameCtrl.text = u?.displayName ?? _nameCtrl.text;
                            });
                          }
                        } else {
                          // anonymous users: prompt to register
                          await Navigator.of(context).pushNamed('/register');
                          final u = FirebaseAuth.instance.currentUser;
                          setState(() {
                            _user = u;
                            _nameCtrl.text = u?.displayName ?? _nameCtrl.text;
                          });
                        }
                      },
                      child: Text(_user != null && !_user!.isAnonymous ? 'Edit Profile' : 'Create Account'),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // 🔹 เมนู
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    children: [
                      _themeItem(),
                      const SizedBox(height: 6),
                      // (Change email removed — managed from Edit Profile)
                      _minimalItem(Icons.info_outline, "About", _showAboutDialog),
                      _minimalItem(Icons.logout, "Logout", _logout),
                    ],
                  ),
                ),
                const SizedBox(height: 60),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _minimalItem(IconData icon, String title, VoidCallback onTap) {
    final accentColor = Theme.of(context).colorScheme.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      splashColor: accentColor.withOpacity(0.15),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                color: accentColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(10),
              child: Icon(icon, color: accentColor, size: 22),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontSize: 16,
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Change-email flow moved to Edit Profile screen; no in-Settings email change.

  Widget _themeItem() {
    final accentColor = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            padding: const EdgeInsets.all(10),
            child: Icon(Icons.brightness_6, color: accentColor, size: 22),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Text(
              'Dark Mode',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontSize: 16,
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          Switch(
            value: _isDark ?? false,
            activeThumbColor: accentColor,
            onChanged: (v) {
              setState(() => _isDark = v);
              widget.onThemeChanged(v);
            },
          ),
        ],
      ),
    );
  }
}
