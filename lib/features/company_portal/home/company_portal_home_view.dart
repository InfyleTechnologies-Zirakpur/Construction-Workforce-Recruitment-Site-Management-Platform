import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../accounts/accounts_controller.dart';
import '../accounts/accounts_view.dart';
import '../chat/chat_controller.dart';
import '../core/company_portal_repository.dart';
import '../core/role_access.dart';
import '../feed/company_feed_controller.dart';
import '../feed/company_home_feed_view.dart';
import '../hiring/hiring_controller.dart';
import '../hiring/hiring_view.dart';
import '../notifications/company_notifications_view.dart';
import '../notifications/notifications_controller.dart';
import '../profile/company_portal_profile_form_view.dart';
import '../projects/projects_controller.dart';
import '../projects/projects_view.dart';
import '../settings/settings_controller.dart';
import '../settings/settings_view.dart';
import '../tenders/tender_controller.dart';

class CompanyPortalHomeView extends StatefulWidget {
  const CompanyPortalHomeView({super.key});

  @override
  State<CompanyPortalHomeView> createState() => _CompanyPortalHomeViewState();
}

class _CompanyPortalHomeViewState extends State<CompanyPortalHomeView>
    with WidgetsBindingObserver {
  final _tabIndex = 0.obs;
  late final RoleAccess _roleAccess;

  late final TenderController tenderCtrl;
  late final CompanyFeedController feedCtrl;
  late final ChatController chatCtrl;
  late final ProjectsController projectsCtrl;
  late final HiringController hiringCtrl;
  late final AccountsController accountsCtrl;
  late final SettingsController settingsCtrl;
  late final NotificationsController notificationsCtrl;

  T _ensureController<T extends GetxController>(T Function() create) {
    return Get.isRegistered<T>() ? Get.find<T>() : Get.put(create());
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!Get.isRegistered<CompanyPortalRepository>()) {
      Get.put(CompanyPortalRepository());
    }
    _roleAccess = _ensureController(RoleAccess.new);
    tenderCtrl = _ensureController(TenderController.new);
    feedCtrl = _ensureController(CompanyFeedController.new);
    chatCtrl = _ensureController(ChatController.new);
    final projectsAlreadyRegistered = Get.isRegistered<ProjectsController>();
    projectsCtrl = _ensureController(ProjectsController.new);
    if (projectsAlreadyRegistered) {
      projectsCtrl.clearCachedData();
      projectsCtrl.loadAll();
    }
    hiringCtrl = _ensureController(HiringController.new);
    accountsCtrl = _ensureController(AccountsController.new);
    settingsCtrl = _ensureController(SettingsController.new);
    notificationsCtrl = _ensureController(NotificationsController.new);

    ever(_tabIndex, (index) {
      final tabs = _roleAccess.tabs;
      if (index < 0 || index >= tabs.length) return;
      final tab = tabs[index];
      if (tab == AppTab.hiring ||
          tab == AppTab.jobSeeker ||
          tab == AppTab.subcontractor) {
        hiringCtrl.refreshApplications();
        notificationsCtrl.loadNotifications();
      } else if (tab == AppTab.chats) {
        chatCtrl.loadConversations();
      }
      final accountsSection = switch (tab) {
        AppTab.cashbook => 0,
        AppTab.attendance => 1,
        AppTab.inventory => 2,
        AppTab.fleet => 3,
        _ => null,
      };
      if (accountsSection != null) {
        accountsCtrl.selectedTab.value = accountsSection;
      }
    });

    _roleAccess.load();
    _roleAccess.refreshRole(Get.find<CompanyPortalRepository>());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      hiringCtrl.refreshApplications();
      notificationsCtrl.loadNotifications();
      tenderCtrl.loadAll();
      _roleAccess.refreshRole(Get.find<CompanyPortalRepository>());
    }
  }

  void _openProfile() {
    Get.to(
      () => CompanyPortalProfileFormView(
        profile: tenderCtrl.profile.value,
        isInitialSetup: false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.companyTheme(context),
      child: Obx(() {
        final tabs = _roleAccess.tabs;
        final idx = _tabIndex.value.clamp(0, tabs.length - 1);
        if (_tabIndex.value != idx) {
          _tabIndex.value = idx;
        }
        final companyName = tenderCtrl.profile.value?['name']?.toString();
        final memberName = _roleAccess.userName.value.trim();
        final roleChipLabel = _roleAccess.chipLabel;
        final headerTitle = memberName.isNotEmpty
            ? memberName
            : (companyName != null && companyName.trim().isNotEmpty)
                ? companyName
                : 'FlowHire';
        final unreadChats = chatCtrl.conversations.fold<int>(
          0,
          (sum, c) => sum + ((c['unreadCount'] as num?)?.toInt() ?? 0),
        );
        final hiringBadgeCount =
            unreadChats + hiringCtrl.pendingApplicationsCount;
        final unreadNotifications = notificationsCtrl.unreadCount;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            scrolledUnderElevation: 0,
            surfaceTintColor: Colors.transparent,
            toolbarHeight: 64,
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(1),
              child: Divider(height: 1, color: AppColors.border),
            ),
            title: GestureDetector(
              onTap: () => _tabIndex.value = 0,
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.companyPrimary,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.companyPrimary.withValues(alpha: 0.28),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Text(
                      'FH',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        color: AppColors.dark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          headerTitle,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.dark,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.companyTagBackground,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: AppColors.companyTagBorder,
                            ),
                          ),
                          child: Text(
                            roleChipLabel,
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.companyTagText,
                              letterSpacing: 0.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              if (_roleAccess.role.value == 'owner' ||
                  _roleAccess.role.value == 'admin' ||
                  _roleAccess.role.value.isEmpty)
                IconButton(
                  tooltip: 'Company Profile',
                  icon: const HugeIcon(
                    icon: HugeIcons.strokeRoundedBuilding02,
                    size: 21,
                    color: AppColors.textPrimary,
                    strokeWidth: 1.8,
                  ),
                  onPressed: _openProfile,
                ),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  IconButton(
                    tooltip: 'Notifications',
                    icon: const Icon(
                      Icons.notifications_none_rounded,
                      color: AppColors.textPrimary,
                      size: 23,
                    ),
                    onPressed: () {
                      notificationsCtrl.loadNotifications();
                      Get.to(() => const CompanyNotificationsView());
                    },
                  ),
                  if (unreadNotifications > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$unreadNotifications',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          body: Obx(() {
            final tabs = _roleAccess.tabs;
            final idx = _tabIndex.value.clamp(0, tabs.length - 1);
            return IndexedStack(
              index: idx,
              children: tabs.map((tab) {
                switch (tab) {
                  case AppTab.home:
                    return CompanyHomeFeedView(
                      onSwitchToWork: () =>
                          _tabIndex.value = tabs.indexOf(AppTab.hiring),
                      onOpenProfile: _openProfile,
                      onSwitchToProjects: () =>
                          _tabIndex.value = tabs.indexOf(AppTab.projects),
                      onSwitchToAccounts: () =>
                          _tabIndex.value = tabs.indexOf(AppTab.accounts),
                    );
                  case AppTab.hiring:
                    return const HiringView();
                  case AppTab.jobSeeker:
                    return const HiringView(lockedTab: 0);
                  case AppTab.subcontractor:
                    return const HiringView(lockedTab: 1);
                  case AppTab.chats:
                    return const HiringView(lockedTab: 2);
                  case AppTab.projects:
                    return const ProjectsView();
                  case AppTab.accounts:
                  case AppTab.cashbook:
                  case AppTab.attendance:
                  case AppTab.inventory:
                  case AppTab.fleet:
                    return const AccountsView();
                  case AppTab.settings:
                    return SettingsView(
                      onNavigateToHiring: () =>
                          _tabIndex.value = tabs.indexOf(AppTab.hiring),
                    );
                }
              }).toList(),
            );
          }),
          bottomNavigationBar: Obx(() {
            final tabs = _roleAccess.tabs;
            final idx = _tabIndex.value.clamp(0, tabs.length - 1);
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: AppColors.border, width: 1),
                ),
              ),
              child: BottomNavigationBar(
                currentIndex: idx,
                onTap: (v) => _tabIndex.value = v,
                backgroundColor: Colors.white,
                elevation: 0,
                type: BottomNavigationBarType.fixed,
                selectedItemColor: AppColors.companyPrimaryDark,
                unselectedItemColor: const Color(0xFF6B7280),
                selectedLabelStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 11,
                ),
                items: tabs.map((tab) {
                  final cfg = _tabConfig(tab);
                  final badgeCount = switch (tab) {
                    AppTab.hiring || AppTab.jobSeeker => hiringBadgeCount,
                    AppTab.chats => unreadChats,
                    _ => 0,
                  };
                  if (badgeCount > 0) {
                    return BottomNavigationBarItem(
                      icon: Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: _badgedIcon(cfg.icon, badgeCount),
                      ),
                      activeIcon: Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: _badgedIcon(cfg.activeIcon, badgeCount),
                      ),
                      label: cfg.label,
                    );
                  }
                  return BottomNavigationBarItem(
                    icon: Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: cfg.icon,
                    ),
                    activeIcon: Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: cfg.activeIcon,
                    ),
                    label: cfg.label,
                  );
                }).toList(),
              ),
            );
          }),
        );
      }),
    );
  }

  _TabConfig _tabConfig(AppTab tab) {
    switch (tab) {
      case AppTab.home:
        return _TabConfig(
          icon: const HugeIcon(
            icon: HugeIcons.strokeRoundedHome01,
            color: Color(0xFF6B7280),
            size: 21,
            strokeWidth: 1.8,
          ),
          activeIcon: const HugeIcon(
            icon: HugeIcons.strokeRoundedHome02,
            color: AppColors.companyPrimaryDark,
            size: 21,
            strokeWidth: 2.3,
          ),
          label: 'Home',
        );
      case AppTab.hiring:
        return _TabConfig(
          icon: const HugeIcon(
            icon: HugeIcons.strokeRoundedBriefcase01,
            color: Color(0xFF6B7280),
            size: 21,
            strokeWidth: 1.8,
          ),
          activeIcon: const HugeIcon(
            icon: HugeIcons.strokeRoundedBriefcase02,
            color: AppColors.companyPrimaryDark,
            size: 21,
            strokeWidth: 2.3,
          ),
          label: 'Hiring',
        );
      case AppTab.projects:
        return _TabConfig(
          icon: const Icon(Icons.folder_copy_outlined, size: 21),
          activeIcon: const Icon(Icons.folder_copy_rounded, size: 21),
          label: 'Projects',
        );
      case AppTab.accounts:
        return _TabConfig(
          icon: const Icon(Icons.account_balance_wallet_outlined, size: 21),
          activeIcon: const Icon(
            Icons.account_balance_wallet_rounded,
            size: 21,
          ),
          label: 'Accounts',
        );
      case AppTab.cashbook:
        return _TabConfig(
          icon: const Icon(Icons.menu_book_outlined, size: 21),
          activeIcon: const Icon(Icons.menu_book_rounded, size: 21),
          label: 'Cashbook',
        );
      case AppTab.attendance:
        return _TabConfig(
          icon: const Icon(Icons.people_outline_rounded, size: 21),
          activeIcon: const Icon(Icons.people_rounded, size: 21),
          label: 'Attendance',
        );
      case AppTab.inventory:
        return _TabConfig(
          icon: const Icon(Icons.inventory_2_outlined, size: 21),
          activeIcon: const Icon(Icons.inventory_2_rounded, size: 21),
          label: 'Inventory',
        );
      case AppTab.fleet:
        return _TabConfig(
          icon: const Icon(Icons.build_outlined, size: 21),
          activeIcon: const Icon(Icons.build_rounded, size: 21),
          label: 'Fleet',
        );
      case AppTab.jobSeeker:
        return _TabConfig(
          icon: const Icon(Icons.person_search_outlined, size: 21),
          activeIcon: const Icon(Icons.person_search_rounded, size: 21),
          label: 'Job Seeker',
        );
      case AppTab.subcontractor:
        return _TabConfig(
          icon: const Icon(Icons.handyman_outlined, size: 21),
          activeIcon: const Icon(Icons.handyman_rounded, size: 21),
          label: 'Subcontractor',
        );
      case AppTab.chats:
        return _TabConfig(
          icon: const Icon(Icons.chat_bubble_outline_rounded, size: 21),
          activeIcon: const Icon(Icons.chat_bubble_rounded, size: 21),
          label: 'Chats',
        );
      case AppTab.settings:
        return _TabConfig(
          icon: const Icon(Icons.settings_outlined, size: 21),
          activeIcon: const Icon(Icons.settings_rounded, size: 21),
          label: 'Settings',
        );
    }
  }
}

class _TabConfig {
  final Widget icon;
  final Widget activeIcon;
  final String label;

  const _TabConfig({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

Widget _badgedIcon(Widget icon, int count) {
  if (count <= 0) return icon;
  return Stack(
    clipBehavior: Clip.none,
    children: [
      icon,
      Positioned(
        right: -7,
        top: -4,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            color: AppColors.error,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$count',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    ],
  );
}
