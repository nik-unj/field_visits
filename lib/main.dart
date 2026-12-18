import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/sync_client.dart';
import 'data/visit_repository.dart';
import 'data/visit_store.dart';
import 'ui/today_screen.dart';
import 'ui/visits_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final preferences = await SharedPreferences.getInstance();
  final store = VisitStore(preferences);
  final syncClient = StubSyncClient(online: store.hasSignal);
  final repository = VisitRepository(store: store, syncClient: syncClient);
  final controller = VisitsController(
    repository: repository,
    syncClient: syncClient,
    store: store,
  );

  runApp(FieldVisitsApp(controller: controller));

  // Visits left unsynced last time get another try when the phone has signal.
  if (syncClient.online) {
    unawaited(controller.uploadPendingVisits());
  }
}

class FieldVisitsApp extends StatelessWidget {
  final VisitsController controller;

  const FieldVisitsApp({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF1B6B45),
    );

    return MaterialApp(
      title: 'Field Visits',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: colorScheme,
        scaffoldBackgroundColor: const Color(0xFFF3F0E8),
        useMaterial3: true,
        appBarTheme: AppBarTheme(
          backgroundColor: const Color(0xFFF3F0E8),
          foregroundColor: colorScheme.onSurface,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Color(0xFF1B6B45),
          foregroundColor: Colors.white,
        ),
      ),
      home: TodayScreen(controller: controller),
    );
  }
}
