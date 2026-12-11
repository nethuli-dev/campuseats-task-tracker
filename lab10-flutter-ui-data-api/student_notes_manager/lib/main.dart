import 'package:flutter/material.dart';

import 'screens/api_data_screen.dart';
import 'screens/device_feature_screen.dart';
import 'screens/home_screen.dart';
import 'screens/note_form_screen.dart';
import 'screens/saved_notes_screen.dart';

void main() {
  runApp(const NotesApp());
}

class NotesApp extends StatelessWidget {
  const NotesApp({super.key});

  static const Color _seed = Colors.teal;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Student Notes Manager',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: _seed),
        useMaterial3: true,
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: _seed,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
        ),
      ),
      // Task 03: named routes
      initialRoute: '/',
      routes: {
        '/': (context) => const HomeScreen(),
        '/add-note': (context) => const NoteFormScreen(),
        '/saved-notes': (context) => const SavedNotesScreen(),
        '/api-data': (context) => const ApiDataScreen(),
        '/device-feature': (context) => const DeviceFeatureScreen(),
      },
    );
  }
}
