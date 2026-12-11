import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:student_notes_manager/main.dart';
import 'package:student_notes_manager/screens/api_data_screen.dart';
import 'package:student_notes_manager/services/api_service.dart';

Widget _wrap(Widget child) => MaterialApp(home: child);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('home shows four destinations and navigates + back', (
    tester,
  ) async {
    await tester.pumpWidget(const NotesApp());

    for (final label in [
      'Add Note',
      'Saved Notes',
      'API Data',
      'Device Feature',
    ]) {
      expect(find.text(label), findsOneWidget);
    }

    await tester.tap(find.text('Device Feature'));
    await tester.pumpAndSettle();
    expect(find.text('Open flutter.dev'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Student Notes Manager'), findsOneWidget);
  });

  testWidgets('home has no overflow on a 360x740 phone', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const NotesApp());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Device Feature'), findsOneWidget);
  });

  testWidgets('form validates, saves to storage and clears', (tester) async {
    await tester.pumpWidget(const NotesApp());
    await tester.tap(find.text('Add Note'));
    await tester.pumpAndSettle();

    // Empty submit → validation messages
    await tester.tap(find.text('Save Note'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter a title'), findsOneWidget);
    expect(find.text('Please enter a description'), findsOneWidget);
    expect(find.text('Please choose a category'), findsOneWidget);

    // Too short → second rule
    await tester.enterText(find.widgetWithText(TextFormField, 'Title'), 'ab');
    await tester.tap(find.text('Save Note'));
    await tester.pumpAndSettle();
    expect(
      find.text('Title must contain at least three characters'),
      findsOneWidget,
    );

    // Valid input
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Title'),
      'Revise SE3090',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Description'),
      'Go through lectures 9 and 10',
    );
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exam').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Note'));
    await tester.pumpAndSettle();

    expect(find.text('Note saved successfully'), findsOneWidget);
    expect(find.text('Revise SE3090'), findsNothing); // form cleared

    final prefs = await SharedPreferences.getInstance();
    final saved =
        jsonDecode(prefs.getString('saved_note')!) as Map<String, dynamic>;
    expect(saved['title'], 'Revise SE3090');
    expect(saved['category'], 'Exam');
  });

  testWidgets('saved notes shows the stored note and deletes it', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'saved_note': jsonEncode({
        'title': 'Stored note',
        'description': 'Loaded from shared_preferences',
        'category': 'Study',
      }),
    });
    await tester.pumpWidget(const NotesApp());
    await tester.tap(find.text('Saved Notes'));
    await tester.pumpAndSettle();

    expect(find.text('Stored note'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete note'));
    await tester.pumpAndSettle();
    expect(find.text('No saved data'), findsOneWidget);
  });

  testWidgets('API screen lists posts and persists a favourite', (
    tester,
  ) async {
    final client = MockClient(
      (request) async => http.Response(
        jsonEncode([
          {'userId': 1, 'id': 1, 'title': 'First post', 'body': 'Hello'},
          {'userId': 1, 'id': 2, 'title': 'Second post', 'body': 'World'},
        ]),
        200,
      ),
    );

    await tester.pumpWidget(
      _wrap(ApiDataScreen(apiService: ApiService(client: client))),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget); // loading
    await tester.pumpAndSettle();

    expect(find.text('First post'), findsOneWidget);
    expect(find.text('Second post'), findsOneWidget);

    await tester.tap(find.byTooltip('Mark as favourite').last);
    await tester.pumpAndSettle();
    expect(find.text('Favourite post'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('favourite_post_title'), 'Second post');

    // "Restart": a fresh screen reads the favourite back from storage.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      _wrap(ApiDataScreen(apiService: ApiService(client: client))),
    );
    await tester.pumpAndSettle();
    expect(find.text('Favourite post'), findsOneWidget);
    expect(find.byIcon(Icons.star), findsWidgets);
  });

  testWidgets('API screen shows empty state', (tester) async {
    final client = MockClient((request) async => http.Response('[]', 200));
    await tester.pumpWidget(
      _wrap(ApiDataScreen(apiService: ApiService(client: client))),
    );
    await tester.pumpAndSettle();
    expect(find.text('No data available'), findsOneWidget);
  });

  testWidgets('API screen shows error with Retry that recovers', (
    tester,
  ) async {
    var calls = 0;
    final client = MockClient((request) async {
      calls++;
      if (calls == 1) return http.Response('server down', 500);
      return http.Response(
        jsonEncode([
          {'userId': 1, 'id': 1, 'title': 'Back online', 'body': 'ok'},
        ]),
        200,
      );
    });
    await tester.pumpWidget(
      _wrap(ApiDataScreen(apiService: ApiService(client: client))),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Error:'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Back online'), findsOneWidget);
  });
}
