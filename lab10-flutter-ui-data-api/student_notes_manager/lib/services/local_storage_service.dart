import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/note.dart';

/// Key-value persistence with shared_preferences.
class LocalStorageService {
  static const String _noteKey = 'saved_note';
  static const String _favouriteKey = 'favourite_post_title';

  Future<void> saveNote(Note note) async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final String jsonValue = jsonEncode(note.toJson());
    await preferences.setString(_noteKey, jsonValue);
  }

  Future<Note?> loadNote() async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final String? jsonValue = preferences.getString(_noteKey);
    if (jsonValue == null) {
      return null;
    }
    return Note.fromJson(jsonDecode(jsonValue));
  }

  Future<void> deleteNote() async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    await preferences.remove(_noteKey);
  }

  // Quick Practical Challenge: the favourite post is one more saved key.
  Future<void> saveFavouriteTitle(String? title) async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    if (title == null) {
      await preferences.remove(_favouriteKey);
    } else {
      await preferences.setString(_favouriteKey, title);
    }
  }

  Future<String?> loadFavouriteTitle() async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    return preferences.getString(_favouriteKey);
  }
}
