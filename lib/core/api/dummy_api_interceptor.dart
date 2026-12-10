import 'dart:async';
import 'package:dio/dio.dart';
import 'api_config.dart';

/// In-memory static mock backend for offline UI development and testing.
/// 
/// Intercepts Dio HTTP calls and returns realistic mock payloads matching the
/// exact JSON contract of the backend.
/// 
/// To switch between Mock and Real Backend:
/// Simply change [ApiConfig.useDummyApi] to `true` or `false`.
class DummyApiInterceptor extends Interceptor {
  // In-memory Subcontractor Profile
  final Map<String, dynamic> _subcontractorProfile = {
    'id': 'c1f8a84b-76b9-4d64-9a74-f2a7147a4ef3',
    'userId': 'usr_subcontractor_001',
    'companyName': 'Tudoo Civil Infra Works',
    'name': 'Tudoo Civil Infra Works',
    'registrationNumber': 'REG-2023-TN-8821',
    'gstNumber': '33AAAAA0000A1Z5',
    'panNumber': 'ABCDE1234F',
    'contactEmail': 'subcontractor@tudoo.in',
    'contactPhone': '9876543210',
    'alternatePhone': '9876543211',
    'businessType': 'Civil Sub Contractor',
    'yearEstablished': 2018,
    'teamSizeRange': '50-100',
    'address': '14/2 Industrial Estate, Guindy',
    'city': 'Chennai',
    'state': 'Tamil Nadu',
    'pincode': '600032',
    'verificationStatus': 'verified',
    'isVerified': true,
    'rating': 4.8,
    'specializations': ['Masonry', 'Steel Fixing', 'Concrete Shuttering', 'Scaffolding'],
    'operationalAreas': ['Chennai', 'Kanchipuram', 'Chengalpattu'],
    'description': 'Specialized in structural reinforced concrete, multi-story masonry, and site labor supply.',
    'documentUrls': [
      'https://storage.neon.tech/uploads/gst_certificate.pdf',
      'https://storage.neon.tech/uploads/pan_card.pdf'
    ],
    'completedProjectsCount': 14,
    'activeTendersCount': 2,
    'logoUrl': null,
  };

  // In-memory Open Work Posts / Tenders from Companies for Subcontractor
  final List<Map<String, dynamic>> _tenders = [
    {
      'id': '7f3c2a10-5b6e-4c1d-9a2f-3d8e1b4c6a90',
      'title': 'Tower B – Masonry and Plastering Work',
      'description': 'Brickwork and plastering for floors 1 to 12 of Tower B.',
      'site': {
        'name': 'Prestige Tower B',
        'city': 'Bengaluru',
        'state': 'Karnataka',
        'latitude': 12.9279,
        'longitude': 77.6761,
      },
      'roles': [
        {
          'trade': 'Mason',
          'workersRequired': 20,
          'wagePerDay': 850,
          'minExperienceYears': 2,
        },
        {
          'trade': 'Helper',
          'workersRequired': 30,
          'wagePerDay': 550,
          'minExperienceYears': 0,
        },
      ],
      'budgetMin': 1500000,
      'budgetMax': 2200000,
      'startDate': '2026-12-15',
      'endDate': '2027-03-15',
      'durationDays': 90,
      'applicationDeadline': '2026-12-10',
      'requiredDocuments': ['GST', 'PAN', 'PastProjects'],
      'company': {
        'id': '52c1664b-dbd2-44c7-9952-e33f75ea96b8',
        'name': 'Infyle Infra Tech Pvt Ltd',
        'logoUrl': 'https://png.pngtree.com/template/20191014/ourmid/pngtree-building-and-construction-logo-design-template-navy-blue-image_317812.jpg',
        'verified': true,
      },
      'applicationCount': 4,
      'hasApplied': false,
      'saved': false,
      'status': 'open',
      'createdAt': '2026-11-30T10:00:00.000Z',
    },
    {
      'id': 'b21d8e47-9c03-4f5a-8e6b-1a7c2d9f4e35',
      'title': 'Warehouse Block – Shuttering and Concrete Work',
      'description': 'Shuttering, rebar tying and concrete pouring for a ground-plus-one warehouse structure.',
      'site': {
        'name': 'Infyle Logistics Park',
        'city': 'Hyderabad',
        'state': 'Telangana',
        'latitude': 17.385,
        'longitude': 78.4867,
      },
      'roles': [
        {
          'trade': 'Carpenter (Shuttering)',
          'workersRequired': 12,
          'wagePerDay': 900,
          'minExperienceYears': 3,
        },
        {
          'trade': 'Bar Bender',
          'workersRequired': 8,
          'wagePerDay': 800,
          'minExperienceYears': 2,
        },
        {
          'trade': 'Helper',
          'workersRequired': 20,
          'wagePerDay': 550,
          'minExperienceYears': 0,
        },
      ],
      'budgetMin': 900000,
      'budgetMax': 1300000,
      'startDate': '2026-12-20',
      'endDate': '2027-02-28',
      'durationDays': 70,
      'applicationDeadline': '2026-12-12',
      'requiredDocuments': ['GST', 'PAN'],
      'company': {
        'id': '52c1664b-dbd2-44c7-9952-e33f75ea96b8',
        'name': 'Infyle Infra Tech Pvt Ltd',
        'logoUrl': 'https://png.pngtree.com/template/20191014/ourmid/pngtree-building-and-construction-logo-design-template-navy-blue-image_317812.jpg',
        'verified': true,
      },
      'applicationCount': 9,
      'hasApplied': true,
      'saved': false,
      'status': 'open',
      'createdAt': '2026-11-28T08:30:00.000Z',
    },
  ];

