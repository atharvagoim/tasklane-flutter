import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'api.dart';
import 'screens/auth_screen.dart';
import 'screens/shell.dart';
import 'theme.dart';

/// Light or dark, chosen in Settings.
final themeMode = ValueNotifier(ThemeMode.light);
const _themeStorage = FlutterSecureStorage();

Future<void> setDarkMode(bool dark) async {
  themeMode.value = dark ? ThemeMode.dark : ThemeMode.light;
  try {
    await _themeStorage.write(key: 'theme', value: dark ? 'dark' : 'light');
  } catch (_) {
    // The choice still applies until the app is closed.
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    if (await _themeStorage.read(key: 'theme') == 'dark') themeMode.value = ThemeMode.dark;
  } catch (_) {}
  runApp(TasklaneApp(api: Api(SecureSessionStore())));
}

class TasklaneApp extends StatefulWidget {
  const TasklaneApp({super.key, required this.api});
  final Api api;

  @override
  State<TasklaneApp> createState() => _TasklaneAppState();
}

class _TasklaneAppState extends State<TasklaneApp> {
  final _navigator = GlobalKey<NavigatorState>();
  bool _ready = false;
  bool _signedIn = false;

  @override
  void initState() {
    super.initState();
    widget.api.onSignedOut = () => _setSignedIn(false);
    _restore();
  }

  Future<void> _restore() async {
    try {
      await widget.api.restore();
    } catch (_) {
      // Unreadable storage (for example after a device restore): log in again.
    }
    if (mounted) {
      setState(() {
        _ready = true;
        _signedIn = widget.api.hasSession;
      });
    }
  }

  void _setSignedIn(bool value) {
    // Close any screen or panel on top, so nothing of the old account stays visible.
    _navigator.currentState?.popUntil((route) => route.isFirst);
    setState(() => _signedIn = value);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: themeMode,
        builder: (context, mode, _) => MaterialApp(
          title: 'Tasklane',
          debugShowCheckedModeBanner: false,
          navigatorKey: _navigator,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: mode,
          home: !_ready
              ? const Scaffold(backgroundColor: blue, body: Center(child: CircularProgressIndicator(color: lime)))
              : _signedIn
                  ? Shell(api: widget.api, onSignedOut: () => _setSignedIn(false))
                  : AuthScreen(api: widget.api, onSignedIn: () => _setSignedIn(true)),
        ),
      );
}
