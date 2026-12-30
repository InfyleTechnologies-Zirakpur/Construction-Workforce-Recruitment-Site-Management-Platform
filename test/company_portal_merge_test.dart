import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:construction_workforce_recruitment_site_management_platform/core/config/demo_auto_login_config.dart';
import 'package:construction_workforce_recruitment_site_management_platform/features/company_portal/auth/company_portal_auth_controller.dart';
import 'package:construction_workforce_recruitment_site_management_platform/features/company_portal/auth/company_portal_login_view.dart';
import 'package:construction_workforce_recruitment_site_management_platform/features/company_portal/chat/chat_controller.dart';
import 'package:construction_workforce_recruitment_site_management_platform/features/company_portal/core/role_access.dart';
import 'package:construction_workforce_recruitment_site_management_platform/features/company_portal/hiring/hiring_controller.dart';
import 'package:construction_workforce_recruitment_site_management_platform/features/company_portal/hiring/hiring_post_card.dart';
import 'package:construction_workforce_recruitment_site_management_platform/features/company_portal/hiring/hiring_view.dart';
import 'package:construction_workforce_recruitment_site_management_platform/features/company_portal/hiring/manage_work_applicants_view.dart';
import 'package:construction_workforce_recruitment_site_management_platform/features/company_portal/hiring/subcontract_work_card.dart';
import 'package:construction_workforce_recruitment_site_management_platform/features/company_portal/projects/projects_controller.dart';
import 'package:construction_workforce_recruitment_site_management_platform/features/company_portal/settings/company_team_controller.dart';
import 'package:construction_workforce_recruitment_site_management_platform/features/company_portal/settings/roles_team_view.dart';
import 'package:construction_workforce_recruitment_site_management_platform/features/company_portal/settings/settings_controller.dart';
import 'package:construction_workforce_recruitment_site_management_platform/features/company_portal/settings/settings_view.dart';
import 'package:construction_workforce_recruitment_site_management_platform/features/company_portal/tenders/tender_controller.dart';
import 'package:construction_workforce_recruitment_site_management_platform/screens/auth/choose_role_screen.dart';
import 'package:construction_workforce_recruitment_site_management_platform/screens/auth/login_screen.dart';

