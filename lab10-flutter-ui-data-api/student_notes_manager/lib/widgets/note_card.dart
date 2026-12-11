import 'package:flutter/material.dart';

import '../models/note.dart';

/// Reusable card that displays one saved note.
class NoteCard extends StatelessWidget {
  const NoteCard({super.key, required this.note, this.onDelete});

  final Note note;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: colors.primaryContainer,
                foregroundColor: colors.onPrimaryContainer,
                child: const Icon(Icons.sticky_note_2_outlined),
              ),
              title: Text(note.title, style: text.titleMedium),
              subtitle: Text(note.category),
              trailing: onDelete == null
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.delete_outline),
                      color: colors.error,
                      tooltip: 'Delete note',
                      onPressed: onDelete,
                    ),
            ),
            const SizedBox(height: 8),
            Text(note.description, style: text.bodyLarge),
          ],
        ),
      ),
    );
  }
}
