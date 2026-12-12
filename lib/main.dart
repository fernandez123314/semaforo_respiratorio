import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/services/app_settings_controller.dart';
import 'core/services/preferences_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    final SharedPreferences preferences = await SharedPreferences.getInstance();

    runApp(
      ProviderScope(
        overrides: [
          preferencesServiceProvider.overrideWithValue(
            SharedPreferencesService(preferences),
          ),
        ],
        child: const SemaforoApp(),
      ),
    );
  } catch (_) {
    runApp(const _StartupFailureApp());
  }
}

class _StartupFailureApp extends StatelessWidget {
  const _StartupFailureApp();

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'No pudimos iniciar la aplicación. Reinicia e inténtalo de nuevo.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
