import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'backend/config/app_config.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(SmctiApp(
    initialize: AppConfig.isConfigured ? _initialize : null,
    configured: AppConfig.isConfigured,
  ));
}

Future<void> _initialize() async {
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabasePublishableKey,
  );
}
