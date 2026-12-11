import 'package:flutter/material.dart';

import '../widgets/task_item.dart';

class TaskHomePage extends StatefulWidget {
  const TaskHomePage({super.key});

  @override
  State<TaskHomePage> createState() => _TaskHomePageState();
}

class _TaskHomePageState extends State<TaskHomePage> {
  final TextEditingController _taskController = TextEditingController();

  // The screen's state: a list of task names.
  final List<String> _tasks = [];

  void _addTask() {
    final String taskName = _taskController.text.trim();

    if (taskName.isEmpty) {
      return; // ignore empty input
    }

    setState(() {
      _tasks.add(taskName); // change the state
    });

    _taskController.clear(); // reset the field

    // Task 10: user feedback
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Task added successfully'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _removeTask(int index) {
    setState(() {
      _tasks.removeAt(index); // remove by position
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Task removed'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  void dispose() {
    _taskController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Task Manager'),
        backgroundColor: colors.primaryContainer,
        foregroundColor: colors.onPrimaryContainer,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Task 11 improvement: welcome heading
            Text('Welcome back!', style: text.headlineSmall),
            const SizedBox(height: 4),
            Text(
              'Plan your study tasks for today.',
              style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),

            // Task 11 improvement: input area grouped in a Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _taskController,
                        decoration: const InputDecoration(
                          labelText: 'Task name',
                          hintText: 'Enter a task',
                          prefixIcon: Icon(Icons.edit_note),
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: _addTask,
                      child: const Text('Add Task'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Quick Practical Challenge: live task counter (derived from _tasks)
            Align(
              alignment: Alignment.centerLeft,
              child: Chip(
                avatar: Icon(Icons.checklist, color: colors.primary),
                label: Text('Total Tasks: ${_tasks.length}'),
              ),
            ),
            const SizedBox(height: 8),

            // Task 08: empty state or the task list
            Expanded(
              child: _tasks.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.inbox_outlined,
                            size: 96,
                            color: colors.primary.withValues(alpha: 0.25),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No tasks available',
                            style: text.titleMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _tasks.length,
                      itemBuilder: (context, index) {
                        return TaskItem(
                          number: index + 1,
                          title: _tasks[index],
                          onDelete: () => _removeTask(index),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
