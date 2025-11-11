import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  final _currentPassCtrl = TextEditingController();
  File? _imageFile;
  bool _loading = false;
  bool _obscureNew = true;
  bool _obscureCurrent = true;

  User? get _user => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _nameCtrl.text = _user?.displayName ?? '';
    _emailCtrl.text = _user?.email ?? '';
  }

  Future<void> _pick(ImageSource src) async {
    final x = await ImagePicker().pickImage(source: src, maxWidth: 1200, maxHeight: 1200, imageQuality: 85);
    if (x == null) return;
    setState(() => _imageFile = File(x.path));
  }

  Future<String?> _uploadProfileImage(File file) async {
    try {
      final uid = _user?.uid;
      if (uid == null) return null;
      final ref = FirebaseStorage.instance.ref().child('users/$uid/profile.jpg');
      final uploadTask = ref.putFile(file, SettableMetadata(contentType: 'image/jpeg'));
      final snap = await uploadTask.whenComplete(() {});
      final url = await snap.ref.getDownloadURL();
      return url;
    } catch (e) {
      debugPrint('Profile image upload failed: $e');
      return null;
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_user == null) return;
    // Capture objects that use BuildContext before any async gaps to avoid
    // use_build_context_synchronously lint. Use these instead of calling
    // ScaffoldMessenger.of(context) / Navigator.of(context) after awaits.
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _loading = true);
    String? photoUrl;
    try {
      if (_imageFile != null) {
        photoUrl = await _uploadProfileImage(_imageFile!);
      }
      // Update display name
      await _user!.updateDisplayName(_nameCtrl.text.trim());

      // Determine if user wants to change email or password
      final newEmail = _emailCtrl.text.trim();
      final newPass = _newPassCtrl.text.trim();
      final wantsEmailChange = newEmail.isNotEmpty && newEmail != (_user!.email ?? '');
      final wantsPassChange = newPass.isNotEmpty;

      // If changing email or password, require current password input and reauthenticate
      if (wantsEmailChange || wantsPassChange) {
        final currentPw = _currentPassCtrl.text.trim();
        if (currentPw.isEmpty) {
          if (mounted) messenger.showSnackBar(const SnackBar(content: Text('Please enter your current password to change email or password')));
          return;
        }
        final ok = await _reauthenticateWithPassword(currentPw);
        if (!ok) {
          if (mounted) messenger.showSnackBar(const SnackBar(content: Text('Re-authentication failed. Please check your current password.')));
          return;
        }
      }

      // Update email if changed (verifyBeforeUpdateEmail sends verification email)
      if (wantsEmailChange) {
        await _user!.verifyBeforeUpdateEmail(newEmail);
        if (mounted) messenger.showSnackBar(const SnackBar(content: Text('Verification email sent to the new address')));
      }

      // Update password if provided
      if (wantsPassChange) {
        await _user!.updatePassword(newPass);
        if (mounted) messenger.showSnackBar(const SnackBar(content: Text('Password updated')));
      }

      if (photoUrl != null) await _user!.updatePhotoURL(photoUrl);
      // reload user to pick up changes
      await _user!.reload();
      // refresh local fields from updated user
      _nameCtrl.text = _user?.displayName ?? '';
      _emailCtrl.text = _user?.email ?? '';
      messenger.showSnackBar(const SnackBar(content: Text('Profile updated')));
      navigator.pop(true);
    } catch (e) {
      debugPrint('Failed to update profile: $e');
      messenger.showSnackBar(SnackBar(content: Text('Update failed: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<bool> _reauthenticateWithPassword(String password) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || user.email == null) return false;
      final cred = EmailAuthProvider.credential(email: user.email!, password: password);
      await user.reauthenticateWithCredential(cred);
      return true;
    } catch (e) {
      debugPrint('Reauth failed: $e');
      return false;
    }
  }

  // Note: inline reauthentication is now handled via the current-password field

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    _currentPassCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final avatar = _imageFile != null
        ? FileImage(_imageFile!)
        : (_user?.photoURL != null ? NetworkImage(_user!.photoURL!) : null) as ImageProvider?;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        backgroundColor: theme.scaffoldBackgroundColor,
        foregroundColor: theme.colorScheme.onSurface,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          // ensure we add bottom padding when keyboard is open so button won't be hidden
          padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 20),
          child: Column(
            children: [
              Center(
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    CircleAvatar(radius: 48, backgroundImage: avatar, backgroundColor: theme.colorScheme.surface),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: GestureDetector(
                        onTap: () async {
                          // show options
                          final sel = await showModalBottomSheet<int>(context: context, builder: (ctx) {
                            return SafeArea(
                              child: Column(mainAxisSize: MainAxisSize.min, children: [
                                ListTile(leading: const Icon(Icons.camera_alt), title: const Text('Take photo'), onTap: () => Navigator.pop(ctx, 1)),
                                ListTile(leading: const Icon(Icons.photo_library), title: const Text('Choose from gallery'), onTap: () => Navigator.pop(ctx, 2)),
                                ListTile(leading: const Icon(Icons.close), title: const Text('Cancel'), onTap: () => Navigator.pop(ctx, 0)),
                              ]),
                            );
                          });
                          if (sel == 1) await _pick(ImageSource.camera);
                          if (sel == 2) await _pick(ImageSource.gallery);
                        },
                        child: CircleAvatar(
                          radius: 18,
                          backgroundColor: theme.colorScheme.primary,
                          child: Icon(Icons.camera_alt, color: theme.colorScheme.onPrimary, size: 18),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Form(
                key: _formKey,
                child: Column(children: [
                  // Name
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(labelText: 'Name'),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Enter a name' : null,
                  ),
                  const SizedBox(height: 12),
                  // Email (single field with tooltip)
                  TextFormField(
                    controller: _emailCtrl,
                    decoration: InputDecoration(
                      labelText: 'Email',
                      suffixIcon: Tooltip(
                        message: 'Changing your email sends a verification link to the new address',
                        child: const Icon(Icons.info_outline, size: 20),
                      ),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null; // allow empty to leave unchanged
                      final email = v.trim();
                      final emailReg = RegExp(r"^[^@\s]+@[^@\s]+\.[^@\s]+$");
                      return emailReg.hasMatch(email) ? null : 'Enter a valid email';
                    },
                  ),
                  const SizedBox(height: 12),
                  // Current password (required when changing email/password)
                  TextFormField(
                    controller: _currentPassCtrl,
                    obscureText: _obscureCurrent,
                    decoration: InputDecoration(
                      labelText: 'Current password',
                      hintText: 'Required to change email or password',
                      helperText: 'We require your current password for security before changing email or password.',
                      helperStyle: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.7)),
                      suffixIcon: IconButton(
                        icon: Icon(_obscureCurrent ? Icons.visibility_off : Icons.visibility),
                        onPressed: () => setState(() => _obscureCurrent = !_obscureCurrent),
                      ),
                    ),
                    validator: (v) {
                      // validation enforced only if user attempts to change email/password
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  // New password
                  TextFormField(
                    controller: _newPassCtrl,
                    obscureText: _obscureNew,
                    decoration: InputDecoration(
                      labelText: 'New password',
                      suffixIcon: IconButton(
                        icon: Icon(_obscureNew ? Icons.visibility_off : Icons.visibility),
                        onPressed: () => setState(() => _obscureNew = !_obscureNew),
                      ),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return null; // optional
                      if (v.length < 6) return 'Password must be at least 6 characters';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  // Confirm password
                  TextFormField(
                    controller: _confirmPassCtrl,
                    obscureText: _obscureNew,
                    decoration: const InputDecoration(labelText: 'Confirm password'),
                    validator: (v) {
                      final newPass = _newPassCtrl.text.trim();
                      if (newPass.isEmpty) return null;
                      if (v == null || v.trim() != newPass) return 'Passwords do not match';
                      return null;
                    },
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _save,
                      child: _loading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Save'),
                    ),
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
