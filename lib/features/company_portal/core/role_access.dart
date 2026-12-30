import 'package:get/get.dart';

import 'company_portal_repository.dart';

/// Application tabs available in the Company Portal bottom navigation.
enum AppTab {
  home,
  hiring,
  jobSeeker,
  projects,
  accounts,
  cashbook,
  attendance,
  inventory,
  fleet,
  subcontractor,
  chats,
  settings,
}

/// Role-based access control for Company Portal UI tabs.
class RoleAccess extends GetxController {
  static const _key = 'teamRole';
  static const _nameKey = 'userName';

  final RxString role = ''.obs;

  /// Display name of the signed-in team member (owner, HR, PM, ...).
  final RxString userName = ''.obs;

  static const Map<String, List<AppTab>> _restrictedTabs = {
    'project_manager': [AppTab.projects, AppTab.settings],
    'hr_recruiter': [
      AppTab.jobSeeker,
      AppTab.subcontractor,
      AppTab.chats,
      AppTab.settings,
    ],
    'accountant': [
      AppTab.cashbook,
      AppTab.attendance,
      AppTab.inventory,
      AppTab.fleet,
      AppTab.settings,
    ],
  };

  static const List<AppTab> _allTabs = [
    AppTab.home,
    AppTab.hiring,
    AppTab.projects,
    AppTab.accounts,
    AppTab.settings,
  ];

  List<AppTab> get tabs => _restrictedTabs[role.value] ?? _allTabs;

  bool get isRestricted => _restrictedTabs.containsKey(role.value);

  AppTab get primaryTab => tabs.first;

  String get label {
    switch (role.value) {
      case 'project_manager':
        return 'Project Manager';
      case 'hr_recruiter':
        return 'HR / Recruiter';
      case 'accountant':
        return 'Accountant';
      case 'owner':
        return 'Owner';
      case 'admin':
        return 'Admin';
      case 'site_supervisor':
        return 'Site Supervisor';
      case 'viewer':
        return 'Viewer';
      default:
        return 'Full admin';
    }
  }

  String get chipLabel {
    switch (role.value) {
      case 'owner':
        return 'Company Owner';
      case 'admin':
        return 'Admin';
      case 'project_manager':
        return 'Project Manager';
      case 'accountant':
        return 'Accountant';
      case 'hr_recruiter':
        return 'HR (Human Resources)';
      case 'site_supervisor':
        return 'Site Supervisor';
      case 'viewer':
        return 'Viewer';
      default:
        return 'Full admin';
    }
  }

  Future<void> save(String? newRole) async {
    final r = (newRole ?? '').trim();
    role.value = r;
    if (r.isEmpty) {
      await CompanyPortalRepository.deleteKey(_key);
    } else {
      await CompanyPortalRepository.writeKey(_key, r);
    }
  }

  Future<void> saveName(String? newName) async {
    final n = (newName ?? '').trim();
    userName.value = n;
    if (n.isEmpty) {
      await CompanyPortalRepository.deleteKey(_nameKey);
    } else {
      await CompanyPortalRepository.writeKey(_nameKey, n);
    }
  }

  Future<void> load() async {
    final saved = await CompanyPortalRepository.readKey(_key);
    role.value = saved ?? '';
    final savedName = await CompanyPortalRepository.readKey(_nameKey);
    if (savedName != null && savedName.trim().isNotEmpty) {
      userName.value = savedName.trim();
    }
  }

  Future<void> clear() async {
    role.value = '';
    userName.value = '';
    await CompanyPortalRepository.deleteKey(_key);
    await CompanyPortalRepository.deleteKey(_nameKey);
  }

  Future<void> refreshRole(CompanyPortalRepository repo) async {
    try {
      final res = await repo.getCompanyTeam();
      final current = res['currentMember'] is Map
          ? Map<String, dynamic>.from(res['currentMember'] as Map)
          : null;
      final memberRole = current?['memberRole']?.toString();
      if (memberRole != null && memberRole.isNotEmpty) {
        await save(memberRole);
      }

      final currentUserId = current?['userId']?.toString();
      final currentMemberId = current?['memberId']?.toString();
      String? name;
      final members = res['members'];
      if (members is List) {
        for (final m in members) {
          if (m is! Map) continue;
          final matchesUser =
              currentUserId != null && m['userId']?.toString() == currentUserId;
          final matchesMember =
              currentMemberId != null && m['id']?.toString() == currentMemberId;
          if (matchesUser || matchesMember) {
            final u = m['user'];
            if (u is Map) {
              name = (u['fullName'] ?? u['name'])?.toString();
            }
            break;
          }
        }
      }
      if ((name == null || name.trim().isEmpty) && current?['user'] is Map) {
        final u = Map<String, dynamic>.from(current!['user'] as Map);
        name = (u['fullName'] ?? u['name'])?.toString();
      }
      if (name != null && name.trim().isNotEmpty) {
        await saveName(name);
      }
    } catch (_) {
      // Keep the saved role/name on failure.
    }
  }

  @override
  void onInit() {
    super.onInit();
    load();
  }
}
