import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/post.dart';

/// Service layer: all networking lives here, not in the UI.
class ApiService {
  ApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<Post>> fetchPosts() async {
    final Uri url = Uri.parse('https://jsonplaceholder.typicode.com/posts');
    final http.Response response = await _client
        .get(url)
        .timeout(const Duration(seconds: 15));

    if (response.statusCode == 200) {
      final List<dynamic> jsonData = jsonDecode(response.body);
      return jsonData.map((item) => Post.fromJson(item)).toList();
    }
    throw Exception('Unable to load data (HTTP ${response.statusCode})');
  }
}