  // In-memory Subcontractor Tender Applications
  final List<Map<String, dynamic>> _tenderApplications = [
    {
      'id': 'app_tnd_002',
      'tenderId': 'tnd_002',
      'tenderTitle': 'Foundation & Podium Rebar Reinforcement',
      'companyName': 'Skyline Developers Corp',
      'city': 'Bengaluru',
      'quotedAmount': 2450000,
      'proposedDurationDays': 95,
      'workersAvailable': 40,
      'coverNote': 'Fully trained rebar gang with experience on Metro stations and commercial basements.',
      'status': 'shortlisted', // pending, shortlisted, awarded, rejected, withdrawn
      'submittedAt': '2026-11-27T10:00:00.000Z',
    },
  ];

  // In-memory Awarded Tenders (Unmasked Full Address & Company Contact)
  final List<Map<String, dynamic>> _awardedTenders = [
    {
      'id': 'tnd_awarded_001',
      'applicationId': 'app_tnd_awarded_001',
      'title': 'Phase-1 RCC Shuttering & Casting',
      'awardedAmount': 3200000,
      'startDate': '2026-11-15T00:00:00.000Z',
      'endDate': '2027-02-28T00:00:00.000Z',
      'status': 'awarded',
      'site': {
        'name': 'GreenTech IT Park Site',
        'address': 'Plot 104, Cyber Corridor, Sholinganallur',
        'city': 'Chennai',
        'state': 'Tamil Nadu',
        'pincode': '600119',
        'latitude': 12.8988,
        'longitude': 80.2281,
      },
      'company': {
        'id': 'comp_105',
        'name': 'GreenTech Estates Ltd',
        'contactPerson': 'K. Ravichandran (Project Director)',
        'phone': '9840123456',
        'email': 'ravichandran@greentech.in',
      },
      'mobilizationRequired': {
        'shutteringCarpenters': 25,
        'barBenders': 20,
        'helpers': 30,
      },
    },
  ];

