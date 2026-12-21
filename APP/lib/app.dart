import 'package:material_ui/material_ui.dart';

import 'frontend/screens/login/login_screen.dart';

class SmctiApp extends StatelessWidget {
  const SmctiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SMCTI Smart Event Attendance',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1565C0)),
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}
