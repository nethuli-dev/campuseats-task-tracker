import 'package:flutter/material.dart';

import '../models/note.dart';
import '../services/local_storage_service.dart';
import '../widgets/note_card.dart';
import '../widgets/state_views.dart';

class SavedNotesScreen extends StatefulWidget {
  const SavedNotesScreen({super.key});

  @override
  State<SavedNotesScreen> createState() => _SavedNotesScreenState();
}

class _SavedNotesScreenState extends State<SavedNotesScreen> {
  final LocalStorageService _storage = LocalStorageService();
  Note? _savedNote;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final note = await _storage.loadNote();
    if (!mounted) return;
    setState(() {
      _savedNote = note;
      _isLoading = false;
    });
  }

  Future<void> _delete() async {
    await _storage.deleteNote();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Saved note deleted')));
    setState(() => _isLoading = true);
    await _load(); // refresh the screen
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (_isLoading) {
      body = const Center(child: CircularProgressIndicator()); // loading
    } else if (_savedNote == null) {
      body = const EmptyView(
        icon: Icons.folder_off_outlined,
        message: 'No saved data',
      ); // empty
    } else {
      body = SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: NoteCard(note: _savedNote!, onDelete: _delete),
          ),
        ),
      ); // success
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Saved Notes')),
      body: SafeArea(child: body),
    );
  }
}