  // In-memory Subcontractor Manpower Jobs
  final List<Map<String, dynamic>> _jobs = [
    {
      'id': 'job_101',
      'title': 'AAC Block Masons Needed',
      'company': 'Tudoo Civil Infra Works',
      'location': 'Navalur, Chennai',
      'dailyPay': 950,
      'skills': ['Masonry', 'AAC Blockwork'],
      'description': 'Urgent requirement of 25 AAC block masons for 18-floor tower site in Navalur. Overtime allowance provided.',
      'vacancies': 25,
      'applicantsCount': 8,
      'status': 'active',
      'tenderId': 'tnd_001',
      'saved': false,
      'applied': false,
      'createdAt': '2026-11-28T09:00:00.000Z',
    },
    {
      'id': 'job_102',
      'title': 'Experienced Rebar Steel Fixers',
      'company': 'Tudoo Civil Infra Works',
      'location': 'Guindy, Chennai',
      'dailyPay': 1000,
      'skills': ['Rebar', 'Steel Tying'],
      'description': 'Steel fixers needed for structural footing and basement slab work. Free site accommodation.',
      'vacancies': 15,
      'applicantsCount': 4,
      'status': 'active',
      'tenderId': 'tnd_awarded_001',
      'saved': false,
      'applied': false,
      'createdAt': '2026-11-28T10:00:00.000Z',
    },
  ];

  // In-memory Job Applicants (Workers applying to Subcontractor jobs)
  final List<Map<String, dynamic>> _applications = [
    {
      'id': 'app_w_1',
      'jobId': 'job_101',
      'jobTitle': 'AAC Block Masons Needed',
      'worker': {
        'id': 'usr_w_01',
        'name': 'Murugan Selvam',
        'fullName': 'Murugan Selvam',
        'phone': '9876501234',
        'trade': 'Mason',
        'experienceYears': 5,
        'city': 'Chennai',
        'rating': 4.8,
        'isVerified': true,
      },
      'status': 'shortlisted',
      'appliedAt': '2026-11-28T10:30:00.000Z',
    },
    {
      'id': 'app_w_2',
      'jobId': 'job_101',
      'jobTitle': 'AAC Block Masons Needed',
      'worker': {
        'id': 'usr_w_02',
        'name': 'Kannan Pandian',
        'fullName': 'Kannan Pandian',
        'phone': '9876504321',
        'trade': 'Mason',
        'experienceYears': 3,
        'city': 'Kanchipuram',
        'rating': 4.5,
        'isVerified': true,
      },
      'status': 'applied',
      'appliedAt': '2026-11-28T11:00:00.000Z',
    },
  ];

  // In-memory Conversations
  final List<Map<String, dynamic>> _conversations = [
    {
      'id': 'conv_1',
      'company': 'Olympia Infrastructure Ltd',
      'participantName': 'Olympia Infrastructure Ltd',
      'jobTitle': 'Tower-B Structural Masonry & Blockwork',
      'lastMessage': 'Can we discuss mobilization timelines for the mason crew?',
      'lastMessageAt': '11:15 AM',
      'unreadCount': 1,
      'messages': [
        {
          'id': 'm1',
          'text': 'Hello Tudoo Infra, we are reviewing your AAC masonry bid.',
          'isMine': false,
          'time': '10:45 AM',
        },
        {
          'id': 'm2',
          'text': 'Thank you! We have 50 workers ready for immediate mobilization.',
          'isMine': true,
          'time': '11:00 AM',
        },
        {
          'id': 'm3',
          'text': 'Can we discuss mobilization timelines for the mason crew?',
          'isMine': false,
          'time': '11:15 AM',
        },
      ],
    },
  ];

  // In-memory Notifications
  final List<Map<String, dynamic>> _notifications = [
    {
      'id': 'notif_1',
      'title': 'Tender Shortlisted!',
      'message': 'Skyline Developers has shortlisted your bid for Foundation Rebar Reinforcement.',
      'type': 'tender_shortlisted',
      'referenceId': 'tnd_002',
      'time': '15 min ago',
      'createdAt': '2026-11-28T11:00:00.000Z',
      'isRead': false,
    },
    {
      'id': 'notif_2',
      'title': 'New Worker Application',
      'message': 'Murugan Selvam applied for AAC Block Masons Needed.',
      'type': 'application',
      'referenceId': 'job_101',
      'time': '1 hour ago',
      'createdAt': '2026-11-28T10:30:00.000Z',
      'isRead': false,
    },
    {
      'id': 'notif_3',
      'title': 'Profile Verified',
      'message': 'Your subcontractor business profile has been approved by the platform admin.',
      'type': 'profile',
      'referenceId': 'c1f8a84b-76b9-4d64-9a74-f2a7147a4ef3',
      'time': 'Yesterday',
      'createdAt': '2026-11-27T14:00:00.000Z',
      'isRead': true,
    },
  ];

