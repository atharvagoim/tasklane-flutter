import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../api.dart';
import '../art.dart';
import '../main.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/birth_date.dart';
import '../widgets/task_card.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.api, required this.onSignedOut});
  final Api api;
  final VoidCallback onSignedOut;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _profileForm = GlobalKey<FormState>();
  final _passwordForm = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _emailPassword = TextEditingController();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _again = TextEditingController();
  Map<String, dynamic>? _user;
  Uint8List? _photo;
  String _birth = '';
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _email.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    for (final c in [_name, _email, _emailPassword, _current, _next, _again]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _emailChanged => _user != null && _email.text.trim().toLowerCase() != _user!['email'];

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final user = (await widget.api.get('/auth/me'))['user'] as Map<String, dynamic>;
      if (!mounted) return;
      _name.text = user['name'] as String;
      _birth = user['birthDate'] as String? ?? '';
      _user = user;
      _email.text = user['email'] as String;
      if (user['avatarAt'] != null) _photo = Uint8List.fromList(await widget.api.avatar());
      if (mounted) setState(() {});
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _run(Future<void> Function() action, [String? done]) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted && done != null) showMessage(context, done);
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e);
    } catch (_) {
      if (mounted) showMessage(context, 'That did not work. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickPhoto() => _run(() async {
        final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 256, maxHeight: 256, imageQuality: 75);
        if (file == null) return;
        final bytes = await file.readAsBytes();
        final result = await widget.api.put('/auth/me/avatar', {'image': base64Encode(bytes)});
        if (!mounted) return;
        _user = result['user'] as Map<String, dynamic>;
        _photo = bytes;
      });

  Future<void> _removePhoto() => _run(() async {
        _user = (await widget.api.delete('/auth/me/avatar'))['user'] as Map<String, dynamic>;
        _photo = null;
      });

  void _saveProfile() {
    if (!_profileForm.currentState!.validate()) return;
    _run(() async {
      final result = await widget.api.patch('/auth/me', {
        'name': _name.text.trim(),
        'email': _email.text.trim(),
        'birthDate': _birth,
        if (_emailChanged) 'currentPassword': _emailPassword.text,
      });
      if (!mounted) return;
      _user = result['user'] as Map<String, dynamic>;
      _email.text = _user!['email'] as String;
      _emailPassword.clear();
    }, 'Saved');
  }

  void _changePassword() {
    if (!_passwordForm.currentState!.validate()) return;
    _run(() async {
      await widget.api.put('/auth/password', {'currentPassword': _current.text, 'newPassword': _next.text});
      for (final c in [_current, _next, _again]) {
        c.clear();
      }
    }, 'Password updated');
  }

  Future<void> _logout() async {
    try {
      await widget.api.post('/auth/logout');
    } on ApiException {
      // Offline: forgetting the session on this phone still logs out.
    }
    await widget.api.clearSession();
    if (mounted) widget.onSignedOut();
  }

  Widget _secret(TextEditingController controller, String label, String? Function(String) check) => Labelled(
        label,
        TextFormField(controller: controller, obscureText: true, validator: (v) => check(v!)),
      );

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    return Sky(
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
            children: [
              Stack(alignment: Alignment.center, children: [
                Align(alignment: Alignment.centerLeft, child: Pill('Back', icon: 'left', color: c.glass, onTap: () => Navigator.pop(context))),
                const Text('Settings', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
              ]),
              const SizedBox(height: 22),
              if (_error != null) ...[
                Text(_error!, textAlign: TextAlign.center),
                TextButton(onPressed: _load, child: const Text('Try again')),
              ] else if (_user == null)
                const Center(child: CircularProgressIndicator())
              else ...[
                Row(children: [
                  Stack(children: [
                    InkWell(onTap: _busy ? null : _pickPhoto, customBorder: const CircleBorder(), child: Avatar(photo: _photo, size: 72)),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: IgnorePointer(child: RoundButton('camera', label: 'Change photo', color: lime, size: 32)),
                    ),
                  ]),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_user!['name'] as String, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
                      Row(children: [
                        TextButton(onPressed: _busy ? null : _pickPhoto, child: Text(_photo == null ? 'Add photo' : 'Change photo')),
                        if (_photo != null) TextButton(onPressed: _busy ? null : _removePhoto, child: Text('Remove', style: TextStyle(color: c.danger))),
                      ]),
                    ]),
                  ),
                ]),
                const SizedBox(height: 18),
                Glass(
                  child: Form(
                    key: _profileForm,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Labelled(
                        'Full name',
                        TextFormField(controller: _name, validator: (v) => v!.trim().isEmpty ? 'Enter your name' : null),
                      ),
                      Labelled(
                        'Email',
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          validator: (v) => v!.contains('@') ? null : 'Enter a valid email',
                        ),
                      ),
                      BirthDateField(value: _birth, onChanged: (v) => setState(() => _birth = v)),
                      if (_emailChanged) _secret(_emailPassword, 'Current password (to change email)', (v) => v.isEmpty ? 'Enter your current password' : null),
                      Pill('Save details', color: blue, wide: true, onTap: _busy ? null : _saveProfile),
                    ]),
                  ),
                ),
                const SizedBox(height: 14),
                Glass(
                  padding: EdgeInsets.zero,
                  child: Column(children: [
                    SwitchListTile(
                      secondary: AppIcon('moon', color: c.ink),
                      title: const Text('Dark mode', style: TextStyle(fontWeight: FontWeight.w600)),
                      value: c.dark,
                      onChanged: setDarkMode,
                    ),
                    Theme(
                      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        leading: AppIcon('lock', color: c.ink),
                        title: const Text('Change password', style: TextStyle(fontWeight: FontWeight.w600)),
                        childrenPadding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
                        maintainState: true,
                        children: [
                          Form(
                            key: _passwordForm,
                            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                              _secret(_current, 'Current password', (v) => v.isEmpty ? 'Enter your current password' : null),
                              _secret(_next, 'New password', (v) => v.length < 8 ? 'At least 8 characters' : null),
                              _secret(_again, 'Confirm new password', (v) => v != _next.text ? 'New passwords do not match' : null),
                              Pill('Update password', color: blue, wide: true, onTap: _busy ? null : _changePassword),
                            ]),
                          ),
                        ],
                      ),
                    ),
                  ]),
                ),
              ],
              const SizedBox(height: 18),
              Pill('Log out', icon: 'logout', color: c.glass, textColor: c.danger, wide: true, onTap: _logout),
            ],
          ),
        ),
      ),
    );
  }
}
