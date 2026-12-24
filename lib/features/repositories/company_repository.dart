import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../core/api/api_client.dart';
import '../../core/models/models.dart';
import 'worker_repository.dart';

class CompanyRepository {
  CompanyRepository({ApiClient? client})
    : _client = client ?? ApiClient.instance;
  final ApiClient _client;

  Future<bool> isSubcontractorRole() async {
    const storageEncrypted = FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
    );
    const storagePlain = FlutterSecureStorage();
    final role =
        (await storageEncrypted.read(key: 'role')) ??
        (await storagePlain.read(key: 'role'));
    return role?.trim().toLowerCase() == 'subcontractor';
  }

  Future<bool> _isSubcontractorRole() => isSubcontractorRole();

  Future<Map<String, dynamic>> registerCompany({
    required String fullName,
    required String email,
    required String password,
    String? phone,
  }) async {
    final r = await _client.dio.post(
      '/auth/register',
      data: {
        'fullName': fullName,
        'email': email,
        'password': password,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        'role': 'company',
      },
    );
    return Map<String, dynamic>.from(r.data['data'] ?? r.data);
  }

  // --- COMPANY EMAIL OTP SIGNUP (new flow per integration/COMPANY_AUTH_AND_SIGNUP.md) ---
  Future<Map<String, dynamic>> sendCompanySignupOtp({
    required String name,
    required String email,
  }) async {
    final r = await _client.dio.post(
      '/auth/signup/company/send-otp',
      data: {'name': name, 'email': email, 'role': 'company'},
    );
    final raw = Map<String, dynamic>.from(r.data is Map ? r.data : {});
    if (raw['data'] is Map) {
      final inner = Map<String, dynamic>.from(raw['data'] as Map);
      return {...raw, ...inner};
    }
    return raw;
  }

  Future<Map<String, dynamic>> verifyCompanySignupOtp({
    required String email,
    required String otp,
  }) async {
    final r = await _client.dio.post(
      '/auth/signup/company/verify-otp',
      data: {'email': email, 'otp': otp},
    );
    final raw = Map<String, dynamic>.from(r.data is Map ? r.data : {});
    if (raw['data'] is Map) {
      final inner = Map<String, dynamic>.from(raw['data'] as Map);
      return {...raw, ...inner};
    }
    return raw;
  }

  Future<Map<String, dynamic>> setCompanySignupPassword({
    required String signupToken,
    required String password,
    required String confirmPassword,
  }) async {
    final r = await _client.dio.post(
      '/auth/signup/company/set-password',
      data: {
        'signupToken': signupToken,
        'password': password,
        'confirmPassword': confirmPassword,
      },
    );
    final raw = Map<String, dynamic>.from(r.data is Map ? r.data : {});
    if (raw['data'] is Map) {
      final inner = Map<String, dynamic>.from(raw['data'] as Map);
      return {...raw, ...inner};
    }
    return raw;
  }

  // --- SUBCONTRACTOR PHONE OTP SIGNUP (supports optional email fallback) ---
  Future<Map<String, dynamic>> sendSubcontractorSignupOtp({
    required String name,
    String? email,
    String? phone,
    bool requirePassword = true,
  }) async {
    final r = await _client.dio.post(
      '/auth/signup/subcontractor/send-otp',
      data: {
        'fullName': name,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        if (email != null && email.isNotEmpty) 'email': email,
        'requirePassword': requirePassword,
        'role': 'subcontractor',
      },
    );
    final raw = Map<String, dynamic>.from(r.data is Map ? r.data : {});
    if (raw['data'] is Map) {
      final inner = Map<String, dynamic>.from(raw['data'] as Map);
      return {...raw, ...inner};
    }
    return raw;
  }

  Future<Map<String, dynamic>> verifySubcontractorSignupOtp({
    String? email,
    String? phone,
    required String otp,
  }) async {
    final r = await _client.dio.post(
      '/auth/signup/subcontractor/verify-otp',
      data: {
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        if (email != null && email.isNotEmpty) 'email': email,
        'otp': otp,
      },
    );
    final raw = Map<String, dynamic>.from(r.data is Map ? r.data : {});
    if (raw['data'] is Map) {
      final inner = Map<String, dynamic>.from(raw['data'] as Map);
      return {...raw, ...inner};
    }
    return raw;
  }

  Future<Map<String, dynamic>> setSubcontractorSignupPassword({
    required String signupToken,
    required String password,
    required String confirmPassword,
  }) async {
    final r = await _client.dio.post(
      '/auth/signup/subcontractor/set-password',
      data: {
        'signupToken': signupToken,
        'password': password,
        'confirmPassword': confirmPassword,
      },
    );
    final raw = Map<String, dynamic>.from(r.data is Map ? r.data : {});
    if (raw['data'] is Map) {
      final inner = Map<String, dynamic>.from(raw['data'] as Map);
      return {...raw, ...inner};
    }
    return raw;
  }

  // --- SUBCONTRACTOR PHONE + OTP LOGIN (SUBCONTRACTOR_AUTH_API.md) ---
  Future<Map<String, dynamic>> sendSubcontractorLoginOtp({
    required String phone,
  }) async {
    final r = await _client.dio.post(
      '/auth/login/subcontractor/send-otp',
      data: {'phone': phone},
    );
    final raw = Map<String, dynamic>.from(r.data is Map ? r.data : {});
    if (raw['data'] is Map) {
      final inner = Map<String, dynamic>.from(raw['data'] as Map);
      return {...raw, ...inner};
    }
    return raw;
  }

  Future<Map<String, dynamic>> verifySubcontractorLoginOtp({
    required String phone,
    required String otp,
    String? idToken,
  }) async {
    final r = await _client.dio.post(
      '/auth/login/subcontractor/verify-otp',
      data: {
        'phone': phone,
        'otp': otp,
        if (idToken != null && idToken.isNotEmpty) 'idToken': idToken,
      },
    );
    final raw = Map<String, dynamic>.from(r.data is Map ? r.data : {});
    if (raw['data'] is Map) {
      final inner = Map<String, dynamic>.from(raw['data'] as Map);
      return {...raw, ...inner};
    }
    return raw;
  }

  Future<Map<String, dynamic>> resendSubcontractorOtp({
    required String phone,
    String purpose = 'login',
  }) async {
    final r = await _client.dio.post(
      '/auth/subcontractor/resend-otp',
      data: {'phone': phone, 'purpose': purpose},
    );
    final raw = Map<String, dynamic>.from(r.data is Map ? r.data : {});
    if (raw['data'] is Map) {
      final inner = Map<String, dynamic>.from(raw['data'] as Map);
      return {...raw, ...inner};
    }
    return raw;
  }

  Future<Map<String, dynamic>> loginCompany({
    required String email,
    required String password,
  }) async {
    final r = await _client.dio.post(
      '/auth/login',
      data: {'method': 'email', 'email': email, 'password': password},
    );
    final raw = Map<String, dynamic>.from(r.data is Map ? r.data : {});
    if (raw['data'] is Map) {
      final inner = Map<String, dynamic>.from(raw['data'] as Map);
      return {...raw, ...inner};
    }
    return raw;
  }

  /// GET /companies/user/:userId or /subcontractors/user/:userId
  Future<Map<String, dynamic>?> getCompanyByUserId([String? userId]) async {
    final isSub = await _isSubcontractorRole();
    final base = isSub ? '/subcontractors' : '/companies';
    try {
      final path = (userId != null && userId.trim().isNotEmpty)
          ? '$base/user/${userId.trim()}'
          : '$base/user/';
      final r = await _client.dio.get(path);
      final raw = r.data;
      if (raw is Map) {
        var d = raw['data'] ?? raw;
        if (d is Map && d['data'] is Map) {
          d = d['data'];
        }
        if (d is Map) return Map<String, dynamic>.from(d);
      }
      return null;
    } catch (_) {
      try {
        final altPath = (userId != null && userId.trim().isNotEmpty)
            ? '$base/user/${userId.trim()}'
            : '$base/user';
        final r = await _client.dio.get(altPath);
        final raw = r.data;
        if (raw is Map) {
          var d = raw['data'] ?? raw;
          if (d is Map && d['data'] is Map) {
            d = d['data'];
          }
          if (d is Map) return Map<String, dynamic>.from(d);
        }
      } catch (_) {}
      return null;
    }
  }

  /// GET /companies/user/ - Retrieve company profile for the currently logged-in company user
  Future<Map<String, dynamic>?> getMyCompanyProfile() async {
    return getCompanyByUserId(null);
  }

  // --- AUTH / SESSION ---

  /// POST /auth/logout — invalidates server session + device token.
  /// Works for both `company` and `job_seeker` roles (same endpoint).
  /// Best-effort: never throws, local session is cleared by caller anyway.
  Future<void> logout({String? fcmToken}) async {
    try {
      await _client.dio.post(
        '/auth/logout',
        data: {
          if (fcmToken != null && fcmToken.isNotEmpty) 'fcmToken': fcmToken,
        },
      );
    } catch (_) {}
  }

  // --- COMPANY PROFILE APIS ---

  /// 1. POST /companies or /subcontractors - Register a new business profile
  Future<Map<String, dynamic>> createCompanyProfile(
    Map<String, dynamic> body,
  ) async {
    final isSub = await _isSubcontractorRole();
    final path = isSub ? '/subcontractors' : '/companies';
    final r = await _client.dio.post(path, data: body);
    return Map<String, dynamic>.from(r.data['data'] ?? r.data);
  }

  /// 2. GET /companies/my-profiles or /subcontractors/my-profiles
  Future<List<Map<String, dynamic>>> getMyProfiles() async {
    final isSub = await _isSubcontractorRole();
    final path = isSub
        ? '/subcontractors/my-profiles'
        : '/companies/my-profiles';
    final r = await _client.dio.get(path);
    final d = r.data['data'];
    if (d is Map && d['data'] is List) {
      return (d['data'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    }
    if (d is List) {
      return d.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    return [];
  }

  /// 3. GET /api/v1/companies - List all company profiles (Admin / Directory)
  Future<Map<String, dynamic>> listCompanies({
    int page = 1,
    int limit = 10,
    String? status,
  }) async {
    final r = await _client.dio.get(
      '/companies',
      queryParameters: {
        'page': page,
        'limit': limit,
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );
    return Map<String, dynamic>.from(r.data['data'] ?? r.data);
  }

  /// 4. GET /companies/:id or /subcontractors/:id - View single profile details by UUID
  Future<Map<String, dynamic>> getCompanyById(String id) async {
    final isSub = await _isSubcontractorRole();
    final path = isSub ? '/subcontractors/$id' : '/companies/$id';
    final r = await _client.dio.get(path);
    final raw = r.data;
    if (raw is Map) {
      var d = raw['data'] ?? raw;
      if (d is Map && d['data'] is Map) {
        d = d['data'];
      }
      if (d is Map) return Map<String, dynamic>.from(d);
    }
    return <String, dynamic>{};
  }

  /// 5. PATCH /companies/:id or /subcontractors/:id - Update business profile details
  Future<Map<String, dynamic>> updateCompanyProfile(
    String id,
    Map<String, dynamic> body,
  ) async {
    final isSub = await _isSubcontractorRole();
    final path = isSub ? '/subcontractors/$id' : '/companies/$id';
    final r = await _client.dio.patch(path, data: body);
    return Map<String, dynamic>.from(r.data['data'] ?? r.data);
  }

  /// 6. PATCH /api/v1/companies/:id/verify - Admin verification / rejection of company profile
  Future<Map<String, dynamic>> verifyCompany(
    String id, {
    required String verificationStatus,
    String? verificationRemarks,
  }) async {
    final r = await _client.dio.patch(
      '/companies/$id/verify',
      data: {
        'verificationStatus': verificationStatus,
        if (verificationRemarks != null)
          'verificationRemarks': verificationRemarks,
      },
    );
    return Map<String, dynamic>.from(r.data['data'] ?? r.data);
  }

  // --- JOB MANAGEMENT APIS FOR COMPANY / SUBCONTRACTOR ---

  /// 1. POST /jobs - CREATE JOB POSTING
  Future<Map<String, dynamic>> createJob(Map<String, dynamic> body) async {
    final payload = Map<String, dynamic>.from(body);

    try {
      final r = await _client.dio.post('/jobs', data: payload);
      return Map<String, dynamic>.from(r.data['data'] ?? r.data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 422 || e.response?.statusCode == 400) {
        final stripped = Map<String, dynamic>.from(payload)
          ..remove('projectType')
          ..remove('experienceLevel');
        if (stripped.length < payload.length) {
          final r2 = await _client.dio.post('/jobs', data: stripped);
          return Map<String, dynamic>.from(r2.data['data'] ?? r2.data);
        }
      }
      rethrow;
    }
  }

  /// Static fallback work posts from Company for Subcontractor
  static final List<Map<String, dynamic>> defaultWorkPosts = [
    {
      "id": "7f3c2a10-5b6e-4c1d-9a2f-3d8e1b4c6a90",
      "title": "Tower B – Masonry and Plastering Work",
      "description": "Brickwork and plastering for floors 1 to 12 of Tower B.",
      "site": {
        "name": "Prestige Tower B",
        "city": "Bengaluru",
        "state": "Karnataka",
        "latitude": 12.9279,
        "longitude": 77.6761,
      },
      "roles": [
        {
          "trade": "Mason",
          "workersRequired": 20,
          "wagePerDay": 850,
          "minExperienceYears": 2,
        },
        {
          "trade": "Helper",
          "workersRequired": 30,
          "wagePerDay": 550,
          "minExperienceYears": 0,
        },
      ],
      "budgetMin": 1500000,
      "budgetMax": 2200000,
      "startDate": "2026-12-15",
      "endDate": "2027-03-15",
      "durationDays": 90,
      "applicationDeadline": "2026-12-10",
      "requiredDocuments": ["GST", "PAN", "PastProjects"],
      "company": {
        "id": "52c1664b-dbd2-44c7-9952-e33f75ea96b8",
        "name": "Infyle Infra Tech Pvt Ltd",
        "logoUrl":
            "https://png.pngtree.com/template/20191014/ourmid/pngtree-building-and-construction-logo-design-template-navy-blue-image_317812.jpg",
        "verified": true,
      },
      "applicationCount": 4,
      "hasApplied": false,
      "saved": false,
      "status": "open",
      "createdAt": "2026-11-30T10:00:00.000Z",
    },
    {
      "id": "b21d8e47-9c03-4f5a-8e6b-1a7c2d9f4e35",
      "title": "Warehouse Block – Shuttering and Concrete Work",
      "description":
          "Shuttering, rebar tying and concrete pouring for a ground-plus-one warehouse structure.",
      "site": {
        "name": "Infyle Logistics Park",
        "city": "Hyderabad",
        "state": "Telangana",
        "latitude": 17.385,
        "longitude": 78.4867,
      },
      "roles": [
        {
          "trade": "Carpenter (Shuttering)",
          "workersRequired": 12,
          "wagePerDay": 900,
          "minExperienceYears": 3,
        },
        {
          "trade": "Bar Bender",
          "workersRequired": 8,
          "wagePerDay": 800,
          "minExperienceYears": 2,
        },
        {
          "trade": "Helper",
          "workersRequired": 20,
          "wagePerDay": 550,
          "minExperienceYears": 0,
        },
      ],
      "budgetMin": 900000,
      "budgetMax": 1300000,
      "startDate": "2026-12-20",
      "endDate": "2027-02-28",
      "durationDays": 70,
      "applicationDeadline": "2026-12-12",
      "requiredDocuments": ["GST", "PAN"],
      "company": {
        "id": "52c1664b-dbd2-44c7-9952-e33f75ea96b8",
        "name": "Infyle Infra Tech Pvt Ltd",
        "logoUrl":
            "https://png.pngtree.com/template/20191014/ourmid/pngtree-building-and-construction-logo-design-template-navy-blue-image_317812.jpg",
        "verified": true,
      },
      "applicationCount": 9,
      "hasApplied": true,
      "saved": false,
      "status": "open",
      "createdAt": "2026-11-28T08:30:00.000Z",
    },
  ];

  /// GET /tenders/home-feed - SINGLE UNIFIED HOME FEED (LATEST WORK PACKAGES + POSTS)
  Future<Map<String, dynamic>> getHomeFeed({
    int workLimit = 20,
    int postLimit = 20,
    String? search,
    String? city,
    String? tag,
  }) async {
    final currentUserId = await WorkerRepository().getCurrentUserId();
    try {
      final r = await _client.dio.get(
        '/tenders/home-feed',
        queryParameters: {
          'workLimit': workLimit,
          'postLimit': postLimit,
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
          if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
          if (tag != null && tag.trim().isNotEmpty) 'tag': tag.trim(),
        },
      );
      final raw = r.data;
      final d = raw is Map ? (raw['data'] ?? raw) : raw;
      if (d is Map) {
        final workRaw = (d['workPosts'] is List)
            ? (d['workPosts'] as List)
            : const [];
        final postsRaw = (d['posts'] is List) ? (d['posts'] as List) : const [];
        final itemsRaw = (d['feedItems'] is List)
            ? (d['feedItems'] as List)
            : const [];

        final workPosts = workRaw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        final posts = postsRaw
            .whereType<Map>()
            .map(
              (e) => FeedPost.fromJson(
                Map<String, dynamic>.from(e),
                currentUserId: currentUserId,
              ),
            )
            .toList();

        final feedItems = <Map<String, dynamic>>[];
        for (final entry in itemsRaw.whereType<Map>()) {
          final type = (entry['type'] ?? '').toString();
          final payload = entry['data'];
          if (payload is! Map) continue;
          final map = Map<String, dynamic>.from(payload);
          feedItems.add({
            'type': type,
            'createdAt': entry['createdAt'] ?? map['createdAt'],
            'data': type == 'post'
                ? FeedPost.fromJson(map, currentUserId: currentUserId)
                : map,
          });
        }

        if (feedItems.isEmpty && (workPosts.isNotEmpty || posts.isNotEmpty)) {
          feedItems.addAll(_mergeHomeFeedItems(workPosts, posts));
        }

        return {'workPosts': workPosts, 'posts': posts, 'feedItems': feedItems};
      }
    } on DioException catch (e) {
      if (e.response?.statusCode != 404) rethrow;
    }

    // Fallback only if backend server hasn't been rebuilt with /tenders/home-feed yet
    final results = await Future.wait([
      getWorkPosts(
        limit: workLimit,
        search: search,
        city: city,
      ).catchError((_) => <Map<String, dynamic>>[]),
      WorkerRepository()
          .fetchPosts(page: 1, limit: postLimit, search: search, tag: tag)
          .catchError((_) => <String, dynamic>{'items': <FeedPost>[]}),
    ]);
    final workPosts = results[0] as List<Map<String, dynamic>>;
    final postRes = results[1] as Map<String, dynamic>;
    final posts = (postRes['items'] as List<FeedPost>?) ?? <FeedPost>[];
    return {
      'workPosts': workPosts,
      'posts': posts,
      'feedItems': _mergeHomeFeedItems(workPosts, posts),
    };
  }

  List<Map<String, dynamic>> _mergeHomeFeedItems(
    List<Map<String, dynamic>> workPosts,
    List<FeedPost> posts,
  ) {
    final merged = <Map<String, dynamic>>[
      ...workPosts.map(
        (w) => {
          'type': 'work_post',
          'createdAt': w['createdAt']?.toString(),
          'data': w,
        },
      ),
      ...posts.map(
        (p) => {
          'type': 'post',
          'createdAt': p.createdAt.toIso8601String(),
          'data': p,
        },
      ),
    ];
    merged.sort((a, b) {
      final dtA =
          DateTime.tryParse(a['createdAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final dtB =
          DateTime.tryParse(b['createdAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      return dtB.compareTo(dtA);
    });
    return merged;
  }

  /// GET /tenders - LIST WORK POSTS FOR SUBCONTRACTOR FROM BACKEND API ONLY
  Future<List<Map<String, dynamic>>> getWorkPosts({
    int page = 1,
    int limit = 20,
    String? search,
    String? city,
  }) async {
    final r = await _client.dio.get(
      '/tenders',
      queryParameters: {
        'page': page,
        'limit': limit,
        if (search != null && search.isNotEmpty) 'search': search,
        if (city != null && city.isNotEmpty) 'city': city,
      },
    );
    final raw = r.data;
    if (raw is Map) {
      final d = raw['data'];
      if (d is List) {
        return d.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
      if (d is Map && d['data'] is List) {
        return (d['data'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }
      if (d is Map && d['items'] is List) {
        return (d['items'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }
      if (raw['items'] is List) {
        return (raw['items'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }
    }
    if (raw is List) {
      return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    return [];
  }

  /// GET /work-posts - subcontract work packages posted by companies
  /// (brickwork, blockwork, plaster...). Mapped into the card shape used by
  /// [CompanyWorkView].
  Future<List<Map<String, dynamic>>> getSubcontractWorkPosts({
    int page = 1,
    int limit = 50,
    String? search,
    String? city,
  }) async {
    final r = await _client.dio.get(
      '/work-posts',
      queryParameters: {
        'page': page,
        'limit': limit,
        if (search != null && search.isNotEmpty) 'search': search,
        if (city != null && city.isNotEmpty) 'city': city,
      },
    );
    final raw = r.data;
    final d = raw is Map ? (raw['data'] ?? raw) : raw;
    final List list;
    if (d is Map && d['items'] is List) {
      list = d['items'] as List;
    } else if (d is List) {
      list = d;
    } else if (raw is Map && raw['items'] is List) {
      list = raw['items'] as List;
    } else {
      return [];
    }

    return list.whereType<Map>().map((e) {
      final w = Map<String, dynamic>.from(e);
      final company = w['company'] is Map
          ? Map<String, dynamic>.from(w['company'] as Map)
          : <String, dynamic>{};
      final budget = num.tryParse((w['budget'] ?? 0).toString()) ?? 0;
      final durationText = (w['duration'] ?? '').toString();
      final durationDays =
          int.tryParse(
            RegExp(r'\d+').firstMatch(durationText)?.group(0) ?? '',
          ) ??
          90;
      final requirements = (w['tradeRequirements'] ?? '')
          .toString()
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      final siteName = (w['site'] ?? w['siteName'] ?? '').toString();
      return <String, dynamic>{
        ...w,
        'title': (w['title'] ?? 'Work Package').toString(),
        'description': (w['description'] ?? w['scope'] ?? '').toString(),
        'company': {
          'id': company['id'],
          'name': (company['name'] ?? 'Company').toString(),
        },
        'site': {
          'name': siteName,
          'city': (w['city'] ?? '').toString(),
          'state': (w['state'] ?? '').toString(),
          'address': (w['siteAddress'] ?? '').toString(),
        },
        'budgetMin': budget,
        'budgetMax': budget,
        'durationDays': durationDays,
        'roles': requirements.isEmpty
            ? [w['trade']].where((e) => e != null).toList()
            : requirements,
        'trade': w['trade'],
        'status': w['active'] == false ? 'closed' : 'open',
        'applicationDeadline': null,
        'hasApplied': w['hasApplied'] == true,
        'applicationCount': w['applicationCount'] ?? 0,
      };
    }).toList();
  }

  /// GET /tenders/awarded - LIST AWARDED TENDERS WITH UNMASKED DETAILS
  Future<List<Map<String, dynamic>>> getAwardedTenders() async {
    final r = await _client.dio.get('/tenders/awarded');
    final raw = r.data;
    final d = raw is Map ? (raw['data'] ?? raw) : raw;
    if (d is List) {
      return d.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    if (d is Map && d['data'] is List) {
      return (d['data'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    }
    if (d is Map && d['items'] is List) {
      return (d['items'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    }
    if (raw is Map && raw['items'] is List) {
      return (raw['items'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    }
    return [];
  }

  /// GET /tenders/:id - GET SINGLE TENDER DETAILS
  Future<Map<String, dynamic>> getTenderById(String tenderId) async {
    final r = await _client.dio.get('/tenders/$tenderId');
    final raw = r.data;
    if (raw is Map) {
      final d = raw['data'] ?? raw;
      if (d is Map && d['data'] is Map) {
        return Map<String, dynamic>.from(d['data'] as Map);
      }
      if (d is Map) {
        return Map<String, dynamic>.from(d);
      }
    }
    return {};
  }

  /// GET /tenders/applications/mine - LIST SUBCONTRACTOR TENDER APPLICATIONS
  Future<List<Map<String, dynamic>>> getMyTenderApplications() async {
    final r = await _client.dio.get('/tenders/applications/mine');
    final raw = r.data;
    final d = raw is Map ? (raw['data'] ?? raw) : raw;
    if (d is List) {
      return d.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    if (d is Map && d['data'] is List) {
      return (d['data'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    }
    if (d is Map && d['items'] is List) {
      return (d['items'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    }
    if (d is Map && d['applications'] is List) {
      return (d['applications'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    }
    if (raw is Map && raw['items'] is List) {
      return (raw['items'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    }
    return [];
  }

  /// POST /tenders/applications/:id/withdraw - WITHDRAW TENDER APPLICATION
  Future<Map<String, dynamic>> withdrawTenderApplication(
    String applicationId,
  ) async {
    final r = await _client.dio.post(
      '/tenders/applications/$applicationId/withdraw',
    );
    return Map<String, dynamic>.from(r.data['data'] ?? r.data);
  }

  /// POST /work-posts/:id/applications - APPLY FOR SUBCONTRACT WORK POST
  Future<Map<String, dynamic>> applyWorkPost(
    String workId,
    Map<String, dynamic> proposalData,
  ) async {
    final contact = (proposalData['contactPerson'] ?? '').toString().trim();
    final payload = <String, dynamic>{
      'name': contact.isNotEmpty ? contact : 'Subcontractor',
      'company': (proposalData['companyName'] ?? '').toString(),
      'experience': (proposalData['previousWork'] ?? '').toString(),
      'phone': (proposalData['contactPhone'] ?? '').toString(),
      'email': (proposalData['contactEmail'] ?? '').toString(),
      'quote': proposalData['quotedAmount'] ?? proposalData['quote'] ?? 0,
      'status': 'applied',
    };
    final r = await _client.dio.post(
      '/work-posts/$workId/applications',
      data: payload,
    );
    return Map<String, dynamic>.from(r.data['data'] ?? r.data);
  }

  /// 2. GET /jobs - LIST COMPANY JOBS
  Future<List<Map<String, dynamic>>> getCompanyJobs({
    int page = 1,
    int limit = 50,
    String? search,
    String? location,
    num? minDailyPay,
    String? skill,
    String? projectType,
    String? experienceLevel,
  }) async {
    final r = await _client.dio.get(
      '/jobs',
      queryParameters: {
        'page': page,
        'limit': limit,
        if (search != null && search.isNotEmpty) 'search': search,
        if (location != null && location.isNotEmpty) 'location': location,
        if (minDailyPay != null) 'minDailyPay': minDailyPay,
        if (skill != null && skill.isNotEmpty) 'skill': skill,
        if (projectType != null && projectType.isNotEmpty)
          'projectType': projectType,
        if (experienceLevel != null && experienceLevel.isNotEmpty)
          'experienceLevel': experienceLevel,
      },
    );
    final d = r.data['data'];
    if (d is Map && d['data'] is List)
      return List<Map<String, dynamic>>.from(d['data']);
    if (d is List) return List<Map<String, dynamic>>.from(d);
    if (r.data['items'] is List)
      return List<Map<String, dynamic>>.from(r.data['items']);
    return [];
  }

  /// 3. GET /jobs/:id - GET JOB DETAILS BY ID
  Future<Map<String, dynamic>> getJobById(String id) async {
    final r = await _client.dio.get('/jobs/$id');
    return Map<String, dynamic>.from(r.data['data'] ?? r.data);
  }

  /// 4. PATCH /jobs/:id - UPDATE JOB POSTING
  Future<Map<String, dynamic>> updateJob(
    String id,
    Map<String, dynamic> body,
  ) async {
    try {
      final r = await _client.dio.patch('/jobs/$id', data: body);
      return Map<String, dynamic>.from(r.data['data'] ?? r.data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 422 || e.response?.statusCode == 400) {
        final stripped = Map<String, dynamic>.from(body)
          ..remove('projectType')
          ..remove('experienceLevel');
        if (stripped.length < body.length) {
          final r2 = await _client.dio.patch('/jobs/$id', data: stripped);
          return Map<String, dynamic>.from(r2.data['data'] ?? r2.data);
        }
      }
      rethrow;
    }
  }

  /// 5. POST /jobs/:id/close - CLOSE JOB POSTING
  Future<Map<String, dynamic>> closeJob(String id, {String? reason}) async {
    final trimmed = reason?.trim();
    final r = await _client.dio.post(
      '/jobs/$id/close',
      data: {if (trimmed != null && trimmed.isNotEmpty) 'reason': trimmed},
    );
    return Map<String, dynamic>.from(r.data['data'] ?? r.data);
  }

  /// 6. DELETE /jobs/:id - SUBCONTRACTOR PERMANENTLY DELETES JOB & NOTIFIES APPLICANTS
  Future<Map<String, dynamic>> deleteJob(String id, {String? reason}) async {
    final trimmed = reason?.trim();
    final r = await _client.dio.delete(
      '/jobs/$id',
      queryParameters: {
        if (trimmed != null && trimmed.isNotEmpty) 'reason': trimmed,
      },
      data: {if (trimmed != null && trimmed.isNotEmpty) 'reason': trimmed},
    );
    return Map<String, dynamic>.from(r.data['data'] ?? r.data);
  }

  /// 7. DELETE /jobs/all - SUBCONTRACTOR DELETES ALL JOB POSTS & NOTIFIES APPLICANTS
  Future<Map<String, dynamic>> deleteAllJobs({String? reason}) async {
    final trimmed = reason?.trim();
    final r = await _client.dio.delete(
      '/jobs/all',
      queryParameters: {
        if (trimmed != null && trimmed.isNotEmpty) 'reason': trimmed,
      },
      data: {if (trimmed != null && trimmed.isNotEmpty) 'reason': trimmed},
    );
    return Map<String, dynamic>.from(r.data['data'] ?? r.data);
  }

  // --- APPLICATION MANAGEMENT APIS FOR COMPANY ---

  /// 10. GET /applications - LIST JOB APPLICATIONS SUBMITTED TO COMPANY JOBS
  Future<List<Map<String, dynamic>>> getCompanyApplications({
    String? status,
    String? jobId,
    int page = 1,
    int limit = 50,
  }) async {
    try {
      final r = await _client.dio.get(
        '/applications',
        queryParameters: {
          'page': page,
          'limit': limit,
          if (status != null && status.isNotEmpty) 'status': status,
          if (jobId != null && jobId.isNotEmpty) 'jobId': jobId,
        },
      );
      final raw = r.data;
      if (raw is Map) {
        final d = raw['data'];
        if (d is List) return List<Map<String, dynamic>>.from(d);
        if (d is Map && d['data'] is List)
          return List<Map<String, dynamic>>.from(d['data']);
        if (d is Map && d['items'] is List)
          return List<Map<String, dynamic>>.from(d['items']);
        if (d is Map && d['applications'] is List)
          return List<Map<String, dynamic>>.from(d['applications']);
        if (raw['items'] is List)
          return List<Map<String, dynamic>>.from(raw['items']);
        if (raw['applications'] is List)
          return List<Map<String, dynamic>>.from(raw['applications']);
      }
      if (raw is List) return List<Map<String, dynamic>>.from(raw);
    } catch (_) {}

    // Fallback: if jobId is provided and /applications didn't return or failed, try /jobs/:jobId/applications
    if (jobId != null && jobId.isNotEmpty) {
      try {
        final r = await _client.dio.get('/jobs/$jobId/applications');
        final raw = r.data;
        if (raw is Map) {
          final d = raw['data'];
          if (d is List) return List<Map<String, dynamic>>.from(d);
          if (d is Map && d['data'] is List)
            return List<Map<String, dynamic>>.from(d['data']);
          if (d is Map && d['items'] is List)
            return List<Map<String, dynamic>>.from(d['items']);
        }
        if (raw is List) return List<Map<String, dynamic>>.from(raw);
      } catch (_) {}
    }

    return [];
  }

  /// 11. GET /applications/:id - GET APPLICATION DETAILS BY ID
  Future<Map<String, dynamic>> getApplicationById(String id) async {
    final r = await _client.dio.get('/applications/$id');
    return Map<String, dynamic>.from(r.data['data'] ?? r.data);
  }

  /// 12. PATCH /applications/:id/status - UPDATE APPLICATION STATUS
  /// Supports both `reviewRemarks` (per integration doc) and legacy `remark`.
  Future<Map<String, dynamic>> updateApplicationStatus(
    String id, {
    required String status,
    String? remark,
    String? reviewRemarks,
  }) async {
    final note = (reviewRemarks ?? remark)?.trim();
    final body = <String, dynamic>{
      'status': status,
      if (note != null && note.isNotEmpty) ...{
        'reviewRemarks': note,
        'remark': note,
      },
    };

    try {
      final r = await _client.dio.patch('/applications/$id/status', data: body);
      return Map<String, dynamic>.from(r.data['data'] ?? r.data);
    } on DioException catch (e) {
      // If the backend rejects the remarks fields (422), retry with just status
      if (e.response?.statusCode == 422 && body.length > 1) {
        final fallback = await _client.dio.patch(
          '/applications/$id/status',
          data: {'status': status},
        );
        return Map<String, dynamic>.from(
          fallback.data['data'] ?? fallback.data,
        );
      }
      rethrow;
    }
  }

  /// 13. POST /applications/bulk-shortlist - BULK SHORTLIST APPLICATIONS
  Future<Map<String, dynamic>> bulkShortlistApplications(
    List<String> applicationIds,
  ) async {
    final r = await _client.dio.post(
      '/applications/bulk-shortlist',
      data: {'applicationIds': applicationIds},
    );
    return Map<String, dynamic>.from(r.data['data'] ?? r.data);
  }

  /// 14. DELETE /applications/:id - SUBCONTRACTOR REMOVES ONE CANDIDATE & NOTIFIES
  Future<Map<String, dynamic>> removeApplication(
    String id, {
    String? reason,
  }) async {
    final trimmed = reason?.trim();
    final r = await _client.dio.delete(
      '/applications/$id',
      queryParameters: {
        if (trimmed != null && trimmed.isNotEmpty) 'reason': trimmed,
      },
      data: {if (trimmed != null && trimmed.isNotEmpty) 'reason': trimmed},
    );
    return Map<String, dynamic>.from(r.data['data'] ?? r.data);
  }

  /// 15. POST /applications/bulk-remove - SUBCONTRACTOR REMOVES MULTIPLE CANDIDATES & NOTIFIES
  Future<Map<String, dynamic>> bulkRemoveApplications(
    List<String> applicationIds, {
    String? reason,
  }) async {
    final trimmed = reason?.trim();
    final r = await _client.dio.post(
      '/applications/bulk-remove',
      data: {
        'applicationIds': applicationIds,
        if (trimmed != null && trimmed.isNotEmpty) 'reason': trimmed,
      },
    );
    return Map<String, dynamic>.from(r.data['data'] ?? r.data);
  }

  // --- ANALYTICS AND REPORTS API FOR COMPANY ---

  /// 16. GET /reports/operations/jobs-applications - JOB & APPLICATION ANALYTICS
  Future<Map<String, dynamic>> getReports() async {
    try {
      final r = await _client.dio.get('/reports/operations/jobs-applications');
      final raw = r.data;
      if (raw is Map) {
        final d1 = raw['data'];
        if (d1 is Map && d1['data'] is Map) {
          return Map<String, dynamic>.from(d1['data']);
        }
        if (d1 is Map) {
          return Map<String, dynamic>.from(d1);
        }
        return Map<String, dynamic>.from(raw);
      }
      return {};
    } catch (_) {
      return {};
    }
  }

  // Backward compatibility alias
  Future<List<Map<String, dynamic>>> myApplications() =>
      getCompanyApplications();

  // --- NOTIFICATION MANAGEMENT (ADMIN & BROADCAST) ---

  /// API 7: GET /notifications/admin - ADMIN LIST ALL PLATFORM NOTIFICATIONS
  Future<Map<String, dynamic>> getAdminNotifications({
    int page = 1,
    int limit = 20,
    String? event,
    String? userId,
    String? search,
  }) async {
    final r = await _client.dio.get(
      '/notifications/admin',
      queryParameters: {
        'page': page,
        'limit': limit,
        if (event != null && event.isNotEmpty) 'event': event,
        if (userId != null && userId.isNotEmpty) 'userId': userId,
        if (search != null && search.isNotEmpty) 'search': search,
      },
    );
    return Map<String, dynamic>.from(r.data['data'] ?? r.data);
  }

  /// API 8: POST /notifications/send - SEND ADMIN ANNOUNCEMENT / TARGETED NOTIFICATION
  Future<Map<String, dynamic>> sendNotification({
    required String title,
    required String body,
    required String event,
    List<String>? userIds,
    String? referenceId,
  }) async {
    final r = await _client.dio.post(
      '/notifications/send',
      data: {
        'title': title,
        'body': body,
        'event': event,
        if (userIds != null && userIds.isNotEmpty) 'userIds': userIds,
        if (referenceId != null && referenceId.isNotEmpty)
          'referenceId': referenceId,
      },
    );
    return Map<String, dynamic>.from(r.data['data'] ?? r.data);
  }

  // --- CONVERSATION / CHAT APIS FOR COMPANY ---

  /// GET /conversations - LIST ALL CONVERSATIONS
  Future<List<Map<String, dynamic>>> getConversations() async {
    final r = await _client.dio.get('/conversations');
    final raw = r.data;
    if (raw is Map) {
      final d = raw['data'];
      if (d is List) return List<Map<String, dynamic>>.from(d);
      if (d is Map && d['data'] is List)
        return List<Map<String, dynamic>>.from(d['data']);
      if (d is Map && d['items'] is List)
        return List<Map<String, dynamic>>.from(d['items']);
    }
    if (raw is List) return List<Map<String, dynamic>>.from(raw);
    return [];
  }

  /// GET /conversations/:id - GET SINGLE CONVERSATION
  Future<Map<String, dynamic>> getConversationById(String id) async {
    final r = await _client.dio.get('/conversations/$id');
    return Map<String, dynamic>.from(r.data['data'] ?? r.data);
  }

  /// GET /conversations/:id/messages - FETCH MESSAGES
  Future<List<Map<String, dynamic>>> getMessages(String conversationId) async {
    final r = await _client.dio.get('/conversations/$conversationId/messages');
    final raw = r.data;
    if (raw is Map) {
      final d = raw['data'];
      if (d is List) return List<Map<String, dynamic>>.from(d);
      if (d is Map && d['data'] is List)
        return List<Map<String, dynamic>>.from(d['data']);
      if (d is Map && d['items'] is List)
        return List<Map<String, dynamic>>.from(d['items']);
    }
    if (raw is List) return List<Map<String, dynamic>>.from(raw);
    return [];
  }

  /// POST /conversations/:id/messages - SEND MESSAGE
  Future<Map<String, dynamic>> sendMessage(
    String conversationId,
    String text,
  ) async {
    final r = await _client.dio.post(
      '/conversations/$conversationId/messages',
      data: {'text': text},
    );
    return Map<String, dynamic>.from(r.data['data'] ?? r.data);
  }

  /// PATCH /conversations/:id/read - MARK CONVERSATION READ
  Future<void> markConversationRead(String conversationId) async {
    await _client.dio.patch('/conversations/$conversationId/read');
  }
}
