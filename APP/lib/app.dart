import 'package:material_ui/material_ui.dart';

import 'frontend/screens/login/login_screen.dart';
import 'frontend/screens/splash/splash_screen.dart';

class SmctiApp extends StatefulWidget {
  const SmctiApp({super.key, this.initialize, this.configured = true});

  final Future<void> Function()? initialize;
  final bool configured;

  @override
  State<SmctiApp> createState() => _SmctiAppState();
}

class _SmctiAppState extends State<SmctiApp> {
  late final Future<void> _startup = Future.wait<void>([
    Future<void>.delayed(const Duration(seconds: 2)),
    if (widget.initialize != null) widget.initialize!(),
  ]).then<void>((_) {});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SMCTI Smart Event Attendance',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1565C0)),
        useMaterial3: true,
      ),
      home: FutureBuilder<void>(
        future: _startup,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const SplashScreen();
          }
          if (widget.configured && !snapshot.hasError) {
            return const LoginScreen();
          }
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  snapshot.hasError
                      ? 'Unable to start the student portal. Please reopen the app to try again.'
                      : 'Missing app configuration.\n\n'
                            'Create .env from .env.example and run:\n'
                            'flutter run --dart-define-from-file=.env',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
