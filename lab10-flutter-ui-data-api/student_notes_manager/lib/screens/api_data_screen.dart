import 'package:flutter/material.dart';

import '../models/post.dart';
import '../services/api_service.dart';
import '../services/local_storage_service.dart';
import '../widgets/state_views.dart';

class ApiDataScreen extends StatefulWidget {
  const ApiDataScreen({super.key, this.apiService});

  /// Optional so tests can inject a fake HTTP client.
  final ApiService? apiService;

  @override
  State<ApiDataScreen> createState() => _ApiDataScreenState();
}

class _ApiDataScreenState extends State<ApiDataScreen> {
  late final ApiService _api = widget.apiService ?? ApiService();
  final LocalStorageService _storage = LocalStorageService();
  late Future<List<Post>> _postsFuture;
  String? _favouriteTitle;

  @override
  void initState() {
    super.initState();
    _postsFuture = _api.fetchPosts();
    _loadFavourite();
  }

  Future<void> _loadFavourite() async {
    final title = await _storage.loadFavouriteTitle();
    if (!mounted) return;
    setState(() => _favouriteTitle = title);
  }

  void _retry() {
    setState(() {
      _postsFuture = _api.fetchPosts();
    });
  }

  // Quick Practical Challenge: tap the star to mark / unmark a favourite.
  Future<void> _toggleFavourite(Post post) async {
    final String? newValue = _favouriteTitle == post.title ? null : post.title;
    await _storage.saveFavouriteTitle(newValue);
    if (!mounted) return;
    setState(() => _favouriteTitle = newValue);
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('API Data')),
      body: SafeArea(
        child: Column(
          children: [
            if (_favouriteTitle != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Card(
                  color: colors.tertiaryContainer,
                  child: ListTile(
                    leading: Icon(
                      Icons.star,
                      color: colors.onTertiaryContainer,
                    ),
                    title: const Text('Favourite post'),
                    subtitle: Text(_favouriteTitle!),
                  ),
                ),
              ),
            Expanded(
              child: FutureBuilder<List<Post>>(
                future: _postsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return ErrorView(
                      message: 'Error: ${snapshot.error}',
                      onRetry: _retry,
                    );
                  }
                  final List<Post> posts = snapshot.data ?? [];
                  if (posts.isEmpty) {
                    return const EmptyView(
                      icon: Icons.inbox_outlined,
                      message: 'No data available',
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: posts.length,
                    itemBuilder: (context, index) {
                      final Post post = posts[index];
                      final bool isFavourite = post.title == _favouriteTitle;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: colors.primaryContainer,
                            foregroundColor: colors.onPrimaryContainer,
                            child: Text('${post.id}'),
                          ),
                          title: Text(post.title),
                          subtitle: Text(
                            post.body,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: IconButton(
                            tooltip: isFavourite
                                ? 'Remove favourite'
                                : 'Mark as favourite',
                            icon: Icon(
                              isFavourite ? Icons.star : Icons.star_border,
                              color: isFavourite ? Colors.amber : null,
                            ),
                            onPressed: () => _toggleFavourite(post),
                          ),
                        ),
                      );
                    },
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
