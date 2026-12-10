import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../core/api/api_client.dart';
import '../../core/models/models.dart';
import '../repositories/company_repository.dart';
import '../repositories/worker_repository.dart';
import 'worker_blocs.dart';

class FeedCubit extends Cubit<LoadState<List<FeedPost>>> {
  static final List<FeedPost> defaultFeedPosts = [
    FeedPost(
      id: 'post_demo_001',
      authorName: 'Infyle Infra Tech Pvt Ltd',
      authorRole: 'General Contractor',
      authorAvatarUrl: 'https://png.pngtree.com/template/20191014/ourmid/pngtree-building-and-construction-logo-design-template-navy-blue-image_317812.jpg',
      content: 'Successfully completed the foundation concrete pour for Tower B ahead of schedule! Looking for specialized subcontractors for upcoming MEP & finishing work packages. Connect with our site engineering team today. 🏗️✨',
      location: 'Prestige Tech Park, Bengaluru',
      taggedTitle: 'Site Progress Update',
      createdAt: DateTime.now().subtract(const Duration(hours: 3)),
      likesCount: 28,
      commentsCount: 6,
      sharesCount: 4,
      isLiked: false,
      tags: const ['TowerB', 'Concrete', 'SiteProgress'],
      photos: const [
        'https://images.unsplash.com/photo-1541888946425-d0fbb1861564?auto=format&fit=crop&w=800&q=80',
      ],
    ),
  ];

  FeedCubit([WorkerRepository? repo])
      : _repo = repo ?? WorkerRepository(),
        super(const Idle());

  final WorkerRepository _repo;

  List<FeedPost> _posts = [];
  final Set<String> _likingPostIds = {};

  void reset() {
    _posts = [];
    emit(const Idle());
  }

  Future<List<FeedPost>> _enrichPosts(List<FeedPost> items) async {
    const storage = FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
    );
    final token = ApiClient.accessToken ?? await storage.read(key: 'accessToken');
    final role = (await storage.read(key: 'role'))?.trim().toLowerCase();
    final isEmployer = role == 'company' || role == 'subcontractor';

    var savedCompName = await storage.read(key: 'companyName');
    if (isEmployer &&
        token != null &&
        token.isNotEmpty &&
        !ApiClient.isLoggingOut &&
        (savedCompName == null || savedCompName.trim().isEmpty)) {
      try {
        final comp = await CompanyRepository().getMyCompanyProfile();
        if (comp != null) {
          final fresh =
              (comp['name'] ?? comp['companyName'] ?? comp['businessName'])?.toString();
          if (fresh != null && fresh.trim().isNotEmpty) {
            savedCompName = fresh.trim();
            await storage.write(key: 'companyName', value: savedCompName);
          }
        }
      } catch (_) {}
    }