  // In-memory Community & Industry Feed Posts
  final List<Map<String, dynamic>> _feedPosts = [
    {
      'id': 'post_demo_001',
      'title': 'Site Progress Update – Prestige Tech Park Tower B',
      'description': 'Successfully completed the foundation concrete pour for Tower B ahead of schedule! Looking for specialized subcontractors for upcoming MEP & finishing work packages. Connect with our site engineering team today. 🏗️✨',
      'content': 'Successfully completed the foundation concrete pour for Tower B ahead of schedule! Looking for specialized subcontractors for upcoming MEP & finishing work packages. Connect with our site engineering team today. 🏗️✨',
      'location': 'Bengaluru, Karnataka',
      'tags': ['TowerB', 'Concrete', 'SiteProgress'],
      'author': {
        'id': '52c1664b-dbd2-44c7-9952-e33f75ea96b8',
        'name': 'Infyle Infra Tech Pvt Ltd',
        'fullName': 'Infyle Infra Tech Pvt Ltd',
        'role': 'Developer / General Contractor',
        'avatarUrl': 'https://png.pngtree.com/template/20191014/ourmid/pngtree-building-and-construction-logo-design-template-navy-blue-image_317812.jpg',
      },
      'authorName': 'Infyle Infra Tech Pvt Ltd',
      'authorRole': 'General Contractor',
      'authorAvatarUrl': 'https://png.pngtree.com/template/20191014/ourmid/pngtree-building-and-construction-logo-design-template-navy-blue-image_317812.jpg',
      'likesCount': 28,
      'commentsCount': 6,
      'sharesCount': 4,
      'isLiked': false,
      'isMyPost': false,
      'photos': [
        'https://images.unsplash.com/photo-1541888946425-d0fbb1861564?auto=format&fit=crop&w=800&q=80',
      ],
      'createdAt': '2026-11-30T10:15:00.000Z',
    },
  ];

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    // If bypass is disabled, forward to real network API
    if (!ApiConfig.useDummyApi) {
      return handler.next(options);
    }

    // Simulate realistic response latency (150ms)
    await Future<void>.delayed(const Duration(milliseconds: 150));

    final method = options.method.toUpperCase();
    final path = options.path;
    dynamic data;

    // ignore: avoid_print
    print('⚡ [STATIC BYPASS MOCK] $method $path');

    // ───────────────────────────────────────────────────────────
    // 1. AUTH & ONBOARDING ENDPOINTS
    // ───────────────────────────────────────────────────────────

