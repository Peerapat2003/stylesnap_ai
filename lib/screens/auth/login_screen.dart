import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Clean, single login screen implementation. Fixed syntax and analyzer issues.
class LoginScreen extends StatefulWidget {
  final VoidCallback? onLoggedIn;
  const LoginScreen({super.key, this.onLoggedIn});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  bool _loading = false;
  bool _obscurePassword = true;

  Future<void> _signInWithEmail() async {
    if (!_formKey.currentState!.validate()) return;
    // capture scaffold & navigator before async work to avoid use_build_context_synchronously
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _loading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
      );
      if (!mounted) return;
      if (widget.onLoggedIn != null) widget.onLoggedIn!();
      else navigator.pushReplacementNamed('/root');
    } on FirebaseAuthException catch (e) {
      if (mounted) messenger.showSnackBar(SnackBar(content: Text(e.message ?? 'Login failed')));
    } catch (_) {
      if (mounted) messenger.showSnackBar(const SnackBar(content: Text('Login failed')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _loading = true);
    try {
      try {
        await _googleSignIn.signOut();
        await _googleSignIn.disconnect();
      } catch (_) {}
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return;
      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      await FirebaseAuth.instance.signInWithCredential(credential);
      if (!mounted) return;
      if (widget.onLoggedIn != null) widget.onLoggedIn!();
      else navigator.pushReplacementNamed('/root');
    } catch (_) {
      if (mounted) messenger.showSnackBar(const SnackBar(content: Text('Google sign-in failed')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          children: [
                            const SizedBox(height: 8),
                            Image.asset('assets/images/logo.png', height: constraints.maxHeight * 0.18, fit: BoxFit.contain),
                            const SizedBox(height: 18),
                            Text('Welcome back', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: onSurface), textAlign: TextAlign.center),
                            const SizedBox(height: 4),
                            Text('Sign in to continue', style: theme.textTheme.bodyMedium?.copyWith(color: onSurface.withAlpha((0.8 * 255).round())), textAlign: TextAlign.center),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              TextFormField(
                                controller: _emailCtrl,
                                decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email_outlined), border: OutlineInputBorder()),
                                keyboardType: TextInputType.emailAddress,
                                validator: (v) => v == null || !v.contains('@') ? 'Enter valid email' : null,
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _passCtrl,
                                obscureText: _obscurePassword,
                                decoration: InputDecoration(
                                  labelText: 'Password',
                                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                                  border: const OutlineInputBorder(),
                                  suffixIcon: IconButton(icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: onSurface.withAlpha((0.6 * 255).round())), onPressed: () => setState(() => _obscurePassword = !_obscurePassword)),
                                ),
                                validator: (v) => v == null || v.length < 6 ? 'Min 6 characters' : null,
                              ),
                              Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => Navigator.pushNamed(context, '/forgot-password'), child: Text('Forgot your password?', style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w600)))),
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(backgroundColor: theme.colorScheme.primary, foregroundColor: theme.colorScheme.onPrimary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 2),
                                  onPressed: _loading ? null : _signInWithEmail,
                                  child: _loading ? SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: theme.colorScheme.onPrimary, strokeWidth: 2)) : Text('Sign In', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: theme.colorScheme.onPrimary)),
                                ),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: OutlinedButton.icon(
                                  icon: Image.asset('assets/icons/google.png', height: 26, errorBuilder: (_, __, ___) => Icon(Icons.g_mobiledata, color: theme.colorScheme.primary, size: 24)),
                                  label: Text('Sign in with Google', style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w600, fontSize: 15.5)),
                                  style: OutlinedButton.styleFrom(side: BorderSide(color: theme.colorScheme.primary, width: 1.5), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12)),
                                  onPressed: _loading ? null : _signInWithGoogle,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Column(
                          children: [
                            TextButton(onPressed: () => Navigator.of(context).pushNamed('/register'), child: Text('Create an account', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: theme.colorScheme.primary))),
                            const SizedBox(height: 4),
                            Text('By continuing you agree to our Terms and Privacy.', textAlign: TextAlign.center, style: theme.textTheme.bodySmall?.copyWith(fontSize: 12, color: onSurface.withAlpha((0.8 * 255).round()))),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