    return items.map((p) {
      bool myPost = p.isMyPost;
      String effectiveName = p.authorName;

      if (savedCompName != null && savedCompName.isNotEmpty) {
        if (effectiveName.isNotEmpty &&
            effectiveName.trim().toLowerCase() == savedCompName.trim().toLowerCase()) {
          myPost = true;
        }
        if (myPost &&
            (effectiveName.isEmpty ||
                effectiveName == 'Verified Partner' ||
                effectiveName == 'Verified Profile')) {
          effectiveName = savedCompName;
        }
      }

      if (myPost &&
          (effectiveName.isEmpty ||
              effectiveName == 'Verified Partner' ||
              effectiveName == 'Verified Profile')) {
        if (savedCompName != null && savedCompName.isNotEmpty) {
          effectiveName = savedCompName;
        }
      }

      if (effectiveName.isEmpty || effectiveName == 'Verified Profile') {
        effectiveName = (myPost && savedCompName != null && savedCompName.isNotEmpty)
            ? savedCompName
            : (p.authorRole.isNotEmpty ? p.authorRole : 'Company');
      }

      return p.copyWith(
        isMyPost: myPost,
        authorName: effectiveName,
      );
    }).toList();
  }

  Future<void> hydrateFromHomeFeed(List<FeedPost> items) async {
    if (ApiClient.isLoggingOut) return;
    final enriched = await _enrichPosts(items);
    _posts = enriched;
    emit(Loaded(List.unmodifiable(_posts)));
  }

  Future<void> load({String? search, String? tag, bool refresh = false}) async {
    if (ApiClient.isLoggingOut) return;
    if (!refresh || _posts.isEmpty) {
      emit(const Loading());
    }

    try {
      final res = await _repo.fetchPosts(page: 1, limit: 50, search: search, tag: tag);
      final items = res['items'] as List<FeedPost>? ?? [];
      _posts = await _enrichPosts(items);
      emit(Loaded(List.unmodifiable(_posts)));
    } catch (e) {
      // ignore: avoid_print
      print('⚠️ [FeedCubit] Network fetch failed: $e');
      if (_posts.isNotEmpty) {
        emit(Loaded(List.unmodifiable(_posts)));
      } else {
        emit(Failed(e.toString()));
      }
    }
  }

  Future<void> addPost({
    required String content,
    String? location,
    String? taggedTitle,
    String? authorName,
    String? authorRole,
  }) async {
    final effectiveTitle = (taggedTitle != null && taggedTitle.trim().isNotEmpty)
        ? taggedTitle.trim()
        : null;

    try {
      final newPost = await _repo.createPost(
        title: effectiveTitle ?? '',
        description: content.trim(),
        location: location?.trim(),
        tags: effectiveTitle != null ? [effectiveTitle] : null,
      );
      final enrichedPost = newPost.copyWith(
        authorName: (authorName != null && authorName.trim().isNotEmpty)
            ? authorName.trim()
            : (newPost.authorName.isNotEmpty ? newPost.authorName : 'Company'),
        authorRole: (authorRole != null && authorRole.trim().isNotEmpty) ? authorRole.trim() : newPost.authorRole,
        taggedTitle: effectiveTitle,
        isMyPost: true,
      );
      _posts.insert(0, enrichedPost);
      emit(Loaded(List.unmodifiable(_posts)));
      return;
    } catch (e) {
      // ignore: avoid_print
      print('⚠️ [FeedCubit] createPost API error: $e, adding locally');
    }

    final localPost = FeedPost(
      id: 'local_${DateTime.now().millisecondsSinceEpoch}',
      authorName: (authorName != null && authorName.trim().isNotEmpty) ? authorName.trim() : 'Company',
      authorRole: (authorRole != null && authorRole.trim().isNotEmpty) ? authorRole.trim() : 'Verified General Contractor',
      content: content.trim(),
      location: location?.trim(),
      taggedTitle: taggedTitle?.trim(),
      createdAt: DateTime.now(),
      isMyPost: true,
      likesCount: 0,
      commentsCount: 0,
      sharesCount: 0,
      isLiked: false,
      comments: const [],
    );

    _posts.insert(0, localPost);
    emit(Loaded(List.unmodifiable(_posts)));
  }

  Future<void> editPost(
    String postId, {
    String? description,
    String? location,
    String? title,
  }) async {
    final index = _posts.indexWhere((p) => p.id == postId);
    if (index == -1) return;

    final current = _posts[index];
    _posts[index] = current.copyWith(
      content: description ?? current.content,
      location: location ?? current.location,
      taggedTitle: title ?? current.taggedTitle,
    );
    emit(Loaded(List.unmodifiable(_posts)));
  }

  Future<void> updatePost(
    String postId, {
    String? description,
    String? location,
    String? title,
  }) =>
      editPost(postId, description: description, location: location, title: title);


  Future<void> deletePost(String postId) async {
    _posts.removeWhere((p) => p.id == postId);
    emit(Loaded(List.unmodifiable(_posts)));

    try {
      await _repo.deletePost(postId);
    } catch (e) {
      // ignore: avoid_print
      print('⚠️ [FeedCubit] deletePost API error: $e');
    }
  }

  Future<void> toggleLike(String postId) async {
    if (_likingPostIds.contains(postId)) return;
    final index = _posts.indexWhere((p) => p.id == postId);
    if (index == -1) return;

    final previous = _posts[index];
    _likingPostIds.add(postId);

    try {
      final res = await _repo.toggleLikePost(postId);
      final latestIdx = _posts.indexWhere((p) => p.id == postId);
      if (latestIdx != -1) {
        final fallbackLiked = !previous.isLiked;
        final fallbackCount = fallbackLiked
            ? previous.likesCount + 1
            : (previous.likesCount > 0 ? previous.likesCount - 1 : 0);
        _posts[latestIdx] = _posts[latestIdx].copyWith(
          isLiked: res['isLiked'] as bool? ?? fallbackLiked,
          likesCount: res['likesCount'] as int? ?? fallbackCount,
        );
        emit(Loaded(List.unmodifiable(_posts)));
      }
    } catch (e) {
      // ignore: avoid_print
      print('⚠️ [FeedCubit] toggleLike API error: $e');
      rethrow;
    } finally {
      _likingPostIds.remove(postId);
    }
  }

  Future<void> incrementShare(String postId) async {
    final index = _posts.indexWhere((p) => p.id == postId);
    if (index == -1) return;

    final previous = _posts[index];
    _posts[index] = previous.copyWith(
      sharesCount: previous.sharesCount + 1,
    );
    emit(Loaded(List.unmodifiable(_posts)));

    try {
      final newShares = await _repo.sharePost(postId);
      final latestIdx = _posts.indexWhere((p) => p.id == postId);
      if (latestIdx != -1) {
        _posts[latestIdx] = _posts[latestIdx].copyWith(sharesCount: newShares);
        emit(Loaded(List.unmodifiable(_posts)));
      }
    } catch (e) {
      // ignore: avoid_print
      print('⚠️ [FeedCubit] incrementShare API error: $e');
      final revertIdx = _posts.indexWhere((p) => p.id == postId);
      if (revertIdx != -1) {
        _posts[revertIdx] = previous;
        emit(Loaded(List.unmodifiable(_posts)));
      }
    }
  }

  Future<List<PostComment>> fetchComments(String postId) async {
    try {
      final res = await _repo.fetchComments(postId, page: 1, limit: 100);
      final items = res['items'] as List<PostComment>? ?? [];
      final total = (res['total'] as int?) ?? items.length;

      const storage = FlutterSecureStorage(
        aOptions: AndroidOptions(encryptedSharedPreferences: true),
      );
      final role = await storage.read(key: 'role');
      final savedCompName = await storage.read(key: 'companyName');
      final savedFullName = await storage.read(key: 'fullName');
      final savedName = await storage.read(key: 'name');
      final resolvedUser = (savedCompName?.isNotEmpty == true)
          ? savedCompName!
          : ((savedFullName?.isNotEmpty == true)
              ? savedFullName!
              : ((savedName?.isNotEmpty == true)
                  ? savedName!
                  : (role == 'company' || role == 'subcontractor' ? 'Sub Contractor' : 'Me')));

      final enriched = items.map((c) {
        var effectiveName = c.authorName.trim();
        if (effectiveName.isEmpty ||
            effectiveName == 'User Comment' ||
            effectiveName == 'Verified User' ||
            effectiveName == 'You' ||
            effectiveName == 'Me') {
          effectiveName = c.isMine ? resolvedUser : 'Community Member';
        }
        return c.copyWith(authorName: effectiveName);
      }).toList();

      final idx = _posts.indexWhere((p) => p.id == postId);
      if (idx != -1) {
        _posts[idx] = _posts[idx].copyWith(
          comments: enriched,
          commentsCount: total,
        );
        emit(Loaded(List.unmodifiable(_posts)));
      }

      return enriched;
    } catch (e) {
      // ignore: avoid_print
      print('⚠️ [FeedCubit] fetchComments API error: $e');
      final index = _posts.indexWhere((p) => p.id == postId);
      if (index != -1) return _posts[index].comments;
      return [];
    }
  }

  Future<PostComment?> addComment(
    String postId, {
    required String text,
    String? parentCommentId,
    String? authorName,
    String? authorRole,
  }) async {
    final index = _posts.indexWhere((p) => p.id == postId);
    if (index == -1) return null;

    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;

    final result = await _repo.addCommentWithCount(postId, trimmed);
    final networkComment = result['comment'] as PostComment;
    final serverCount = result['commentsCount'] as int?;

    final effectiveName = networkComment.authorName.trim().isNotEmpty
        ? networkComment.authorName.trim()
        : ((authorName != null && authorName.trim().isNotEmpty)
            ? authorName.trim()
            : 'Member');

    final newComment = networkComment.copyWith(
      authorName: effectiveName,
      isMine: true,
    );

    final latestIdx = _posts.indexWhere((p) => p.id == postId);
    if (latestIdx != -1) {
      final currentPost = _posts[latestIdx];
      final updatedComments = [
        newComment,
        ...currentPost.comments.where((c) => c.id != newComment.id),
      ];
      _posts[latestIdx] = currentPost.copyWith(
        comments: updatedComments,
        commentsCount: serverCount ?? (currentPost.commentsCount + 1),
      );
      emit(Loaded(List.unmodifiable(_posts)));
    }
    return newComment;
  }

  Future<void> deleteComment(String postId, String commentId) async {
    final serverCount = await _repo.deleteComment(postId, commentId);
    final idx = _posts.indexWhere((p) => p.id == postId);
    if (idx != -1) {
      final current = _posts[idx];
      final remaining =
          current.comments.where((c) => c.id != commentId).toList();
      _posts[idx] = current.copyWith(
        comments: remaining,
        commentsCount:
            serverCount ?? (current.commentsCount > 0 ? current.commentsCount - 1 : 0),
      );
      emit(Loaded(List.unmodifiable(_posts)));
    }
  }
}
