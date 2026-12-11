import 'package:flutter/material.dart';

/// Task 11 improvement: each row is a separate, reusable widget.
class TaskItem extends StatelessWidget {
  const TaskItem({
    super.key,
    required this.number,
    required this.title,
    required this.onDelete,
  });

  final int number;
  final String title;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: colors.primaryContainer,
          foregroundColor: colors.onPrimaryContainer,
          child: const Icon(Icons.task_alt),
        ),
        title: Text(title),
        // Task 11 improvement: task numbering
        subtitle: Text('Task #$number'),
        trailing: IconButton(
          icon: const Icon(Icons.delete),
          color: colors.error,
          tooltip: 'Delete task',
          onPressed: onDelete,
        ),
      ),
    );
  }
}