    if (path == '/auth/login' && method == 'POST') {
      final reqData = (options.data is Map) ? Map<String, dynamic>.from(options.data as Map) : <String, dynamic>{};
      final email = reqData['email']?.toString() ?? 'subcontractor@tudoo.in';
      data = {
        'accessToken': 'mock-subcontractor-jwt-token-12345',
        'refreshToken': 'mock-subcontractor-refresh-token-12345',
        'role': 'subcontractor',
        'isProfileComplete': true,
        'user': {
          'id': 'usr_subcontractor_001',
          'companyName': _subcontractorProfile['companyName'],
          'name': _subcontractorProfile['companyName'],
          'email': email,
          'phone': '9876543210',
          'role': 'subcontractor',
          'isVerified': true,
          'isBlocked': false,
          'profileCompleted': true,
        },
      };
    } else if (path.startsWith('/auth/signup') && path.endsWith('/send-otp') && method == 'POST') {
      data = {'otpSent': true, 'message': 'Mock OTP sent (use 123456 to verify)'};
    } else if (path.startsWith('/auth/signup') && path.endsWith('/verify-otp') && method == 'POST') {
      data = {
        'signupToken': 'mock-signup-token-88712',
        'emailVerified': true,
        'message': 'Email verified successfully',
      };
    } else if (path.startsWith('/auth/signup') && path.endsWith('/set-password') && method == 'POST') {
      data = {
        'accessToken': 'mock-subcontractor-jwt-token-12345',
        'refreshToken': 'mock-subcontractor-refresh-token-12345',
        'user': {
          'id': 'usr_subcontractor_001',
          'companyName': _subcontractorProfile['companyName'],
          'name': _subcontractorProfile['companyName'],
          'role': 'subcontractor',
          'isVerified': true,
          'profileCompleted': true,
        },
      };
    } else if (path == '/auth/me' && method == 'GET') {
      data = {
        'id': 'usr_subcontractor_001',
        'email': 'subcontractor@tudoo.in',
        'phone': '9876543210',
        'role': 'subcontractor',
        'isVerified': true,
        'isBlocked': false,
      };
    } else if (path == '/auth/logout' && method == 'POST') {
      data = {'loggedOut': true};
    } else if (path == '/auth/request-otp' && method == 'POST') {
      data = {'otpSent': true, 'message': 'OTP sent successfully (Mock: 123456)'};
    } else if (path == '/auth/verify-otp' && method == 'POST') {
      data = {
        'accessToken': 'mock-subcontractor-jwt-token-12345',
        'user': {
          'id': 'usr_subcontractor_001',
          'companyName': _subcontractorProfile['companyName'],
          'role': 'subcontractor',
        },
      };

    // ───────────────────────────────────────────────────────────
    // 2. SUBCONTRACTOR & COMPANY PROFILE ENDPOINTS
    // ───────────────────────────────────────────────────────────

    } else if ((path == '/subcontractors/my-profile' ||
            path.startsWith('/subcontractors/user') ||
            path.startsWith('/companies/user') ||
            path == '/companies/my-profiles') &&
        method == 'GET') {
      data = _subcontractorProfile;
    } else if ((path == '/subcontractors' || path == '/companies' || path == '/contractors') && method == 'POST') {
      if (options.data is Map) {
        _subcontractorProfile.addAll(Map<String, dynamic>.from(options.data as Map));
      }
      data = _subcontractorProfile;
    } else if ((path.startsWith('/subcontractors/') || path.startsWith('/companies/')) && method == 'PATCH') {
      if (options.data is Map) {
        _subcontractorProfile.addAll(Map<String, dynamic>.from(options.data as Map));
      }
      data = _subcontractorProfile;
    } else if (path.startsWith('/companies/') && method == 'GET') {
      data = _subcontractorProfile;

    // ───────────────────────────────────────────────────────────
    // 3. TENDERS & BIDDING ENDPOINTS
    // ───────────────────────────────────────────────────────────

    } else if ((path == '/tenders' || path == '/work-posts' || path == '/subcontractor/work-posts') && method == 'GET') {
      data = {
        'data': _tenders,
        'items': _tenders,
        'page': 1,
        'limit': 20,
        'total': _tenders.length,
      };
    } else if ((path.startsWith('/tenders/') && path.endsWith('/applications') ||
            path.startsWith('/work-posts/') && path.endsWith('/apply')) &&
        method == 'POST') {
      final segments = path.split('/');
      final tenderId = segments[2];
      final reqBody = options.data is Map ? Map<String, dynamic>.from(options.data as Map) : <String, dynamic>{};
      final target = _tenders.firstWhere((t) => t['id'] == tenderId, orElse: () => _tenders.first);
      final newApp = {
        'id': 'app_tnd_${DateTime.now().millisecondsSinceEpoch}',
        'tenderId': tenderId,
        'workId': tenderId,
        'tenderTitle': target['title'],
        'companyName': target['company']?['name'] ?? 'Infyle Infra Tech Pvt Ltd',
        'city': target['site']?['city'] ?? 'Bengaluru',
        'quotedAmount': reqBody['quotedAmount'] ?? target['budgetMin'] ?? 1500000,
        'proposedDurationDays': reqBody['proposedDurationDays'] ?? target['durationDays'] ?? 90,
        'workersAvailable': reqBody['workersAvailable'] ?? reqBody['teamStrength'] ?? '30 workers',
        'previousWork': reqBody['previousWork'] ?? reqBody['pastProjects'] ?? '',
        'expertise': reqBody['expertise'] ?? [],
        'status': 'applied',
        'submittedAt': DateTime.now().toIso8601String(),
        ...reqBody,
      };
      _tenderApplications.insert(0, newApp);
      // Mark as applied in local tender feed and increment count
      for (final t in _tenders) {
        if (t['id'] == tenderId) {
          t['hasApplied'] = true;
          t['applicationCount'] = ((t['applicationCount'] as num? ?? 0) + 1).toInt();
        }
      }
      data = {'success': true, 'data': newApp, 'message': 'Proposal submitted successfully'};
    } else if (path == '/tenders/applications/mine' && method == 'GET') {
      data = _tenderApplications;
    } else if ((path == '/tenders/awarded' || path == '/tenders/awarded/mine') && method == 'GET') {
      data = {
        'data': _awardedTenders,
        'items': _awardedTenders,
        'page': 1,
        'limit': 20,
        'total': _awardedTenders.length,
      };
    } else if (path.startsWith('/tenders/applications/') && path.endsWith('/withdraw') && method == 'POST') {
      final appId = path.split('/')[3];
      for (final a in _tenderApplications) {
        if (a['id'] == appId) a['status'] = 'withdrawn';
      }
      data = {'id': appId, 'status': 'withdrawn'};
    } else if (path.startsWith('/tenders/') && method == 'GET') {
      final tenderId = path.split('/')[2];
      data = _tenders.firstWhere(
        (t) => t['id'] == tenderId,
        orElse: () => _tenders.first,
      );

    // ───────────────────────────────────────────────────────────
    // 4. JOBS & MANPOWER HIRING ENDPOINTS
    // ───────────────────────────────────────────────────────────

    } else if (path == '/jobs' && method == 'GET') {
      data = {'items': _jobs, 'total': _jobs.length, 'data': _jobs};
    } else if (path == '/jobs' && method == 'POST') {
      final body = options.data is Map ? Map<String, dynamic>.from(options.data as Map) : <String, dynamic>{};
      final newJob = {
        'id': 'job_${DateTime.now().millisecondsSinceEpoch}',
        'company': _subcontractorProfile['companyName'],
        'status': 'active',
        'applicantsCount': 0,
        'saved': false,
        'applied': false,
        'createdAt': DateTime.now().toIso8601String(),
        ...body,
      };
      _jobs.insert(0, newJob);
      data = newJob;
    } else if (path.startsWith('/jobs/') && method == 'GET') {
      final jobId = path.split('/')[2];
      data = _jobs.firstWhere((j) => j['id'] == jobId, orElse: () => _jobs.first);
    } else if (path.startsWith('/jobs/') && path.endsWith('/close') && method == 'POST') {
      final jobId = path.split('/')[2];
      for (final j in _jobs) {
        if (j['id'] == jobId) j['status'] = 'closed';
      }
      data = {'id': jobId, 'status': 'closed'};
    } else if (path.startsWith('/applications') && method == 'GET') {
      data = {'items': _applications, 'data': _applications};
    } else if (path.startsWith('/applications/') && path.endsWith('/status') && method == 'PATCH') {
      final appId = path.split('/')[2];
      final body = options.data is Map ? Map<String, dynamic>.from(options.data as Map) : <String, dynamic>{};
      for (final a in _applications) {
        if (a['id'] == appId) a['status'] = body['status'] ?? 'shortlisted';
      }
      data = {'id': appId, 'status': body['status'] ?? 'shortlisted'};
    } else if (path == '/applications/bulk-shortlist' && method == 'POST') {
      data = {'updated': 2, 'message': 'Applications shortlisted successfully'};

    // ───────────────────────────────────────────────────────────
    // 5. MESSAGES & NOTIFICATIONS ENDPOINTS
    // ───────────────────────────────────────────────────────────

    } else if (path == '/conversations' && method == 'GET') {
      data = {'items': _conversations, 'data': _conversations};
    } else if (path.startsWith('/conversations/') && path.endsWith('/messages') && method == 'POST') {
      final text = (options.data is Map) ? (options.data['text'] ?? options.data['content'] ?? '') : '';
      data = {
        'id': 'm_${DateTime.now().millisecondsSinceEpoch}',
        'content': text,
        'text': text,
        'isMine': true,
        'createdAt': DateTime.now().toIso8601String(),
      };
    } else if (path == '/notifications' && method == 'GET') {
      data = {'items': _notifications, 'data': _notifications};
    } else if (path.startsWith('/notifications/') && method == 'PATCH') {
      data = {'isRead': true};

    // ───────────────────────────────────────────────────────────
    // 6. COMMUNITY & INDUSTRY POSTS (FEED)
    // ───────────────────────────────────────────────────────────

    } else if (path == '/posts' && method == 'GET') {
      data = {
        'items': _feedPosts,
        'data': {
          'items': _feedPosts,
          'total': _feedPosts.length,
          'totalPages': 1,
        },
        'total': _feedPosts.length,
      };
    } else if (path == '/posts' && method == 'POST') {
      final body = options.data is Map ? Map<String, dynamic>.from(options.data as Map) : <String, dynamic>{};
      final newPost = {
        'id': 'post_${DateTime.now().millisecondsSinceEpoch}',
        'title': body['title'] ?? 'Site Update',
        'description': body['description'] ?? body['content'] ?? '',
        'content': body['description'] ?? body['content'] ?? '',
        'location': body['location'] ?? 'Bengaluru, Karnataka',
        'tags': body['tags'] ?? ['SiteUpdate'],
        'authorName': _subcontractorProfile['companyName'],
        'authorRole': 'Subcontractor',
        'likesCount': 0,
        'commentsCount': 0,
        'sharesCount': 0,
        'isLiked': false,
        'isMyPost': true,
        'photos': body['photos'] ?? [],
        'createdAt': DateTime.now().toIso8601String(),
        ...body,
      };
      _feedPosts.insert(0, newPost);
      data = {'data': newPost, 'items': [newPost], ...newPost};
    } else if (path.startsWith('/posts/') && path.endsWith('/like') && method == 'POST') {
      data = {'success': true, 'liked': true};
    } else if (path.startsWith('/posts/') && path.endsWith('/comments') && method == 'GET') {
      data = {'items': [], 'total': 0};
    } else if (path.startsWith('/posts/') && path.endsWith('/comments') && method == 'POST') {
      data = {'success': true, 'id': 'cmt_${DateTime.now().millisecondsSinceEpoch}'};

    // ───────────────────────────────────────────────────────────
    // 7. DOCUMENTS & FILE UPLOADS
    // ───────────────────────────────────────────────────────────

    } else if ((path == '/documents/upload' || path == '/documents') && method == 'POST') {
      data = {
        'url': 'https://storage.neon.tech/uploads/mock_subcontractor_doc.pdf',
        'key': 'mock_subcontractor_doc.pdf',
      };
    } else if (path == '/profile' && method == 'GET') {
      data = _subcontractorProfile;
    } else {
      // Default generic fallback response for any unhandled path
      data = {
        'success': true,
        'message': 'Mock static response for $method $path',
      };
    }

    // Resolve successfully with unified standard structure
    handler.resolve(
      Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'message': 'Success',
          'data': data,
          ...((data is Map<String, dynamic>) ? data : <String, dynamic>{}),
        },
      ),
    );
  }
}
