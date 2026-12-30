import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../core/api/api_client.dart';

class CompanyPortalRepository {
  CompanyPortalRepository({ApiClient? client})
    : _client = client ?? ApiClient.instance;
  final ApiClient _client;

  static const _encStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  static const _plainStorage = FlutterSecureStorage();

  static Future<void> writeKey(String key, String value) async {
    await _encStorage.write(key: key, value: value);
    await _plainStorage.write(key: key, value: value);
  }

  static Future<void> deleteKey(String key) async {
    try {
      await _encStorage.delete(key: key);
    } catch (_) {}
    try {
      await _plainStorage.delete(key: key);
    } catch (_) {}
  }

  static Future<String?> readKey(String key) async {
    try {
      final v = await _encStorage.read(key: key);
      if (v != null && v.isNotEmpty) return v;
    } catch (_) {}
    try {
      return await _plainStorage.read(key: key);
    } catch (_) {}
    return null;
  }

  Map<String, dynamic> _unwrapMap(dynamic data) {
    final raw = Map<String, dynamic>.from(data is Map ? data : {});
    if (raw['data'] is Map) {
      final inner = Map<String, dynamic>.from(raw['data'] as Map);
      return {...raw, ...inner};
    }
    return raw;
  }

  List<Map<String, dynamic>> _unwrapList(dynamic data) {
    dynamic current = data;
    for (var depth = 0; depth < 3; depth++) {
      if (current is List) {
        return current
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      if (current is Map) {
        current = current['data'] ?? current['items'] ?? current['results'];
        continue;
      }
      return [];
    }
    return [];
  }

  // ===================== AUTH: SIGNUP (PHONE + OTP) =====================

  Future<Map<String, dynamic>> sendCompanySignupOtp({
    required String phone,
    String? name,
  }) async {
    final r = await _client.dio.post(
      '/auth/signup/company/send-otp',
      data: {
        'phone': phone,
        'role': 'company',
        if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
      },
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> verifyCompanySignupOtp({
    required String phone,
    required String otp,
  }) async {
    final r = await _client.dio.post(
      '/auth/signup/company/verify-otp',
      data: {'phone': phone, 'otp': otp},
    );
    return _unwrapMap(r.data);
  }

  // ===================== AUTH: LOGIN (PHONE + OTP) =====================

  Future<Map<String, dynamic>> sendCompanyLoginOtp({
    required String phone,
  }) async {
    final r = await _client.dio.post(
      '/auth/login/company/send-otp',
      data: {'phone': phone},
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> verifyCompanyLoginOtp({
    required String phone,
    required String otp,
  }) async {
    final r = await _client.dio.post(
      '/auth/login/company/verify-otp',
      data: {'phone': phone, 'otp': otp},
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> resendCompanyOtp({
    required String phone,
    String purpose = 'login',
  }) async {
    final r = await _client.dio.post(
      '/auth/company/resend-otp',
      data: {'phone': phone, 'purpose': purpose},
    );
    return _unwrapMap(r.data);
  }

  // ===================== AUTH: LOGIN (PHONE + PASSWORD, ROLE BASED) =====================

  Future<Map<String, dynamic>> companyPasswordLogin({
    required String phone,
    required String password,
    String? role,
  }) async {
    final r = await _client.dio.post(
      '/auth/login/company/password',
      data: {
        'phone': phone,
        'password': password,
        if (role != null && role.isNotEmpty) 'role': role,
      },
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> getCompanyRolesList() async {
    final r = await _client.dio.get('/auth/company/roles/list');
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> getCompanyRoleCatalog() async {
    final r = await _client.dio.get('/auth/company/roles');
    return _unwrapMap(r.data);
  }

  // ===================== COMPANY TEAM & ROLES =====================

  Future<Map<String, dynamic>> getCompanyTeam() async {
    final r = await _client.dio.get('/company/team');
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> getProjectManagerAssignments() async {
    final r = await _client.dio.get('/company/team/project-managers');
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> inviteCompanyTeammate({
    required String fullName,
    required String phone,
    required String password,
    required String memberRole,
    String? email,
    List<String>? assignedSiteIds,
  }) async {
    final r = await _client.dio.post(
      '/company/team/invite',
      data: {
        'fullName': fullName,
        'phone': phone,
        'password': password,
        'memberRole': memberRole,
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
        if (assignedSiteIds != null && assignedSiteIds.isNotEmpty)
          'assignedSiteIds': assignedSiteIds,
      },
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateCompanyTeamMember(
    String memberId, {
    String? fullName,
    String? phone,
    String? email,
    String? password,
    String? memberRole,
    String? status,
    List<String>? assignedSiteIds,
  }) async {
    final cleanName = fullName?.trim();
    final cleanPhone = phone?.trim();
    final cleanEmail = email?.trim();
    final r = await _client.dio.patch(
      '/company/team/$memberId',
      data: {
        'fullName': ?cleanName,
        'phone': ?cleanPhone,
        'email': ?cleanEmail,
        if (password != null && password.isNotEmpty) 'password': password,
        if (memberRole != null) 'memberRole': memberRole,
        if (status != null) 'status': status,
        if (assignedSiteIds != null) 'assignedSiteIds': assignedSiteIds,
      },
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> removeCompanyTeamMember(String memberId) async {
    final r = await _client.dio.delete('/company/team/$memberId');
    return _unwrapMap(r.data);
  }

  Future<void> logout() async {
    try {
      await _client.dio.post('/auth/logout', data: {});
    } catch (_) {}
    await deleteKey('teamRole');
    await deleteKey('userName');
  }

  Future<void> persistSession({
    required String accessToken,
    String? refreshToken,
    Map<String, dynamic>? user,
    String? phone,
    String? companyName,
    bool profileComplete = false,
  }) async {
    ApiClient.setAuthToken(accessToken);
    await writeKey('accessToken', accessToken);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await writeKey('refreshToken', refreshToken);
    }
    await writeKey('role', 'company');
    if (phone != null && phone.isNotEmpty) {
      await writeKey('phone', phone);
    }
    if (user != null && user['id'] != null) {
      await writeKey('userId', user['id'].toString());
    }
    if (companyName != null && companyName.isNotEmpty) {
      await writeKey('companyName', companyName);
    }
    await writeKey('profileCompleted', profileComplete ? 'true' : 'false');

    final teamRole =
        user?['teamRole']?.toString() ?? user?['memberRole']?.toString();
    if (teamRole != null && teamRole.isNotEmpty) {
      await writeKey('teamRole', teamRole);
    } else {
      await deleteKey('teamRole');
    }

    final memberName = (user?['fullName'] ?? user?['name'])?.toString().trim();
    if (memberName != null && memberName.isNotEmpty) {
      await writeKey('userName', memberName);
    } else {
      await deleteKey('userName');
    }
  }

  // ===================== COMPANY PROFILE =====================

  Future<List<Map<String, dynamic>>> getMyProfiles() async {
    final r = await _client.dio.get('/companies/my-profiles');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createCompanyProfile(
    Map<String, dynamic> body,
  ) async {
    final r = await _client.dio.post('/companies', data: body);
    await writeKey('profileCompleted', 'true');
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateCompanyProfile(
    String id,
    Map<String, dynamic> body,
  ) async {
    final r = await _client.dio.patch('/companies/$id', data: body);
    await writeKey('profileCompleted', 'true');
    return _unwrapMap(r.data);
  }

  // ===================== TENDERS (COMPANY POST-ONLY WORK PACKAGES) =====================

  Future<List<Map<String, dynamic>>> getMyTenders({String? status}) async {
    final r = await _client.dio.get(
      '/tenders/mine',
      queryParameters: {
        'limit': 50,
        if (status != null && status.isNotEmpty && status != 'all')
          'status': status,
      },
    );
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createTender(Map<String, dynamic> body) async {
    final r = await _client.dio.post('/tenders', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateTender(
    String id,
    Map<String, dynamic> body,
  ) async {
    final r = await _client.dio.patch('/tenders/$id', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> closeTender(String id) async {
    final r = await _client.dio.post('/tenders/$id/close');
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> cancelTender(String id) async {
    final r = await _client.dio.post('/tenders/$id/cancel');
    return _unwrapMap(r.data);
  }

  // ===================== TENDER BIDS / SUBCONTRACTOR APPLICATIONS =====================

  Future<List<Map<String, dynamic>>> getTenderApplications(
    String tenderId, {
    String? status,
  }) async {
    final r = await _client.dio.get(
      '/tenders/$tenderId/applications',
      queryParameters: {
        if (status != null && status.isNotEmpty && status != 'all')
          'status': status,
      },
    );
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> updateTenderApplicationStatus({
    required String applicationId,
    required String status,
    String? reviewRemarks,
  }) async {
    final r = await _client.dio.patch(
      '/tenders/applications/$applicationId/status',
      data: {
        'status': status,
        if (reviewRemarks != null && reviewRemarks.trim().isNotEmpty)
          'reviewRemarks': reviewRemarks.trim(),
      },
    );
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> awardTender({
    required String tenderId,
    required String applicationId,
  }) async {
    final r = await _client.dio.post(
      '/tenders/$tenderId/award',
      data: {'applicationId': applicationId},
    );
    return _unwrapMap(r.data);
  }

  // ===================== HOME COMMUNITY FEED POSTS =====================

  Future<List<Map<String, dynamic>>> getFeedPosts({
    int page = 1,
    int limit = 30,
  }) async {
    final r = await _client.dio.get(
      '/posts',
      queryParameters: {'page': page, 'limit': limit},
    );
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> createFeedPost(Map<String, dynamic> body) async {
    final r = await _client.dio.post('/posts', data: body);
    return _unwrapMap(r.data);
  }

  Future<Map<String, dynamic>> updateFeedPost(
    String id,
    Map<String, dynamic> body,
  ) async {
    final r = await _client.dio.patch('/posts/$id', data: body);
    return _unwrapMap(r.data);
  }

  Future<void> deleteFeedPost(String id) async {
    await _client.dio.delete('/posts/$id');
  }

  Future<Map<String, dynamic>> togglePostLike(String id) async {
    final r = await _client.dio.post('/posts/$id/like');
    return _unwrapMap(r.data);
  }

  Future<List<Map<String, dynamic>>> getPostComments(String postId) async {
    final r = await _client.dio.get('/posts/$postId/comments');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> addPostComment(
    String postId,
    String text,
  ) async {
    final r = await _client.dio.post(
      '/posts/$postId/comments',
      data: {'text': text},
    );
    return _unwrapMap(r.data);
  }

  // ===================== CHAT / CONVERSATIONS =====================

  Future<List<Map<String, dynamic>>> getConversations() async {
    final r = await _client.dio.get('/conversations');
    return _unwrapList(r.data);
  }

  Future<List<Map<String, dynamic>>> getMessages(String conversationId) async {
    final r = await _client.dio.get('/conversations/$conversationId/messages');
    return _unwrapList(r.data);
  }

  Future<Map<String, dynamic>> sendMessage(
    String conversationId,
    String text,
  ) async {
    final r = await _client.dio.post(
      '/conversations/$conversationId/messages',
      data: {'text': text},
    );
    return _unwrapMap(r.data);
  }

  Future<void> markConversationRead(String conversationId) async {
    try {
      await _client.dio.patch('/conversations/$conversationId/read');
    } catch (_) {}
  }

  Future<Map<String, dynamic>> updateConversationTags(
    String conversationId,
    List<String> tags,
  ) async {
    final r = await _client.dio.patch(
      '/conversations/$conversationId/tags',
      data: {'tags': tags},
    );
    return _unwrapMap(r.data);
  }

  Future<void> deleteConversation(String conversationId) async {
    await _client.dio.delete('/conversations/$conversationId');
  }
}
