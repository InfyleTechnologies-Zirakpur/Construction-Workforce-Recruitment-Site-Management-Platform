import 'package:dio/dio.dart';

import '../../core/api/api_client.dart';
import '../../core/models/models.dart';

mixin WorkerFeedRepositoryMixin {
  ApiClient get client;
  Future<String?> getCurrentUserId();

  /// Unified Job Seeker home feed (GET /posts/worker-feed):
  /// returns latest company & subcontractor jobs + latest posts sorted newest-first.
  Future<Map<String, dynamic>> fetchWorkerHomeFeed({
    int jobLimit = 20,
    int postLimit = 20,
    String? search,
    String? location,
    String? tag,
  }) async {
    final currentUserId = await getCurrentUserId();
    try {
      final response = await client.dio.get(
        '/posts/worker-feed',
        queryParameters: {
          'jobLimit': jobLimit,
          'postLimit': postLimit,
          if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
          if (location != null && location.trim().isNotEmpty)
            'location': location.trim(),
          if (tag != null && tag.trim().isNotEmpty) 'tag': tag.trim(),
        },
      );
      final payload = response.data;
      final d = payload is Map ? (payload['data'] ?? payload) : payload;
      if (d is Map) {
        final jobsRaw = (d['jobs'] is List) ? (d['jobs'] as List) : const [];
        final postsRaw = (d['posts'] is List) ? (d['posts'] as List) : const [];
        final itemsRaw =
            (d['feedItems'] is List) ? (d['feedItems'] as List) : const [];

        final jobs = jobsRaw
            .whereType<Map>()
            .map((e) => Job.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        final posts = postsRaw
            .whereType<Map>()
            .map((e) => FeedPost.fromJson(
                  Map<String, dynamic>.from(e),
                  currentUserId: currentUserId,
                ))
            .toList();

        final feedItems = <Map<String, dynamic>>[];
        for (final entry in itemsRaw.whereType<Map>()) {
          final type = (entry['type'] ?? '').toString();
          final itemData = entry['data'];
          if (itemData is! Map) continue;
          final map = Map<String, dynamic>.from(itemData);
          feedItems.add({
            'type': type,
            'createdAt': entry['createdAt'] ?? map['createdAt'],
            'data': type == 'post'
                ? FeedPost.fromJson(map, currentUserId: currentUserId)
                : Job.fromJson(map),
          });
        }

        if (feedItems.isEmpty && (jobs.isNotEmpty || posts.isNotEmpty)) {
          feedItems.addAll(_mergeWorkerFeedItems(jobs, posts));
        }

        return {
          'jobs': jobs,
          'posts': posts,
          'feedItems': feedItems,
        };
      }
    } on DioException catch (e) {
      if (e.response?.statusCode != 404) rethrow;
    }

    // Fallback if backend hasn't been rebuilt with /posts/worker-feed yet
    final results = await Future.wait([
      client.dio
          .get('/jobs', queryParameters: {'page': 1, 'limit': jobLimit})
          .then<List<Job>>((r) {
        final p = r.data;
        final rawItems = p is Map
            ? ((p['data'] is Map ? p['data']['items'] : p['data']) ??
                p['items'] ??
                const [])
            : const [];
        if (rawItems is List) {
          return rawItems
              .whereType<Map>()
              .map((e) => Job.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
        return <Job>[];
      }).catchError((_) => <Job>[]),
      fetchPosts(page: 1, limit: postLimit, search: search, tag: tag)
          .catchError((_) => <String, dynamic>{'items': <FeedPost>[]}),
    ]);

    final jobs = results[0] as List<Job>;
    final postRes = results[1] as Map<String, dynamic>;
    final posts = (postRes['items'] as List<FeedPost>?) ?? <FeedPost>[];
    return {
      'jobs': jobs,
      'posts': posts,
      'feedItems': _mergeWorkerFeedItems(jobs, posts),
    };
  }

  List<Map<String, dynamic>> _mergeWorkerFeedItems(
    List<Job> jobs,
    List<FeedPost> posts,
  ) {
    final merged = <Map<String, dynamic>>[
      ...jobs.map((j) => {
            'type': 'job',
            'createdAt': j.createdAt ?? '',
            'data': j,
          }),
      ...posts.map((p) => {
            'type': 'post',
            'createdAt': p.createdAt.toIso8601String(),
            'data': p,
          }),
    ];
    merged.sort((a, b) {
      final dtA = DateTime.tryParse(a['createdAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final dtB = DateTime.tryParse(b['createdAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      return dtB.compareTo(dtA);
    });
    return merged;
  }

  Future<Map<String, dynamic>> fetchPosts({
    int page = 1,
    int limit = 10,
    String? search,
    String? tag,
    String? authorId,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'limit': limit,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (tag != null && tag.trim().isNotEmpty) 'tag': tag.trim(),
      if (authorId != null && authorId.trim().isNotEmpty) 'authorId': authorId.trim(),
    };

    final response = await client.dio.get('/posts', queryParameters: queryParams);
    final payload = response.data;
    List rawItems = [];
    int total = 0;
    int totalPages = 1;

    if (payload is Map) {
      final data = payload['data'];
      if (data is Map) {
        if (data['items'] is List) rawItems = data['items'];
        total = (data['total'] as num?)?.toInt() ?? rawItems.length;
        totalPages = (data['totalPages'] as num?)?.toInt() ?? 1;
      } else if (data is List) {
        rawItems = data;
      } else if (payload['items'] is List) {
        rawItems = payload['items'];
      }
    }

    final currentUserId = await getCurrentUserId();
    final posts = rawItems
        .whereType<Map>()
        .map((item) => FeedPost.fromJson(Map<String, dynamic>.from(item), currentUserId: currentUserId))
        .toList();

    return {
      'items': posts,
      'total': total,
      'page': page,
      'limit': limit,
      'totalPages': totalPages,
    };
  }

  /// 2. Get Post Detail (GET /posts/:id)
  Future<FeedPost> getPostDetail(String id) async {
    final response = await client.dio.get('/posts/$id');
    final payload = response.data;
    final data = payload is Map ? (payload['data'] ?? payload) : payload;
    final currentUserId = await getCurrentUserId();
    return FeedPost.fromJson(Map<String, dynamic>.from(data), currentUserId: currentUserId);
  }

  /// 3. Create Post (POST /posts)
  Future<FeedPost> createPost({
    required String title,
    required String description,
    String? location,
    List<String>? tags,
    List<String>? photos,
    String? coverPhoto,
    double? latitude,
    double? longitude,
    String visibility = 'PUBLIC',
  }) async {
    final body = <String, dynamic>{
      'title': title,
      'description': description,
      if (location != null && location.isNotEmpty) 'location': location,
      if (tags != null && tags.isNotEmpty) 'tags': tags,
      if (photos != null && photos.isNotEmpty) 'photos': photos,
      if (coverPhoto != null && coverPhoto.isNotEmpty) 'coverPhoto': coverPhoto,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      'visibility': visibility,
    };

    final response = await client.dio.post('/posts', data: body);
    final payload = response.data;
    final data = payload is Map ? (payload['data'] ?? payload) : payload;
    return FeedPost.fromJson(Map<String, dynamic>.from(data));
  }

  /// 4. Update Post (PATCH /posts/:id)
  Future<FeedPost> updatePost(String id, {String? description, String? location, String? title}) async {
    final body = <String, dynamic>{
      if (title != null && title.isNotEmpty) 'title': title,
      if (description != null && description.isNotEmpty) 'description': description,
      if (location != null && location.isNotEmpty) 'location': location,
    };

    final response = await client.dio.patch('/posts/$id', data: body);
    final payload = response.data;
    final data = payload is Map ? (payload['data'] ?? payload) : payload;
    return FeedPost.fromJson(Map<String, dynamic>.from(data));
  }

  /// 5. Delete Post (Soft Delete) (DELETE /posts/:id)
  Future<void> deletePost(String id) async {
    await client.dio.delete('/posts/$id');
  }

  /// 6. Toggle Like Post (POST /posts/:id/like)
  Future<Map<String, dynamic>> toggleLikePost(String id) async {
    final response = await client.dio.post('/posts/$id/like');
    final payload = response.data;
    final data = payload is Map ? (payload['data'] ?? payload) : payload;
    return {
      'isLiked': data['isLiked'] == true,
      'likesCount': (data['likesCount'] as num?)?.toInt() ?? 0,
    };
  }

  /// 7. Share Post (POST /posts/:id/share)
  Future<int> sharePost(String id) async {
    final response = await client.dio.post('/posts/$id/share');
    final payload = response.data;
    final data = payload is Map ? (payload['data'] ?? payload) : payload;
    return (data['sharesCount'] as num?)?.toInt() ?? 0;
  }

  /// 8. Add Comment to Post (POST /posts/:id/comments)
  Future<PostComment> addComment(String postId, String content) async {
    final res = await addCommentWithCount(postId, content);
    return res['comment'] as PostComment;
  }

  /// Add comment and also return updated backend `commentsCount` if provided.
  Future<Map<String, dynamic>> addCommentWithCount(
    String postId,
    String content,
  ) async {
    final response = await client.dio.post(
      '/posts/$postId/comments',
      data: {'content': content},
    );
    final payload = response.data;
    final data = payload is Map ? (payload['data'] ?? payload) : payload;
    final map = Map<String, dynamic>.from(data as Map);
    final currentUserId = await getCurrentUserId();
    return {
      'comment': PostComment.fromJson(map, currentUserId: currentUserId),
      'commentsCount': (map['commentsCount'] as num?)?.toInt(),
    };
  }

  /// Delete own comment (DELETE /posts/:postId/comments/:commentId)
  Future<int?> deleteComment(String postId, String commentId) async {
    final response = await client.dio.delete('/posts/$postId/comments/$commentId');
    final payload = response.data;
    final data = payload is Map ? (payload['data'] ?? payload) : payload;
    if (data is Map) {
      return (data['commentsCount'] as num?)?.toInt();
    }
    return null;
  }

  /// 9. List Comments for Post (GET /posts/:id/comments)
  Future<Map<String, dynamic>> fetchComments(String postId, {int page = 1, int limit = 10}) async {
    final response = await client.dio.get('/posts/$postId/comments', queryParameters: {
      'page': page,
      'limit': limit,
    });
    final payload = response.data;
    List rawItems = [];
    int total = 0;
    int totalPages = 1;

    if (payload is Map) {
      final data = payload['data'];
      if (data is Map) {
        if (data['items'] is List) rawItems = data['items'];
        total = (data['total'] as num?)?.toInt() ?? rawItems.length;
        totalPages = (data['totalPages'] as num?)?.toInt() ?? 1;
      } else if (data is List) {
        rawItems = data;
      } else if (payload['items'] is List) {
        rawItems = payload['items'];
      }
    }

    final currentUserId = await getCurrentUserId();
    final comments = rawItems
        .whereType<Map>()
        .map((item) => PostComment.fromJson(Map<String, dynamic>.from(item), currentUserId: currentUserId))
        .toList();

    return {
      'items': comments,
      'total': total,
      'page': page,
      'limit': limit,
      'totalPages': totalPages,
    };
  }
}
