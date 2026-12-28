import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'frontend/screens/onboarding/onboarding_screen.dart';
import 'frontend/screens/splash/splash_screen.dart';

class SmctiApp extends StatefulWidget {
  const SmctiApp({super.key, this.initialize, this.configured = true});

  final Future<void> Function()? initialize;
  final bool configured;

  @override
  State<SmctiApp> createState() => _SmctiAppState();
}

class _SmctiAppState extends State<SmctiApp> {
  final _introFinished = Completer<void>();
  final _initFinished = Completer<void>();
  var _initStarted = false;
  late final Future<void> _startup = Future.wait<void>([
    _introFinished.future,
    if (widget.initialize != null) _initFinished.future,
  ]).then<void>((_) {});

  void _ensureInitialized(BuildContext context) {
    if (_initStarted ||
        widget.initialize == null ||
        MediaQuery.sizeOf(context).isEmpty) {
      return;
    }
    _initStarted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.sync(widget.initialize!).then(
        (_) {
          if (!_initFinished.isCompleted) _initFinished.complete();
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!_initFinished.isCompleted) {
            _initFinished.completeError(error, stackTrace);
          }
        },
      );
    });
  }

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
          _ensureInitialized(context);
          if (snapshot.connectionState != ConnectionState.done) {
            return SplashScreen(onFinished: () => _introFinished.complete());
          }
          if (widget.configured && !snapshot.hasError) {
            return const OnboardingScreen();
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