class _FakeSettingsController extends GetxController
    implements SettingsController {
  @override
  final loading = false.obs;
  @override
  final profile = <String, dynamic>{
    'name': 'Alex Rivera',
    'company': 'BuildHire Infra',
    'email': 'alex@buildhire.in',
    'phone': '9988001122',
  }.obs;
  @override
  final settings = <String, dynamic>{
    'urgentAlerts': true,
    'appNotifications': true,
    'whatsappNotifications': false,
    'language': 'English',
    'themeMode': 'system',
  }.obs;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProjectsForSettings extends GetxController
    implements ProjectsController {
  @override
  final sites = <Map<String, dynamic>>[].obs;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCompanyTeamController extends GetxController
    implements CompanyTeamController {
  @override
  final loading = false.obs;
  @override
  final saving = false.obs;
  @override
  final companyName = 'BuildHire Infra'.obs;
  @override
  final members = <Map<String, dynamic>>[].obs;
  @override
  final currentMember = <String, dynamic>{
    'userId': 'u-owner',
    'memberRole': 'owner',
    'permissions': ['settings:manage_team'],
  }.obs;
  @override
  final roleCatalog = <Map<String, dynamic>>[
    {
      'role': 'owner',
      'label': 'Owner',
      'description': 'Full access to company workspace',
      'resources': [
        {'label': 'Hiring'},
        {'label': 'Projects'},
        {'label': 'Accounts'},
        {'label': 'Settings'},
      ],
    },
    {
      'role': 'project_manager',
      'label': 'Project Manager',
      'description': 'Manages assigned sites & attendance',
      'resources': [
        {'label': 'Projects'},
        {'label': 'Attendance'},
      ],
    },
    {
      'role': 'hr_recruiter',
      'label': 'HR / Recruiter',
      'description': 'Manages hiring posts & applicants',
      'resources': [
        {'label': 'Hiring'},
        {'label': 'Chats'},
      ],
    },
  ].obs;
  @override
  final error = RxnString();

  String? lastUpdatedRoleId;
  String? lastUpdatedRole;
  (String, String)? lastStatusUpdate;
  Map<String, dynamic>? lastUpdatedMember;
  Map<String, dynamic>? lastCreatedRole;

  @override
  bool get canManage => true;

  @override
  String get currentRole => 'owner';

  @override
  Future<void> load() async {}

  @override
  String roleLabel(String role) {
    for (final r in roleCatalog) {
      if (r['role']?.toString() == role) return r['label'].toString();
    }
    return role;
  }

  @override
  Future<String?> createRole({
    required String fullName,
    required String phone,
    required String password,
    required String memberRole,
    String? email,
  }) async {
    lastCreatedRole = {
      'fullName': fullName,
      'phone': phone,
      'password': password,
      'memberRole': memberRole,
      'email': email,
    };
    return null;
  }

  @override
  Future<String?> updateRole(String memberId, String memberRole) async {
    lastUpdatedRoleId = memberId;
    lastUpdatedRole = memberRole;
    return null;
  }

  @override
  Future<String?> updateMember({
    required String memberId,
    String? fullName,
    String? phone,
    String? email,
    String? password,
    String? memberRole,
    String? status,
  }) async {
    lastUpdatedMember = {
      'memberId': memberId,
      'fullName': fullName,
      'phone': phone,
      'email': email,
      'password': password,
      'memberRole': memberRole,
      'status': status,
    };
    return null;
  }

  @override
  Future<String?> updateMemberStatus(
    String memberId,
    String status,
    String name,
  ) async {
    lastStatusUpdate = (memberId, status);
    return null;
  }

  @override
  Future<String?> removeMember(String memberId, String name) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHiringController extends GetxController implements HiringController {
  String? lastChatKey;
  String? lastChatMessage;
  String? deletedChatKey;
  Map<String, List<String>> updatedTagsByKey = {};

  @override
  final selectedTab = 0.obs;
  @override
  final jobs = <Map<String, dynamic>>[].obs;
  @override
  final applicantsByJob = <String, List<Map<String, dynamic>>>{}.obs;
  @override
  final workPosts = <Map<String, dynamic>>[].obs;
  @override
  final workApplications = <Map<String, dynamic>>[].obs;
  @override
  final deletingJobIds = <String>{}.obs;
  @override
  final deletingWorkIds = <String>{}.obs;
  @override
  final jobStatusCounts = <String, int>{
    'active': 0,
    'closed': 0,
    'draft': 0,
    'total': 0,
  }.obs;
  @override
  final jobStatusLoading = false.obs;
  @override
  final applicantChatMeta = <String, Map<String, dynamic>>{}.obs;

  final rxThreads = <Map<String, dynamic>>[].obs;

  @override
  int get pendingApplicationsCount => 0;

  @override
  List<Map<String, dynamic>> applicantsForJob(String jobId) =>
      applicantsByJob[jobId] ?? const [];

  @override
  List<Map<String, dynamic>> applicationsForWork(String postId) =>
      workApplications.where((a) => a['postId'].toString() == postId).toList();

  @override
  List<Map<String, dynamic>> get allCompanyChatThreads => rxThreads.toList();

  @override
  List<Map<String, dynamic>> get shortlistedAndHiredThreads =>
      rxThreads.toList();

  @override
  Future<void> sendApplicantMessage(String chatKey, String text) async {
    lastChatKey = chatKey;
    lastChatMessage = text;
  }

  @override
  Future<void> updateApplicantChatTags(
    String chatKey,
    List<String> tags,
  ) async {
    updatedTagsByKey[chatKey] = List<String>.from(tags);
    final idx = rxThreads.indexWhere((t) => t['key'] == chatKey);
    if (idx != -1) {
      rxThreads[idx] = {
        ...rxThreads[idx],
        'customTags': List<String>.from(tags),
      };
      rxThreads.refresh();
    }
  }

  @override
  Future<void> deleteApplicantChat(String chatKey) async {
    deletedChatKey = chatKey;
    rxThreads.removeWhere((t) => t['key'] == chatKey);
  }

  @override
  Future<void> loadAll({bool silent = false}) async {}

  @override
  Future<void> refreshApplications() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeTenderController extends GetxController implements TenderController {
  @override
  Future<void> loadAll() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeChatController extends GetxController implements ChatController {
  @override
  final conversations = <Map<String, dynamic>>[].obs;
  String? deletedConvId;
  Map<String, List<String>> updatedConvTags = {};

  @override
  Future<void> loadConversations() async {}

  @override
  Future<void> updateTags(String conversationId, List<String> tags) async {
    updatedConvTags[conversationId] = List<String>.from(tags);
    final idx = conversations.indexWhere((c) => c['id'] == conversationId);
    if (idx != -1) {
      conversations[idx] = {
        ...conversations[idx],
        'customTags': List<String>.from(tags),
      };
      conversations.refresh();
    }
  }

  @override
  Future<void> deleteConversation(String conversationId) async {
    deletedConvId = conversationId;
    conversations.removeWhere((c) => c['id'] == conversationId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('CompanyPortalAuthController phone helpers', () {
    test('normalizes +91 and leading 0 prefixes', () {
      expect(
        CompanyPortalAuthController.normalizePhone('+91 98765-43210'),
        '9876543210',
      );
      expect(
        CompanyPortalAuthController.normalizePhone('09876543210'),
        '9876543210',
      );
      expect(
        CompanyPortalAuthController.normalizePhone('9988001122'),
        '9988001122',
      );
    });

    test('validates Indian 10-digit mobile numbers', () {
      expect(
        CompanyPortalAuthController.validateIndianPhone(''),
        'Mobile number is required',
      );
      expect(
        CompanyPortalAuthController.validateIndianPhone('98765'),
        'Enter a valid 10-digit mobile number',
      );
      expect(
        CompanyPortalAuthController.validateIndianPhone('5876543210'),
        'Mobile number must start with 6, 7, 8, or 9',
      );
      expect(
        CompanyPortalAuthController.validateIndianPhone('9876543210'),
        isNull,
      );
    });
  });

  group('DemoAutoLoginConfig mapping', () {
    test('resolves all 6 dummy demo accounts accurately', () {
      expect(DemoAutoLoginConfig.enabled, isTrue);
      expect(
        DemoAutoLoginConfig.jobSeekerPasswordFor('9369258014'),
        'Tiger@90',
      );
      expect(
        DemoAutoLoginConfig.jobSeekerPasswordFor('+91 9369258014'),
        'Tiger@90',
      );
      expect(DemoAutoLoginConfig.isSubcontractorDemo('9878261754'), isTrue);
      expect(DemoAutoLoginConfig.isCompanyDemo('9988001122'), isTrue);
      expect(
        DemoAutoLoginConfig.companyRolePasswordFor('9638052147'),
        'pass1234',
      );
      expect(
        DemoAutoLoginConfig.companyRolePasswordFor('9876500011'),
        'pass1234',
      );
      expect(
        DemoAutoLoginConfig.companyRolePasswordFor('9876500099'),
        'pass1234',
      );
      expect(DemoAutoLoginConfig.jobSeekerPasswordFor('9999999999'), isNull);
    });
  });

  group('RoleAccess tab matrix', () {
    test('returns full tabs for unrestricted roles', () {
      final access = RoleAccess();
      access.role.value = 'owner';
      expect(access.isRestricted, isFalse);
      expect(access.tabs, [
        AppTab.home,
        AppTab.hiring,
        AppTab.projects,
        AppTab.accounts,
        AppTab.settings,
      ]);
      expect(access.primaryTab, AppTab.home);
    });

    test(
      'returns restricted tabs for project_manager, hr_recruiter, accountant',
      () {
        final access = RoleAccess();

        access.role.value = 'project_manager';
        expect(access.isRestricted, isTrue);
        expect(access.tabs, [AppTab.projects, AppTab.settings]);
        expect(access.primaryTab, AppTab.projects);

        access.role.value = 'hr_recruiter';
        expect(access.isRestricted, isTrue);
        expect(access.tabs, [
          AppTab.jobSeeker,
          AppTab.subcontractor,
          AppTab.chats,
          AppTab.settings,
        ]);
        expect(access.primaryTab, AppTab.jobSeeker);

        access.role.value = 'accountant';
        expect(access.isRestricted, isTrue);
        expect(access.tabs, [
          AppTab.cashbook,
          AppTab.attendance,
          AppTab.inventory,
          AppTab.fleet,
          AppTab.settings,
        ]);
        expect(access.primaryTab, AppTab.cashbook);
      },
    );
  });

  testWidgets(
    'ChooseRoleScreen displays Job Seeker, Sub Contractor, and Company cards',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const MaterialApp(home: ChooseRoleScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Choose your role'), findsOneWidget);
      expect(find.text('Job Seeker'), findsOneWidget);
      expect(find.text('Sub Contractor'), findsOneWidget);
      expect(find.text('Company'), findsOneWidget);
    },
  );

  testWidgets(
    'CompanyPortalLoginView back button navigates to ChooseRoleScreen when root',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() {
        tester.binding.setSurfaceSize(null);
        Get.reset();
      });

      await tester.pumpWidget(
        const GetMaterialApp(home: CompanyPortalLoginView()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      expect(find.byType(ChooseRoleScreen), findsOneWidget);
      expect(find.text('Choose your role'), findsOneWidget);
    },
  );

  testWidgets(
    'LoginScreen back button navigates to ChooseRoleScreen when root',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();

      expect(find.byType(ChooseRoleScreen), findsOneWidget);
      expect(find.text('Choose your role'), findsOneWidget);
    },
  );

  testWidgets(
    'SubcontractWorkCard renders applicant stats and actions like JobCard',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SubcontractWorkCard(
              workPost: const {
                'id': 'wp-1',
                'title': 'Brickwork - Block C',
                'trade': 'Masonry',
                'siteLocation': 'Andheri West, Mumbai',
                'budget': 250000,
                'duration': '45 days',
                'active': true,
                'postedAt': '2d ago',
              },
              applications: const [
                {'id': 'a1', 'status': 'applied'},
                {'id': 'a2', 'status': 'shortlisted'},
                {'id': 'a3', 'status': 'hired'},
                {'id': 'a4', 'status': 'rejected'},
              ],
              onManage: () {},
              onEdit: () {},
              onDelete: () {},
            ),
          ),
        ),
      );

      expect(find.text('Brickwork - Block C'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('4 Total Applicants'), findsOneWidget);
      expect(find.text('Applied'), findsOneWidget);
      expect(find.text('Shortlisted'), findsOneWidget);
      expect(find.text('Hired'), findsOneWidget);
      expect(find.text('Rejected'), findsOneWidget);
      expect(find.text('Manage Applicants'), findsOneWidget);
      expect(find.text('Edit Work'), findsOneWidget);
    },
  );

  testWidgets(
    'HiringPostCard renders JobCard-style layout and deleting skeleton',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                HiringPostCard(
                  title: 'Senior Site Engineer',
                  isActive: true,
                  statusLabel: 'Active',
                  location: 'Mohali, Punjab',
                  postedAt: 'Today',
                  highlightText: '₹1200/day',
                  metaItems: const ['Full-time', '2-5 years'],
                  applications: const [
                    {'id': '1', 'status': 'applied'},
                    {'id': '2', 'status': 'hired'},
                  ],
                  editLabel: 'Edit Job',
                  onManage: () {},
                  onEdit: () {},
                  onDelete: () {},
                ),
                const HiringPostCard(
                  title: 'Deleting Job',
                  isActive: false,
                  statusLabel: 'Closed',
                  location: 'Delhi',
                  postedAt: '1d ago',
                  applications: [],
                  editLabel: 'Edit Job',
                  deletingMessage:
                      'Deleting job post & notifying applicants...',
                  isDeleting: true,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Senior Site Engineer'), findsOneWidget);
      expect(find.text('2 Total Applicants'), findsOneWidget);
      expect(find.text('Edit Job'), findsOneWidget);
      expect(
        find.text('Deleting job post & notifying applicants...'),
        findsOneWidget,
      );
    },
  );

  group('ManageHiringApplicantsView review button and sheet', () {
    setUp(() {
      Get.testMode = true;
    });

    tearDown(() {
      Get.reset();
    });

    testWidgets(
      'Jobs mode shows Review Applicant and opens Candidate Review sheet',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 932));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final fakeCtrl = _FakeHiringController();
        Get.put<HiringController>(fakeCtrl);
        final rxApps = <Map<String, dynamic>>[
          {
            'id': 'app-1',
            'name': 'Ramesh Kumar',
            'phone': '9876543210',
            'email': 'ramesh@example.com',
            'experienceYears': 4,
            'expectedDailyWage': 950,
            'availableFrom': 'Immediate',
            'coverNote': 'Worked on 3 metro projects.',
            'status': 'applied',
          },
        ].obs;

        String? updatedAppId;
        String? updatedStatus;

        await tester.pumpWidget(
          GetMaterialApp(
            home: ManageHiringApplicantsView(
              itemId: 'job-1',
              title: 'Site Mason',
              badge: 'Masonry',
              subtitle: 'Mohali · ₹950/day',
              description: 'Need experienced mason',
              initiallyClosed: false,
              chatKeyPrefix: 'job:job-1',
              chatSeed: 'Hello',
              showQuoteAsBid: false,
              getApplications: () => rxApps.toList(),
              onToggleStatus: () async {},
              onStatusChange: (appId, nextStatus) async {
                updatedAppId = appId;
                updatedStatus = nextStatus;
              },
              onDeleteOne: (_) async {},
              onBulkDelete: (_) async {},
            ),
          ),
        );

        expect(find.text('Review Applicant'), findsOneWidget);
        expect(find.text('Review SubContractor'), findsNothing);

        await tester.tap(find.text('Review Applicant'));
        await tester.pumpAndSettle();

        expect(find.text('Candidate Review'), findsOneWidget);
        expect(find.text('Applied for: Site Mason'), findsOneWidget);
        expect(find.text('Candidate Documents & Resume'), findsOneWidget);
        expect(
          find.text('No documents attached to this profile'),
          findsOneWidget,
        );
        expect(find.text('Remark (sent as chat message)'), findsOneWidget);
        expect(find.text('Reject'), findsOneWidget);
        expect(find.text('Shortlist'), findsOneWidget);
        expect(find.text('Accept'), findsOneWidget);

        await tester.enterText(
          find.byType(TextField).last,
          'Please join site on Monday 9 AM',
        );
        await tester.tap(find.text('Accept'));
        await tester.pumpAndSettle();

        expect(updatedAppId, 'app-1');
        expect(updatedStatus, 'hired');
        expect(fakeCtrl.lastChatKey, 'job:job-1:app-1');
        expect(fakeCtrl.lastChatMessage, 'Please join site on Monday 9 AM');
      },
    );

    testWidgets(
      'Subcontractor mode shows Review SubContractor and opens SubContractor Review sheet',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 932));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final fakeCtrl = _FakeHiringController();
        Get.put<HiringController>(fakeCtrl);
        final rxApps = <Map<String, dynamic>>[
          {
            'id': 'sub-1',
            'name': 'Shree Buildcon',
            'company': 'Shree Infra Pvt Ltd',
            'phone': '9878261754',
            'quote': 250000,
            'experienceYears': 8,
            'status': 'applied',
            'documents': [
              {
                'type': 'resume',
                'originalFilename': 'Company_Profile.pdf',
                'fileUrl': 'https://example.com/profile.pdf',
              },
            ],
          },
        ].obs;

        String? updatedStatus;

        await tester.pumpWidget(
          GetMaterialApp(
            home: ManageHiringApplicantsView(
              itemId: 'work-1',
              title: 'RCC Foundation Work',
              badge: 'Civil',
              subtitle: 'Noida · ₹2.5L',
              description: 'Complete RCC footing work',
              initiallyClosed: false,
              chatKeyPrefix: 'work:work-1',
              chatSeed: 'Hello',
              showQuoteAsBid: true,
              getApplications: () => rxApps.toList(),
              onToggleStatus: () async {},
              onStatusChange: (_, nextStatus) async {
                updatedStatus = nextStatus;
              },
              onDeleteOne: (_) async {},
              onBulkDelete: (_) async {},
            ),
          ),
        );

        expect(find.text('Review SubContractor'), findsOneWidget);
        expect(find.text('Review Applicant'), findsNothing);

        await tester.tap(find.text('Review SubContractor'));
        await tester.pumpAndSettle();

        expect(find.text('SubContractor Review'), findsOneWidget);
        expect(find.text('Applied for: RCC Foundation Work'), findsOneWidget);
        expect(find.text('Bid Quote: '), findsOneWidget);
        expect(find.text('SubContractor Documents & Resume'), findsOneWidget);
        expect(find.text('Company_Profile.pdf'), findsOneWidget);
        expect(find.text('View'), findsOneWidget);

        await tester.tap(find.text('Shortlist'));
        await tester.pumpAndSettle();

        expect(updatedStatus, 'shortlisted');
      },
    );
  });

  group('SettingsView and RolesTeamView', () {
    setUp(() {
      Get.testMode = true;
    });

    tearDown(() {
      Get.reset();
    });

    testWidgets(
      'SettingsView navigates to RolesTeamView when unrestricted and hides it when restricted',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 932));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final roleAccess = RoleAccess()..role.value = 'owner';
        Get.put<RoleAccess>(roleAccess);
        Get.put<SettingsController>(_FakeSettingsController());
        Get.put<ProjectsController>(_FakeProjectsForSettings());
        final teamCtrl = _FakeCompanyTeamController();
        teamCtrl.members.assignAll([
          {
            'id': 'm1',
            'userId': 'u-owner',
            'memberRole': 'owner',
            'roleLabel': 'Owner',
            'status': 'active',
            'user': {
              'fullName': 'Alex Rivera',
              'phone': '9988001122',
              'email': 'alex@buildhire.in',
            },
          },
        ]);
        Get.put<CompanyTeamController>(teamCtrl);

        await tester.pumpWidget(
          GetMaterialApp(home: SettingsView(onNavigateToHiring: () {})),
        );
        await tester.pumpAndSettle();

        expect(find.text('Manage Roles & Team'), findsOneWidget);

        roleAccess.role.value = 'project_manager';
        await tester.pumpAndSettle();
        expect(find.text('Manage Roles & Team'), findsNothing);

        roleAccess.role.value = 'owner';
        await tester.pumpAndSettle();
        await tester.tap(find.text('Manage Roles & Team'));
        await tester.pumpAndSettle();

        expect(find.byType(RolesTeamView), findsOneWidget);
        expect(find.text('Roles & Team'), findsOneWidget);
        expect(find.text('Alex Rivera'), findsOneWidget);
      },
    );

    testWidgets(
      'RolesTeamView supports search, role & status filters, guide, and member detail role change',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 932));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final teamCtrl = _FakeCompanyTeamController();
        teamCtrl.members.assignAll([
          {
            'id': 'm1',
            'userId': 'u-owner',
            'memberRole': 'owner',
            'roleLabel': 'Owner',
            'status': 'active',
            'user': {
              'fullName': 'Alex Rivera',
              'phone': '9988001122',
              'email': 'alex@buildhire.in',
            },
          },
          {
            'id': 'm2',
            'userId': 'u-pm',
            'memberRole': 'project_manager',
            'roleLabel': 'Project Manager',
            'status': 'active',
            'user': {
              'fullName': 'Priya Sharma',
              'phone': '9638052147',
              'email': 'priya@buildhire.in',
            },
          },
          {
            'id': 'm3',
            'userId': 'u-hr',
            'memberRole': 'hr_recruiter',
            'roleLabel': 'HR / Recruiter',
            'status': 'disabled',
            'user': {'fullName': 'Karan Verma', 'phone': '9876500011'},
          },
        ]);
        Get.put<CompanyTeamController>(teamCtrl);

        await tester.pumpWidget(const GetMaterialApp(home: RolesTeamView()));
        await tester.pumpAndSettle();

        expect(find.text('Alex Rivera'), findsOneWidget);
        expect(find.text('Priya Sharma'), findsOneWidget);
        expect(find.text('Karan Verma'), findsOneWidget);

        // Search filter
        await tester.enterText(find.byType(TextField), 'Priya');
        await tester.pumpAndSettle();
        expect(find.text('Priya Sharma'), findsOneWidget);
        expect(find.text('Alex Rivera'), findsNothing);
        expect(find.text('Karan Verma'), findsNothing);

        // Clear filters
        await tester.tap(find.text('Clear filters'));
        await tester.pumpAndSettle();
        expect(find.text('Alex Rivera'), findsOneWidget);

        // Filter by Disabled summary tile
        await tester.tap(find.text('Disabled').first);
        await tester.pumpAndSettle();
        expect(find.text('Karan Verma'), findsOneWidget);
        expect(find.text('Priya Sharma'), findsNothing);

        await tester.tap(find.text('Clear filters'));
        await tester.pumpAndSettle();

        // Filter by role chip
        await tester.tap(find.text('Project Manager · 1'));
        await tester.pumpAndSettle();
        expect(find.text('Priya Sharma'), findsOneWidget);
        expect(find.text('Alex Rivera'), findsNothing);

        // Open member detail sheet & change role
        await tester.tap(find.text('Priya Sharma'));
        await tester.pumpAndSettle();
        expect(find.text('ROLE PERMISSIONS'), findsOneWidget);
        expect(find.text('CHANGE ROLE'), findsOneWidget);
        await tester.tap(find.text('HR / Recruiter').last);
        await tester.pumpAndSettle();
        expect(teamCtrl.lastUpdatedRoleId, 'm2');
        expect(teamCtrl.lastUpdatedRole, 'hr_recruiter');

        // Open role permissions guide sheet
        await tester.tap(find.byIcon(Icons.shield_outlined));
        await tester.pumpAndSettle();
        expect(find.text('Role Permissions Guide'), findsOneWidget);
        expect(
          find.text('Manages assigned sites & attendance'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'RolesTeamView supports disable login confirmation, edit user, and WhatsApp share after create role',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 932));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final teamCtrl = _FakeCompanyTeamController();
        teamCtrl.members.assignAll([
          {
            'id': 'm2',
            'userId': 'u-pm',
            'memberRole': 'project_manager',
            'roleLabel': 'Project Manager',
            'status': 'active',
            'user': {
              'fullName': 'Priya Sharma',
              'phone': '9638052147',
              'email': 'priya@buildhire.in',
            },
          },
        ]);
        Get.put<CompanyTeamController>(teamCtrl);

        await tester.pumpWidget(const GetMaterialApp(home: RolesTeamView()));
        await tester.pumpAndSettle();

        // 1. Disable login confirm dialog
        await tester.tap(find.text('Disable login'));
        await tester.pumpAndSettle();
        expect(find.text('Disable team login?'), findsOneWidget);
        await tester.tap(find.widgetWithText(TextButton, 'Disable login'));
        await tester.pumpAndSettle();
        expect(teamCtrl.lastStatusUpdate, ('m2', 'disabled'));

        // 2. Edit user sheet (update name + password -> opens WhatsApp share)
        await tester.tap(find.text('Edit user'));
        await tester.pumpAndSettle();
        expect(find.text('Edit User'), findsOneWidget);
        await tester.enterText(
          find.widgetWithText(TextField, 'Full name *'),
          'Priya Patel',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'New password (optional)'),
          'pass9876',
        );
        await tester.ensureVisible(find.text('Save Changes'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save Changes'));
        await tester.pumpAndSettle();
        expect(teamCtrl.lastUpdatedMember?['fullName'], 'Priya Patel');
        expect(teamCtrl.lastUpdatedMember?['password'], 'pass9876');
        expect(find.text('Share Login Details'), findsOneWidget);
        expect(find.text('Send on WhatsApp'), findsOneWidget);
        expect(find.text('Password: pass9876'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();

        // 3. Create Role sheet -> opens Share Login Details for WhatsApp
        await tester.tap(find.text('Create Role'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextField, 'Full name *'),
          'Ravi Singh',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Mobile number *'),
          '9876543210',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Login password *'),
          'Ravi@123',
        );
        await tester.ensureVisible(
          find.widgetWithText(ElevatedButton, 'Create Role'),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ElevatedButton, 'Create Role'));
        await tester.pumpAndSettle();
        expect(teamCtrl.lastCreatedRole?['fullName'], 'Ravi Singh');
        expect(teamCtrl.lastCreatedRole?['phone'], '9876543210');
        expect(find.text('Share Login Details'), findsOneWidget);
        expect(find.text('Send on WhatsApp'), findsOneWidget);
        expect(find.text('Mobile: +91 9876543210'), findsOneWidget);
        expect(find.text('Password: Ravi@123'), findsOneWidget);
      },
    );
  });

  group('HiringView Chats tab', () {
    setUp(() {
      Get.testMode = true;
    });

    tearDown(() {
      Get.reset();
    });

    testWidgets(
      'shows company Jobs & Subcontractor chats, supports search, filters, custom tags, and delete chat',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 932));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final hiringCtrl = _FakeHiringController();
        hiringCtrl.rxThreads.assignAll([
          {
            'key': 'job:j1:a1',
            'sourceType': 'job',
            'isCompanyChat': true,
            'name': 'Arjun Mason',
            'postTitle': 'Senior Mason',
            'headline': 'Senior Mason · Metro Builders',
            'status': 'shortlisted',
            'lastMessage': 'Can join on Monday',
            'customTags': <String>['Urgent'],
          },
          {
            'key': 'work:w1:wa1',
            'sourceType': 'subcontractor',
            'isCompanyChat': true,
            'name': 'Balaji Plastering',
            'postTitle': 'Block A Plastering',
            'headline': 'Block A Plastering · Balaji Infra',
            'status': 'hired',
            'lastMessage': 'Material delivered',
            'customTags': <String>[],
          },
        ]);

        final chatCtrl = _FakeChatController();
        chatCtrl.conversations.assignAll([
          {
            'id': 'conv-sub-1',
            'conversationType': 'tender',
            'tenderId': 't1',
            'tender': {'id': 't1', 'title': 'RCC Work Tender'},
            'seeker': {'fullName': 'Apex Concrete Works'},
            'lastMessage': 'Shared BOQ revision',
            'unreadCountCompany': 2,
            'customTags': <String>[],
          },
          // Non-company subcontractor-owned job conversation must stay hidden
          {
            'id': 'conv-other-1',
            'conversationType': 'job',
            'job': {'id': 'j-ext', 'ownerRole': 'subcontractor'},
            'seeker': {'fullName': 'Hidden External Worker'},
            'lastMessage': 'Should not appear',
            'customTags': <String>[],
          },
        ]);

        Get.put<HiringController>(hiringCtrl);
        Get.put<TenderController>(_FakeTenderController());
        Get.put<ChatController>(chatCtrl);

        await tester.pumpWidget(
          const GetMaterialApp(home: HiringView(lockedTab: 2)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Arjun Mason'), findsOneWidget);
        expect(find.text('Balaji Plastering'), findsOneWidget);
        expect(find.text('Apex Concrete Works'), findsOneWidget);
        expect(find.text('Hidden External Worker'), findsNothing);

        // Filter by Subcontractor segment
        await tester.tap(find.text('Subcontractor (2)'));
        await tester.pumpAndSettle();
        expect(find.text('Arjun Mason'), findsNothing);
        expect(find.text('Balaji Plastering'), findsOneWidget);
        expect(find.text('Apex Concrete Works'), findsOneWidget);

        // Reset segment to All
        await tester.tap(find.text('All (3)'));
        await tester.pumpAndSettle();

        // Filter by custom tag chip '# Urgent'
        await tester.ensureVisible(find.text('# Urgent'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('# Urgent'));
        await tester.pumpAndSettle();
        expect(find.text('Arjun Mason'), findsOneWidget);
        expect(find.text('Balaji Plastering'), findsNothing);

        await tester.tap(find.text('Clear filters'));
        await tester.pumpAndSettle();

        // Search across custom tag / title / message
        await tester.enterText(find.byType(TextField), 'BOQ revision');
        await tester.pumpAndSettle();
        expect(find.text('Apex Concrete Works'), findsOneWidget);
        expect(find.text('Arjun Mason'), findsNothing);

        await tester.tap(find.text('Clear filters'));
        await tester.pumpAndSettle();

        // Add custom tag to Subcontractor chat ('Balaji Plastering')
        await tester.tap(find.byIcon(Icons.label_outline_rounded).at(1));
        await tester.pumpAndSettle();
        expect(find.text('Custom Tags'), findsOneWidget);
        await tester.enterText(
          find.widgetWithText(TextField, 'Create custom tag'),
          'Call Tomorrow',
        );
        await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Add'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ElevatedButton, 'Add'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Save Tags'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save Tags'));
        await tester.pumpAndSettle();
        expect(hiringCtrl.updatedTagsByKey['work:w1:wa1'], ['Call Tomorrow']);
        expect(find.text('Call Tomorrow'), findsOneWidget);

        // Delete conversation with confirm dialog
        await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
        await tester.pumpAndSettle();
        expect(find.text('Delete chat?'), findsOneWidget);
        await tester.tap(find.widgetWithText(ElevatedButton, 'Delete'));
        await tester.pumpAndSettle();
        expect(hiringCtrl.deletedChatKey, 'job:j1:a1');
        expect(find.text('Arjun Mason'), findsNothing);
      },
    );

    testWidgets(
      'CHATS tab opens a new screen and Job/Work/Chat Details buttons display full descriptions & profiles',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 932));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final hiringCtrl = _FakeHiringController();
        hiringCtrl.jobs.assignAll([
          {
            'id': 'j1',
            'title': 'Senior Mason',
            'location': 'Mohali',
            'status': 'active',
            'description':
                'Handle brickwork and plaster supervision on Block A.',
            'salary': {'min': 950, 'max': 1100, 'unit': '/day'},
            'experience': {'min': 3, 'max': 6, 'unit': 'years'},
            'skills': ['Brickwork', 'Plaster'],
          },
        ]);
        hiringCtrl.applicantsByJob['j1'] = [
          {
            'id': 'a1',
            'name': 'Arjun Mason',
            'phone': '9876543210',
            'experienceYears': 5,
            'expectedDailyWage': 1000,
            'status': 'shortlisted',
            'coverNote': '5 years on residential towers',
          },
        ];
        hiringCtrl.workPosts.assignAll([
          {
            'id': 'w1',
            'title': 'Block A Plastering',
            'trade': 'Plaster Work',
            'siteLocation': 'Sector 70, Mohali',
            'budget': 350000,
            'duration': '30 days',
            'active': true,
            'description': 'Internal and external cement plaster for 4 floors.',
            'tradeRequirements': 'Mason, Helper',
          },
        ]);
        hiringCtrl.workApplications.assignAll([
          {
            'id': 'wa1',
            'postId': 'w1',
            'name': 'Balaji Plastering',
            'company': 'Balaji Infra',
            'phone': '9878261754',
            'quote': 340000,
            'status': 'hired',
          },
        ]);
        hiringCtrl.rxThreads.assignAll([
          {
            'key': 'job:j1:a1',
            'sourceType': 'job',
            'postId': 'j1',
            'appId': 'a1',
            'isCompanyChat': true,
            'name': 'Arjun Mason',
            'postTitle': 'Senior Mason',
            'headline': 'Senior Mason · Metro Builders',
            'status': 'shortlisted',
            'lastMessage': 'Can join Monday',
            'customTags': <String>[],
          },
        ]);

        final chatCtrl = _FakeChatController();
        Get.put<HiringController>(hiringCtrl);
        Get.put<TenderController>(_FakeTenderController());
        Get.put<ChatController>(chatCtrl);

        await tester.pumpWidget(const GetMaterialApp(home: HiringView()));
        await tester.pumpAndSettle();

        // 1. Job Details button shows full Job Description
        await tester.tap(find.text('Job Details'));
        await tester.pumpAndSettle();
        expect(find.text('JOB DESCRIPTION'), findsOneWidget);
        expect(
          find.text('Handle brickwork and plaster supervision on Block A.'),
          findsNWidgets(2),
        );
        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();

        // 2. Subcontractor View Work button shows Work Scope & Description
        await tester.tap(find.text('SUBCONTRACTOR'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('View Work'));
        await tester.pumpAndSettle();
        expect(find.text('WORK SCOPE & DESCRIPTION'), findsOneWidget);
        expect(
          find.text('Internal and external cement plaster for 4 floors.'),
          findsNWidgets(2),
        );
        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();

        // 3. Tapping CHATS opens a NEW pushed screen with Back button
        await tester.tap(find.text('CHATS'));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);
        expect(find.text('Arjun Mason'), findsOneWidget);

        // 4. Chat card Details button shows BOTH Candidate profile & Job Description
        await tester.tap(find.text('Candidate & Job Details'));
        await tester.pumpAndSettle();
        expect(find.text('JOB SEEKER PROFILE'), findsOneWidget);
        expect(find.text('JOB DESCRIPTION'), findsOneWidget);
        expect(
          find.text('Handle brickwork and plaster supervision on Block A.'),
          findsOneWidget,
        );
      },
    );
  });
}
