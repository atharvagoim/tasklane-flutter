import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../api.dart';
import '../art.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/birth_date.dart';

/// A welcome screen first, then the form on a sheet over the picture.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.api, required this.onSignedIn});
  final Api api;
  final VoidCallback onSignedIn;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String _birth = '';
  bool _started = false;
  bool _register = false;
  bool _busy = false;
  bool _hidden = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _open(bool register) => setState(() {
        _started = true;
        _register = register;
      });

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await widget.api.post(_register ? '/auth/register' : '/auth/login', {
        if (_register) 'name': _name.text.trim(),
        if (_register) 'birthDate': _birth,
        'email': _email.text.trim(),
        'password': _password.text,
      });
      if (mounted) widget.onSignedIn();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_started,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _started = false);
      },
      child: AnnotatedRegion(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: blue,
          body: Stack(children: [
            const Positioned(right: -130, bottom: -110, child: _Circle(440)),
            const Positioned(left: -110, top: 280, child: _Circle(260)),
            SafeArea(bottom: false, child: _started ? _sheet(context) : _welcome()),
          ]),
        ),
      ),
    );
  }

  Widget _welcome() {
    const white = TextStyle(color: Colors.white);
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: IntrinsicHeight(
            child: Padding(
              padding: EdgeInsets.fromLTRB(24, 26, 24, 24 + MediaQuery.paddingOf(context).bottom),
              child: Column(children: [
                Text('Tasklane', style: white.copyWith(fontSize: 21, fontWeight: FontWeight.w700)),
                const SizedBox(height: 40),
                FittedBox(child: Text('Let’s Get Started', style: white.copyWith(fontSize: 44, fontWeight: FontWeight.w600, letterSpacing: -1.5))),
                const SizedBox(height: 10),
                Text('Plan your day, track your deadlines and let AI do the typing.',
                    textAlign: TextAlign.center, style: white.copyWith(fontSize: 17, height: 1.45)),
                const Spacer(),
                SvgPicture.string(sceneSvg, height: 260),
                const Spacer(),
                Pill('Sign Up', color: lime, height: 54, wide: true, onTap: () => _open(true)),
                const SizedBox(height: 12),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Text('Already have an account?', style: white),
                  TextButton(
                    onPressed: () => _open(false),
                    child: const Text('Sign In', style: TextStyle(color: lime, fontWeight: FontWeight.w700)),
                  ),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sheet(BuildContext context) {
    final c = Palette.of(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
        child: Stack(alignment: Alignment.center, children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => _started = false),
              icon: const AppIcon('left', color: Colors.white),
              label: const Text('Back', style: TextStyle(color: Colors.white)),
            ),
          ),
          const Text('Tasklane', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w700)),
        ]),
      ),
      if (!keyboard) SvgPicture.string(sceneSvg, height: 160),
      const SizedBox(height: 8),
      Expanded(
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(color: c.paper, borderRadius: const BorderRadius.vertical(top: Radius.circular(36))),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(24, 28, 24, 28 + MediaQuery.paddingOf(context).bottom),
            child: Form(
              key: _form,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(_register ? 'Create your account' : 'Welcome back', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w600)),
                Text(_register ? 'It takes less than a minute.' : 'Sign in to see your tasks.', style: TextStyle(color: c.muted)),
                const SizedBox(height: 18),
                if (_register)
                  Labelled(
                    'Full name',
                    TextFormField(
                      controller: _name,
                      maxLength: 80,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(hintText: 'Your name', counterText: ''),
                      validator: (v) => v!.trim().isEmpty ? 'Enter your name' : null,
                    ),
                  ),
                Labelled(
                  'Email',
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    decoration: const InputDecoration(hintText: 'you@email.com'),
                    validator: (v) => v!.contains('@') ? null : 'Enter a valid email',
                  ),
                ),
                Labelled(
                  'Password',
                  TextFormField(
                    controller: _password,
                    obscureText: _hidden,
                    onFieldSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      hintText: _register ? 'At least 8 characters' : 'Your password',
                      suffixIcon: IconButton(
                        tooltip: _hidden ? 'Show password' : 'Hide password',
                        icon: AppIcon(_hidden ? 'eye' : 'eyeOff', color: c.muted),
                        onPressed: () => setState(() => _hidden = !_hidden),
                      ),
                    ),
                    validator: (v) => v!.length < (_register ? 8 : 1)
                        ? (_register ? 'At least 8 characters' : 'Enter your password')
                        : null,
                  ),
                ),
                if (_register) BirthDateField(value: _birth, onChanged: (v) => setState(() => _birth = v)),
                const SizedBox(height: 4),
                Pill(_busy ? 'One moment…' : (_register ? 'Sign Up' : 'Sign In'),
                    color: lime, height: 54, wide: true, onTap: _busy ? null : _submit),
                TextButton(
                  onPressed: _busy ? null : () => _open(!_register),
                  child: Text(_register ? 'Already have an account? Sign In' : 'Don’t have an account? Sign Up'),
                ),
              ]),
            ),
          ),
        ),
      ),
    ]);
  }
}

class _Circle extends StatelessWidget {
  const _Circle(this.size);
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0x14FFFFFF)),
      );
}
