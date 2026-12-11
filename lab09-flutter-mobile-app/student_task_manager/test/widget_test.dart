import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:student_task_manager/main.dart';

void main() {
  testWidgets('shows the title and the empty state on launch', (tester) async {
    await tester.pumpWidget(const TaskManagerApp());

    expect(find.text('Student Task Manager'), findsOneWidget);
    expect(find.text('No tasks available'), findsOneWidget);
    expect(find.text('Total Tasks: 0'), findsOneWidget);
  });

  testWidgets('empty tasks are not added', (tester) async {
    await tester.pumpWidget(const TaskManagerApp());

    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.text('Add Task'));
    await tester.pump();

    expect(find.byType(ListTile), findsNothing);
    expect(find.text('No tasks available'), findsOneWidget);
  });

  testWidgets('adds tasks, updates the counter and removes a task', (
    tester,
  ) async {
    await tester.pumpWidget(const TaskManagerApp());

    for (final task in ['Study Flutter', 'Finish Lab 09', 'Revise Dart']) {
      await tester.enterText(find.byType(TextField), task);
      await tester.tap(find.text('Add Task'));
      await tester.pump();
    }

    expect(find.text('Study Flutter'), findsOneWidget);
    expect(find.text('Finish Lab 09'), findsOneWidget);
    expect(find.text('Revise Dart'), findsOneWidget);
    expect(find.text('Total Tasks: 3'), findsOneWidget);
    expect(find.text('Task added successfully'), findsWidgets);
    expect(find.text('No tasks available'), findsNothing);

    // The field is cleared after adding.
    final TextField field = tester.widget(find.byType(TextField));
    expect(field.controller!.text, isEmpty);

    await tester.tap(find.byIcon(Icons.delete).first);
    await tester.pump();

    expect(find.text('Study Flutter'), findsNothing);
    expect(find.text('Total Tasks: 2'), findsOneWidget);
  });
}
