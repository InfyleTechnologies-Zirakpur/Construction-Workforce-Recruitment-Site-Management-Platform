import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/portal_widgets.dart';
import '../../../core/widgets/skeleton/company_portal_skeletons.dart';
import '../../../core/widgets/skeleton/smart_skeleton.dart';
import '../auth/company_portal_auth_controller.dart';
import 'company_team_controller.dart';

/// Full-screen workspace for viewing and managing company roles & team members
/// with search, role/status filters, sorting, role permission guide, and
/// member management actions.
class RolesTeamView extends StatefulWidget {
  const RolesTeamView({super.key});

  @override
  State<RolesTeamView> createState() => _RolesTeamViewState();
}

class _RolesTeamViewState extends State<RolesTeamView> {
  late final CompanyTeamController _ctrl;
  final _searchCtrl = TextEditingController();

  String _query = '';
  String _roleFilter = 'all';
  String _statusFilter = 'all'; // all | active | disabled
  String _sortBy = 'role'; // role | name | status

  static const _fallbackRoles = <Map<String, dynamic>>[
    {'role': 'admin', 'label': 'Admin'},
    {'role': 'project_manager', 'label': 'Project Manager'},
    {'role': 'accountant', 'label': 'Accountant'},
    {'role': 'hr_recruiter', 'label': 'HR / Recruiter'},
    {'role': 'site_supervisor', 'label': 'Site Supervisor'},
    {'role': 'viewer', 'label': 'Viewer'},
  ];

  static const _roleOrder = <String, int>{
    'owner': 0,
    'admin': 1,
    'project_manager': 2,
    'hr_recruiter': 3,
    'accountant': 4,
    'site_supervisor': 5,
    'viewer': 6,
  };

  @override
  void initState() {
    super.initState();
    _ctrl = Get.isRegistered<CompanyTeamController>()
        ? Get.find<CompanyTeamController>()
        : Get.put(CompanyTeamController());
    _ctrl.load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ───────────────────────── helpers ─────────────────────────

  double _scale(BuildContext context) =>
      (MediaQuery.sizeOf(context).width / 390).clamp(0.85, 1.15);

  List<Map<String, dynamic>> get _catalogRoles {
    final source = _ctrl.roleCatalog.isNotEmpty
        ? _ctrl.roleCatalog
        : _fallbackRoles;
    return source.where((r) => r['role'] != null).toList();
  }

  List<Map<String, dynamic>> get _assignableRoles =>
      _catalogRoles.where((r) => r['role'].toString() != 'owner').toList();

  Color _roleColor(String role) {
    switch (role) {
      case 'owner':
        return AppColors.companyPrimaryDark;
      case 'admin':
        return const Color(0xFF7C3AED);
      case 'project_manager':
        return AppColors.success;
      case 'accountant':
        return AppColors.info;
      case 'hr_recruiter':
        return AppColors.warning;
      case 'site_supervisor':
        return const Color(0xFF0EA5E9);
      default:
        return AppColors.textMuted;
    }
  }

  Map<String, dynamic>? _findRole(
    List<Map<String, dynamic>> roles,
    String key,
  ) {
    for (final r in roles) {
      if (r['role']?.toString() == key) return r;
    }
    return null;
  }

  Map<String, dynamic> _userOf(Map<String, dynamic> m) {
    return m['user'] is Map
        ? Map<String, dynamic>.from(m['user'] as Map)
        : const <String, dynamic>{};
  }

  String _nameOf(Map<String, dynamic> m) =>
      (_userOf(m)['fullName'] ?? m['fullName'] ?? 'Team member').toString();

  String _phoneOf(Map<String, dynamic> m) =>
      (_userOf(m)['phone'] ?? m['phone'] ?? '').toString();

  String _emailOf(Map<String, dynamic> m) =>
      (_userOf(m)['email'] ?? m['email'] ?? '').toString();

  String _roleKeyOf(Map<String, dynamic> m) =>
      (m['memberRole'] ?? 'viewer').toString();

  String _roleLabelOf(Map<String, dynamic> m) {
    final key = _roleKeyOf(m);
    return (m['roleLabel'] ?? _ctrl.roleLabel(key)).toString();
  }

  bool _isDisabled(Map<String, dynamic> m) =>
      m['status']?.toString().toLowerCase() == 'disabled';

  bool get _hasActiveFilters =>
      _query.trim().isNotEmpty ||
      _roleFilter != 'all' ||
      _statusFilter != 'all';

  void _clearFilters() {
    _searchCtrl.clear();
    setState(() {
      _query = '';
      _roleFilter = 'all';
      _statusFilter = 'all';
    });
  }

  List<Map<String, dynamic>> _filteredMembers(
    List<Map<String, dynamic>> members,
  ) {
    final q = _query.trim().toLowerCase();
    final list = members.where((m) {
      final roleKey = _roleKeyOf(m);
      final disabled = _isDisabled(m);

      if (_roleFilter != 'all') {
        if (_roleFilter == 'admins') {
          if (roleKey != 'owner' && roleKey != 'admin') return false;
        } else if (roleKey != _roleFilter) {
          return false;
        }
      }

      if (_statusFilter == 'active' && disabled) return false;
      if (_statusFilter == 'disabled' && !disabled) return false;

      if (q.isEmpty) return true;
      return [
        _nameOf(m),
        _phoneOf(m),
        _emailOf(m),
        _roleLabelOf(m),
        roleKey,
      ].any((field) => field.toLowerCase().contains(q));
    }).toList();

    int byName(Map<String, dynamic> a, Map<String, dynamic> b) =>
        _nameOf(a).toLowerCase().compareTo(_nameOf(b).toLowerCase());

    list.sort((a, b) {
      if (_sortBy == 'name') return byName(a, b);
      if (_sortBy == 'status') {
        final aDis = _isDisabled(a) ? 1 : 0;
        final bDis = _isDisabled(b) ? 1 : 0;
        if (aDis != bDis) return aDis.compareTo(bDis);
        return byName(a, b);
      }
      final aOrd = _roleOrder[_roleKeyOf(a)] ?? 99;
      final bOrd = _roleOrder[_roleKeyOf(b)] ?? 99;
      if (aOrd != bOrd) return aOrd.compareTo(bOrd);
      return byName(a, b);
    });

    return list;
  }

  Widget _tag(String text, Color fg, Color bg, [double size = 10.5]) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }

  Widget _resourceChips(List resources, {Color fill = Colors.white}) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: resources
          .whereType<Map>()
          .map(
            (res) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                (res['label'] ?? '').toString(),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _sectionLabel(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 10.5,
      fontWeight: FontWeight.w800,
      color: AppColors.textMuted,
    ),
  );

  // ───────────────────────── build ─────────────────────────

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.companyTheme(context),
      child: Obx(() {
        final loading = _ctrl.loading.value;
        final members = _ctrl.members;
        final canManage = _ctrl.canManage;
        final error = _ctrl.error.value;

        final filtered = _filteredMembers(members);
        final activeCount = members.where((m) => !_isDisabled(m)).length;
        final disabledCount = members.where(_isDisabled).length;
        final adminCount = members.where((m) {
          final rk = _roleKeyOf(m);
          return rk == 'owner' || rk == 'admin';
        }).length;

        final roleCounts = <String, int>{};
        for (final m in members) {
          final rk = _roleKeyOf(m);
          roleCounts[rk] = (roleCounts[rk] ?? 0) + 1;
        }

        final filterRoleEntries = <(String, String, int)>[
          ('all', 'All', members.length),
          ...{
            ..._catalogRoles.map((r) => r['role'].toString()),
            ...roleCounts.keys,
          }.map((rk) {
            final label =
                _findRole(_catalogRoles, rk)?['label']?.toString() ??
                _ctrl.roleLabel(rk);
            return (rk, label, roleCounts[rk] ?? 0);
          }),
        ];

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            toolbarHeight: 52,
            titleSpacing: 0,
            backgroundColor: AppColors.card,
            foregroundColor: AppColors.dark,
            elevation: 0,
            scrolledUnderElevation: 0,
            surfaceTintColor: Colors.transparent,
            leading: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 18,
                color: AppColors.dark,
              ),
              onPressed: () => Navigator.maybePop(context),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Roles & Team',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.dark,
                  ),
                ),
                Text(
                  '${members.length} member${members.length == 1 ? '' : 's'} · $activeCount active',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            // "Add" lives in the floating button, so the title has more room.
            actions: [
              IconButton(
                tooltip: 'Role permissions guide',
                icon: const Icon(
                  Icons.shield_outlined,
                  size: 20,
                  color: AppColors.dark,
                ),
                onPressed: () => _openRoleGuideSheet(context),
              ),
              IconButton(
                tooltip: 'Refresh team',
                icon: const Icon(
                  Icons.refresh_rounded,
                  size: 20,
                  color: AppColors.dark,
                ),
                onPressed: _ctrl.load,
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1, color: AppColors.border),
            ),
          ),
          floatingActionButton: canManage
              ? FloatingActionButton.extended(
                  onPressed: () => _openCreateRoleSheet(context),
                  backgroundColor: AppColors.companyPrimary,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                  label: const Text(
                    'Create Role',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                )
              : null,
          body: Column(
            children: [
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _summaryTile(
                          label: 'Total',
                          count: members.length,
                          color: AppColors.dark,
                          selected:
                              _statusFilter == 'all' && _roleFilter == 'all',
                          onTap: () => setState(() {
                            _statusFilter = 'all';
                            _roleFilter = 'all';
                          }),
                        ),
                        const SizedBox(width: 6),
                        _summaryTile(
                          label: 'Active',
                          count: activeCount,
                          color: AppColors.success,
                          selected: _statusFilter == 'active',
                          onTap: () => setState(
                            () => _statusFilter = _statusFilter == 'active'
                                ? 'all'
                                : 'active',
                          ),
                        ),
                        const SizedBox(width: 6),
                        _summaryTile(
                          label: 'Admins',
                          count: adminCount,
                          color: const Color(0xFF7C3AED),
                          selected: _roleFilter == 'admins',
                          onTap: () => setState(
                            () => _roleFilter = _roleFilter == 'admins'
                                ? 'all'
                                : 'admins',
                          ),
                        ),
                        const SizedBox(width: 6),
                        _summaryTile(
                          label: 'Disabled',
                          count: disabledCount,
                          color: AppColors.error,
                          selected: _statusFilter == 'disabled',
                          onTap: () => setState(
                            () => _statusFilter = _statusFilter == 'disabled'
                                ? 'all'
                                : 'disabled',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: _searchField()),
                        const SizedBox(width: 8),
                        _sortButton(),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: filterRoleEntries.map((entry) {
                          final (rk, label, count) = entry;
                          final selected = _roleFilter == rk;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(
                                rk == 'all'
                                    ? '$label ($count)'
                                    : '$label · $count',
                              ),
                              selected: selected,
                              showCheckmark: false,
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              selectedColor: AppColors.dark,
                              backgroundColor: Colors.white,
                              side: BorderSide(
                                color: selected
                                    ? AppColors.dark
                                    : AppColors.border,
                              ),
                              labelStyle: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? Colors.white
                                    : AppColors.textSecondary,
                              ),
                              onSelected: (_) => setState(
                                () => _roleFilter = selected && rk != 'all'
                                    ? 'all'
                                    : rk,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    if (_hasActiveFilters) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Text(
                            'Showing ${filtered.length} of ${members.length}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: _clearFilters,
                            child: const Text(
                              'Clear filters',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.companyPrimaryDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.border),
              Expanded(
                child: _memberList(
                  context,
                  loading: loading,
                  error: error,
                  isEmpty: members.isEmpty,
                  filtered: filtered,
                  canManage: canManage,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _searchField() {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );

    return TextField(
      controller: _searchCtrl,
      onChanged: (v) => setState(() => _query = v),
      textInputAction: TextInputAction.search,
      style: const TextStyle(fontSize: 13, color: AppColors.dark),
      decoration: InputDecoration(
        hintText: 'Search name, phone, email or role...',
        hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
        prefixIcon: const Icon(
          Icons.search_rounded,
          size: 19,
          color: AppColors.textSecondary,
        ),
        suffixIcon: _query.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close_rounded, size: 17),
                onPressed: () {
                  _searchCtrl.clear();
                  setState(() => _query = '');
                },
              ),
        filled: true,
        fillColor: AppColors.background,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        border: border(AppColors.border),
        enabledBorder: border(AppColors.border),
        focusedBorder: border(AppColors.companyPrimary, 1.5),
      ),
    );
  }

  Widget _sortButton() {
    const labels = {'role': 'Role', 'name': 'Name', 'status': 'Status'};

    PopupMenuItem<String> item(String value, String label) => PopupMenuItem(
      value: value,
      height: 36,
      child: Text(label, style: const TextStyle(fontSize: 12.5)),
    );

    return PopupMenuButton<String>(
      tooltip: 'Sort members',
      initialValue: _sortBy,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onSelected: (v) => setState(() => _sortBy = v),
      itemBuilder: (_) => [
        item('role', 'Sort by Role priority'),
        item('name', 'Sort by Name (A–Z)'),
        item('status', 'Sort by Status'),
      ],
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.sort_rounded, size: 17, color: AppColors.dark),
            const SizedBox(width: 4),
            Text(
              labels[_sortBy] ?? 'Role',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.dark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _memberList(
    BuildContext context, {
    required bool loading,
    required String? error,
    required bool isEmpty,
    required List<Map<String, dynamic>> filtered,
    required bool canManage,
  }) {
    // Keeps empty and error states scrollable on short screens.
    Widget centered(Widget child) => Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: child,
      ),
    );

    if (loading && isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(14),
        children: [
          SmartSkeleton.list(
            itemCount: 5,
            hasLeading: true,
            leadingIsCircle: true,
            subtitleWords: 2,
            hasMeta: false,
            hasTags: true,
          ),
        ],
      );
    }

    if (error != null && isEmpty) {
      return centered(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 38,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 10),
            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _ctrl.load,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (isEmpty) {
      return centered(
        PortalEmptyState(
          icon: Icons.groups_outlined,
          title: 'No team members yet',
          subtitle: canManage
              ? 'Create a role login with phone number and password so teammates can sign in.'
              : 'Only company owners and admins can add team members.',
          action: canManage
              ? ElevatedButton.icon(
                  onPressed: () => _openCreateRoleSheet(context),
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                  label: const Text('Create Role'),
                )
              : null,
        ),
      );
    }

    if (filtered.isEmpty) {
      return centered(
        PortalEmptyState(
          icon: Icons.search_off_rounded,
          title: 'No matching team members',
          subtitle:
              'Try a different search query or reset the role/status filters.',
          action: OutlinedButton(
            onPressed: _clearFilters,
            child: const Text('Clear filters'),
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.companyPrimary,
      onRefresh: _ctrl.load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 90),
        itemCount: filtered.length,
        itemBuilder: (_, i) => _memberCard(context, filtered[i], canManage),
      ),
    );
  }

  Widget _summaryTile({
    required String label,
    required int count,
    required Color color,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.08) : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? color : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────────────────── member card ─────────────────────────

  Widget _memberCard(
    BuildContext context,
    Map<String, dynamic> m,
    bool canManage,
  ) {
    final s = _scale(context);
    final name = _nameOf(m);
    final phone = _phoneOf(m);
    final email = _emailOf(m);
    final roleKey = _roleKeyOf(m);
    final disabled = _isDisabled(m);
    final memberId = m['id']?.toString() ?? '';
    final isCurrentUser =
        memberId.isNotEmpty &&
        m['userId']?.toString() == _ctrl.currentMember['userId']?.toString();
    final color = _roleColor(roleKey);
    final sites = m['assignedSiteIds'];
    final siteCount = sites is List ? sites.length : 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _openMemberDetailSheet(context, m, canManage),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 9, 4, 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 18 * s,
                  backgroundColor: color.withValues(alpha: 0.14),
                  child: Text(
                    AppFormatters.initials(name),
                    style: TextStyle(
                      fontSize: 12 * s,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5 * s,
                                fontWeight: FontWeight.w700,
                                color: AppColors.dark,
                              ),
                            ),
                          ),
                          if (isCurrentUser) ...[
                            const SizedBox(width: 6),
                            _tag(
                              'You',
                              AppColors.companyPrimaryDark,
                              AppColors.companyTagBackground,
                              9.5 * s,
                            ),
                          ],
                        ],
                      ),
                      if (phone.isNotEmpty || email.isNotEmpty)
                        Text(
                          [
                            if (phone.isNotEmpty) '+91 $phone',
                            if (email.isNotEmpty) email,
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11 * s,
                            color: AppColors.textMuted,
                          ),
                        ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 5,
                        runSpacing: 4,
                        children: [
                          _tag(
                            _roleLabelOf(m),
                            color,
                            color.withValues(alpha: 0.12),
                            10 * s,
                          ),
                          _tag(
                            disabled ? 'Login Disabled' : 'Active',
                            disabled ? AppColors.error : AppColors.success,
                            disabled
                                ? AppColors.errorSoft
                                : AppColors.successSoft,
                            10 * s,
                          ),
                          if (siteCount > 0)
                            _tag(
                              '$siteCount site${siteCount == 1 ? '' : 's'}',
                              AppColors.textSecondary,
                              const Color(0xFFF3F4F6),
                              10 * s,
                            ),
                        ],
                      ),
                      if (canManage &&
                          roleKey != 'owner' &&
                          memberId.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: Size(0, 30 * s),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 6 * s,
                                  ),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  textStyle: TextStyle(
                                    fontSize: 11 * s,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                onPressed: _ctrl.saving.value
                                    ? null
                                    : () => _openEditMemberSheet(context, m),
                                icon: Icon(Icons.edit_outlined, size: 13 * s),
                                label: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text('Edit user'),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: disabled
                                      ? AppColors.success
                                      : AppColors.warning,
                                  side: BorderSide(
                                    color:
                                        (disabled
                                                ? AppColors.success
                                                : AppColors.warning)
                                            .withValues(alpha: 0.45),
                                  ),
                                  minimumSize: Size(0, 30 * s),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 6 * s,
                                  ),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  textStyle: TextStyle(
                                    fontSize: 11 * s,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                onPressed: _ctrl.saving.value
                                    ? null
                                    : () => _confirmToggleStatus(
                                        context,
                                        memberId,
                                        name,
                                        disable: !disabled,
                                      ),
                                icon: Icon(
                                  disabled
                                      ? Icons.check_circle_outline_rounded
                                      : Icons.block_rounded,
                                  size: 13 * s,
                                ),
                                label: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    disabled ? 'Enable login' : 'Disable login',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (canManage && roleKey != 'owner' && memberId.isNotEmpty)
                  _memberMenu(context, m, memberId, name, roleKey, disabled),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _memberMenu(
    BuildContext context,
    Map<String, dynamic> member,
    String memberId,
    String name,
    String roleKey,
    bool disabled,
  ) {
    final s = _scale(context);
    final phone = _phoneOf(member);
    final roleLabel = _roleLabelOf(member);

    PopupMenuItem<String> item(
      String value,
      IconData icon,
      String label, {
      Color? color,
      bool selected = false,
    }) {
      return PopupMenuItem<String>(
        value: value,
        height: 34 * s,
        padding: EdgeInsets.symmetric(horizontal: 6 * s),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 8 * s, vertical: 6 * s),
          decoration: BoxDecoration(
            color: selected ? AppColors.companyTagBackground : null,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(icon, size: 15 * s, color: color ?? AppColors.textMuted),
              SizedBox(width: 8 * s),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5 * s,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: color ?? AppColors.dark,
                  ),
                ),
              ),
              if (selected)
                Icon(
                  Icons.check_rounded,
                  size: 15 * s,
                  color: AppColors.companyPrimaryDark,
                ),
            ],
          ),
        ),
      );
    }

    return PopupMenuButton<String>(
      tooltip: 'Manage member',
      padding: EdgeInsets.zero,
      icon: Icon(
        Icons.more_vert_rounded,
        size: 18 * s,
        color: AppColors.textMuted,
      ),
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      enabled: !_ctrl.saving.value,
      onSelected: (value) {
        if (value == '__edit__') {
          _openEditMemberSheet(context, member);
        } else if (value == '__share__') {
          _openShareCredentialsSheet(
            context,
            fullName: name,
            phone: phone,
            roleLabel: roleLabel,
          );
        } else if (value == '__remove__') {
          _confirmRemove(context, memberId, name);
        } else if (value == '__toggle_status__') {
          _confirmToggleStatus(context, memberId, name, disable: !disabled);
        } else if (value != roleKey) {
          _ctrl.updateRole(memberId, value);
        }
      },
      itemBuilder: (_) => [
        item(
          '__edit__',
          Icons.edit_outlined,
          'Edit user & role',
          color: AppColors.dark,
        ),
        if (phone.isNotEmpty)
          item(
            '__share__',
            Icons.share_outlined,
            'Share on WhatsApp',
            color: const Color(0xFF16A34A),
          ),
        const PopupMenuDivider(height: 8),
        for (final r in _assignableRoles)
          item(
            r['role'].toString(),
            Icons.person_outline_rounded,
            (r['label'] ?? r['role']).toString(),
            selected: r['role'].toString() == roleKey,
          ),
        const PopupMenuDivider(height: 8),
        item(
          '__toggle_status__',
          disabled ? Icons.check_circle_outline_rounded : Icons.block_rounded,
          disabled ? 'Enable login' : 'Disable login',
          color: disabled ? AppColors.success : AppColors.warning,
        ),
        item(
          '__remove__',
          Icons.person_remove_outlined,
          'Remove from team',
          color: AppColors.error,
        ),
      ],
    );
  }

  // ───────────────────────── sheets ─────────────────────────

  void _openMemberDetailSheet(
    BuildContext context,
    Map<String, dynamic> m,
    bool canManage,
  ) {
    final name = _nameOf(m);
    final phone = _phoneOf(m);
    final email = _emailOf(m);
    final roleKey = _roleKeyOf(m);
    final disabled = _isDisabled(m);
    final memberId = m['id']?.toString() ?? '';
    final color = _roleColor(roleKey);
    final resources = _findRole(_catalogRoles, roleKey)?['resources'];

    showPortalSheet(
      context,
      title: name,
      subtitle: _roleLabelOf(m),
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: color.withValues(alpha: 0.14),
                child: Text(
                  AppFormatters.initials(name),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (phone.isNotEmpty)
                      Text(
                        '+91 $phone',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.dark,
                        ),
                      ),
                    if (email.isNotEmpty)
                      Text(
                        email,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              StatusPill.tone(
                disabled ? 'Disabled' : 'Active',
                disabled ? 'red' : 'green',
              ),
            ],
          ),
          if (resources is List && resources.isNotEmpty) ...[
            const SizedBox(height: 12),
            _sectionLabel('ROLE PERMISSIONS'),
            const SizedBox(height: 6),
            _resourceChips(resources, fill: AppColors.background),
          ],
          if (canManage && roleKey != 'owner' && memberId.isNotEmpty) ...[
            const SizedBox(height: 14),
            _sectionLabel('CHANGE ROLE'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _assignableRoles.map((r) {
                final rk = r['role'].toString();
                final sel = rk == roleKey;
                final rc = _roleColor(rk);
                return ChoiceChip(
                  label: Text((r['label'] ?? rk).toString()),
                  selected: sel,
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                  selectedColor: rc.withValues(alpha: 0.16),
                  labelStyle: TextStyle(
                    fontSize: 11.5,
                    fontWeight: sel ? FontWeight.w700 : FontWeight.w600,
                    color: sel ? rc : AppColors.textSecondary,
                  ),
                  onSelected: (_) async {
                    if (sel) return;
                    Navigator.pop(ctx);
                    await _ctrl.updateRole(memberId, rk);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _openEditMemberSheet(context, m);
                    },
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit user'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _confirmToggleStatus(
                        context,
                        memberId,
                        name,
                        disable: !disabled,
                      );
                    },
                    icon: Icon(
                      disabled
                          ? Icons.check_circle_outline_rounded
                          : Icons.block_rounded,
                      size: 16,
                    ),
                    label: Text(disabled ? 'Enable' : 'Disable'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  _confirmRemove(context, memberId, name);
                },
                icon: const Icon(Icons.person_remove_outlined, size: 16),
                label: const Text('Remove from team'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _openRoleGuideSheet(BuildContext context) {
    final roles = _catalogRoles;
    showPortalSheet(
      context,
      title: 'Role Permissions Guide',
      subtitle: 'What each company role can view & manage',
      builder: (_) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: roles.map((r) {
          final key = r['role'].toString();
          final desc = (r['description'] ?? '').toString();
          final resources = r['resources'];
          final color = _roleColor(key);
          return Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _tag(
                  (r['label'] ?? key).toString(),
                  color,
                  color.withValues(alpha: 0.14),
                  11.5,
                ),
                if (desc.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    desc,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                if (resources is List && resources.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _resourceChips(resources),
                ],
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  void _confirmToggleStatus(
    BuildContext context,
    String memberId,
    String name, {
    required bool disable,
  }) {
    if (!disable) {
      _ctrl.updateMemberStatus(memberId, 'active', name);
      return;
    }
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text(
          'Disable team login?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: Text(
          '$name will be signed out and blocked from logging in until you re-enable access.',
          style: const TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              _ctrl.updateMemberStatus(memberId, 'disabled', name);
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.warning),
            child: const Text('Disable login'),
          ),
        ],
      ),
    );
  }

  void _confirmRemove(BuildContext context, String memberId, String name) {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text(
          'Remove team member?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: Text(
          '$name will lose access to this company. You can create a new role for them later.',
          style: const TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              _ctrl.removeMember(memberId, name);
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  void _openCreateRoleSheet(BuildContext context) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    var obscure = true;
    var busy = false;
    var shareOnWhatsApp = true;
    String? formError;

    final roles = _assignableRoles;
    var selectedRole = roles.any((r) => r['role'] == 'viewer')
        ? 'viewer'
        : (roles.isNotEmpty ? roles.first['role'].toString() : 'viewer');

    showPortalSheet(
      context,
      title: 'Create Role',
      subtitle: 'Add a teammate who signs in with phone number + password',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final selectedRoleData = _findRole(roles, selectedRole);
          final resources = selectedRoleData?['resources'];
          final selectedRoleLabel =
              (selectedRoleData?['label'] ?? _ctrl.roleLabel(selectedRole))
                  .toString();

          Future<void> submit() async {
            final name = nameCtrl.text.trim();
            final phoneErr = CompanyPortalAuthController.validateIndianPhone(
              phoneCtrl.text,
            );
            final phone = CompanyPortalAuthController.normalizePhone(
              phoneCtrl.text,
            );
            final email = emailCtrl.text.trim();
            final password = passCtrl.text;

            String? err;
            if (name.length < 2) {
              err = 'Enter the teammate full name.';
            } else if (phoneErr != null) {
              err = phoneErr;
            } else if (email.isNotEmpty && !email.contains('@')) {
              err = 'Enter a valid email or leave it blank.';
            } else if (password.length < 6) {
              err = 'Password must be at least 6 characters.';
            }
            if (err != null) {
              setSheetState(() => formError = err);
              return;
            }

            setSheetState(() {
              busy = true;
              formError = null;
            });
            final apiErr = await _ctrl.createRole(
              fullName: name,
              phone: phone,
              password: password,
              memberRole: selectedRole,
              email: email.isEmpty ? null : email,
            );
            if (!ctx.mounted) return;
            if (apiErr == null) {
              Navigator.pop(ctx);
              if (shareOnWhatsApp && mounted) {
                _openShareCredentialsSheet(
                  this.context,
                  fullName: name,
                  phone: phone,
                  password: password,
                  roleLabel: selectedRoleLabel,
                );
              }
            } else {
              setSheetState(() {
                busy = false;
                formError = apiErr;
              });
            }
          }

          final fields = <Widget>[
            TextField(
              controller: nameCtrl,
              enabled: !busy,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                isDense: true,
                labelText: 'Full name *',
                hintText: 'e.g. Priya Sharma',
                prefixIcon: Icon(Icons.person_outline_rounded, size: 19),
              ),
            ),
            TextField(
              controller: phoneCtrl,
              enabled: !busy,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
              decoration: const InputDecoration(
                isDense: true,
                labelText: 'Mobile number *',
                hintText: '9876543210',
                prefixText: '+91 ',
                prefixIcon: Icon(Icons.phone_android_rounded, size: 19),
              ),
            ),
            TextField(
              controller: emailCtrl,
              enabled: !busy,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                isDense: true,
                labelText: 'Email (optional)',
                hintText: 'name@company.com',
                prefixIcon: Icon(Icons.email_outlined, size: 19),
              ),
            ),
            TextField(
              controller: passCtrl,
              enabled: !busy,
              obscureText: obscure,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                isDense: true,
                labelText: 'Login password *',
                hintText: 'At least 6 characters',
                prefixIcon: const Icon(Icons.lock_outline_rounded, size: 19),
                suffixIcon: IconButton(
                  onPressed: () => setSheetState(() => obscure = !obscure),
                  icon: Icon(
                    obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 19,
                  ),
                ),
              ),
            ),
          ];

          return LayoutBuilder(
            builder: (layoutCtx, constraints) {
              const gap = 10.0;
              // Larger font settings need more room before splitting.
              final textScale = MediaQuery.textScalerOf(layoutCtx).scale(1);
              final twoColumns = constraints.maxWidth >= 480 * textScale;
              final fieldWidth = twoColumns
                  ? (constraints.maxWidth - gap) / 2
                  : constraints.maxWidth;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Wrap keeps the same widget tree in both layouts, so
                  // focus is not lost when the device rotates.
                  Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final field in fields)
                        SizedBox(width: fieldWidth, child: field),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Role *',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.dark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: roles.map((r) {
                      final key = r['role'].toString();
                      final selected = key == selectedRole;
                      final color = _roleColor(key);
                      return ChoiceChip(
                        label: Text((r['label'] ?? key).toString()),
                        selected: selected,
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        onSelected: busy
                            ? null
                            : (_) => setSheetState(() {
                                selectedRole = key;
                                formError = null;
                              }),
                        selectedColor: color.withValues(alpha: 0.16),
                        labelStyle: TextStyle(
                          color: selected ? color : AppColors.textSecondary,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w600,
                          fontSize: 11.5,
                        ),
                      );
                    }).toList(),
                  ),
                  if (resources is List && resources.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Resources for $selectedRoleLabel',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _resourceChips(resources),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: const Color(0xFF16A34A),
                    title: const Text(
                      'Share login on WhatsApp after creating',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: const Text(
                      'Opens share options with phone, password & role ready to send',
                      style: TextStyle(fontSize: 11),
                    ),
                    value: shareOnWhatsApp,
                    onChanged: busy
                        ? null
                        : (v) => setSheetState(() => shareOnWhatsApp = v),
                  ),
                  if (formError != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.errorSoft,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        formError!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF991B1B),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  // Minimum height, so the button can grow with large text.
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: double.infinity,
                      minHeight: 44,
                    ),
                    child: ElevatedButton.icon(
                      onPressed: busy ? null : submit,
                      icon: busy
                          ? const CompanyMiniSkeleton(size: 16)
                          : const Icon(Icons.check_rounded, size: 17),
                      label: busy
                          ? const CompanySkeletonButtonContent(width: 96)
                          : const Text('Create Role'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Center(
                    child: Text(
                      'The teammate signs in from the login screen with this phone number and password.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  void _openEditMemberSheet(BuildContext context, Map<String, dynamic> m) {
    final memberId = m['id']?.toString() ?? '';
    if (memberId.isEmpty) return;

    final nameCtrl = TextEditingController(text: _nameOf(m));
    final phoneCtrl = TextEditingController(
      text: CompanyPortalAuthController.normalizePhone(_phoneOf(m)),
    );
    final emailCtrl = TextEditingController(text: _emailOf(m));
    final passCtrl = TextEditingController();

    var obscure = true;
    var busy = false;
    var isActive = !_isDisabled(m);
    String? formError;

    final roles = _assignableRoles;
    var selectedRole = _roleKeyOf(m);
    if (!roles.any((r) => r['role'].toString() == selectedRole) &&
        roles.isNotEmpty) {
      selectedRole = roles.first['role'].toString();
    }

    showPortalSheet(
      context,
      title: 'Edit User',
      subtitle: 'Update profile details, role, password or login access',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final selectedRoleData = _findRole(roles, selectedRole);
          final selectedRoleLabel =
              (selectedRoleData?['label'] ?? _ctrl.roleLabel(selectedRole))
                  .toString();

          Future<void> submitEdit() async {
            final name = nameCtrl.text.trim();
            final phoneErr = CompanyPortalAuthController.validateIndianPhone(
              phoneCtrl.text,
            );
            final phone = CompanyPortalAuthController.normalizePhone(
              phoneCtrl.text,
            );
            final email = emailCtrl.text.trim();
            final password = passCtrl.text;

            String? err;
            if (name.length < 2) {
              err = 'Enter the teammate full name.';
            } else if (phoneErr != null) {
              err = phoneErr;
            } else if (email.isNotEmpty && !email.contains('@')) {
              err = 'Enter a valid email or leave it blank.';
            } else if (password.isNotEmpty && password.length < 6) {
              err = 'Password must be at least 6 characters.';
            }
            if (err != null) {
              setSheetState(() => formError = err);
              return;
            }

            setSheetState(() {
              busy = true;
              formError = null;
            });
            final apiErr = await _ctrl.updateMember(
              memberId: memberId,
              fullName: name,
              phone: phone,
              email: email,
              password: password.isEmpty ? null : password,
              memberRole: selectedRole,
              status: isActive ? 'active' : 'disabled',
            );
            if (!ctx.mounted) return;
            if (apiErr == null) {
              Navigator.pop(ctx);
              if (password.isNotEmpty && mounted) {
                _openShareCredentialsSheet(
                  this.context,
                  fullName: name,
                  phone: phone,
                  password: password,
                  roleLabel: selectedRoleLabel,
                );
              }
            } else {
              setSheetState(() {
                busy = false;
                formError = apiErr;
              });
            }
          }

          final fields = <Widget>[
            TextField(
              controller: nameCtrl,
              enabled: !busy,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                isDense: true,
                labelText: 'Full name *',
                prefixIcon: Icon(Icons.person_outline_rounded, size: 19),
              ),
            ),
            TextField(
              controller: phoneCtrl,
              enabled: !busy,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
              decoration: const InputDecoration(
                isDense: true,
                labelText: 'Mobile number *',
                prefixText: '+91 ',
                prefixIcon: Icon(Icons.phone_android_rounded, size: 19),
              ),
            ),
            TextField(
              controller: emailCtrl,
              enabled: !busy,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                isDense: true,
                labelText: 'Email (optional)',
                prefixIcon: Icon(Icons.email_outlined, size: 19),
              ),
            ),
            TextField(
              controller: passCtrl,
              enabled: !busy,
              obscureText: obscure,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                isDense: true,
                labelText: 'New password (optional)',
                hintText: 'Leave blank to keep current password',
                prefixIcon: const Icon(Icons.lock_outline_rounded, size: 19),
                suffixIcon: IconButton(
                  onPressed: () => setSheetState(() => obscure = !obscure),
                  icon: Icon(
                    obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 19,
                  ),
                ),
              ),
            ),
          ];

          return LayoutBuilder(
            builder: (layoutCtx, constraints) {
              const gap = 10.0;
              final textScale = MediaQuery.textScalerOf(layoutCtx).scale(1);
              final twoColumns = constraints.maxWidth >= 480 * textScale;
              final fieldWidth = twoColumns
                  ? (constraints.maxWidth - gap) / 2
                  : constraints.maxWidth;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final field in fields)
                        SizedBox(width: fieldWidth, child: field),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Role *',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.dark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: roles.map((r) {
                      final key = r['role'].toString();
                      final selected = key == selectedRole;
                      final color = _roleColor(key);
                      return ChoiceChip(
                        label: Text((r['label'] ?? key).toString()),
                        selected: selected,
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        onSelected: busy
                            ? null
                            : (_) => setSheetState(() {
                                selectedRole = key;
                                formError = null;
                              }),
                        selectedColor: color.withValues(alpha: 0.16),
                        labelStyle: TextStyle(
                          color: selected ? color : AppColors.textSecondary,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w600,
                          fontSize: 11.5,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: AppColors.success,
                    title: const Text(
                      'Login active',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      isActive
                          ? 'Teammate can sign in to Company Portal'
                          : 'Teammate is blocked from signing in',
                      style: const TextStyle(fontSize: 11),
                    ),
                    value: isActive,
                    onChanged: busy
                        ? null
                        : (v) => setSheetState(() => isActive = v),
                  ),
                  if (formError != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.errorSoft,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        formError!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF991B1B),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: double.infinity,
                      minHeight: 44,
                    ),
                    child: ElevatedButton.icon(
                      onPressed: busy ? null : submitEdit,
                      icon: busy
                          ? const CompanyMiniSkeleton(size: 16)
                          : const Icon(Icons.save_outlined, size: 17),
                      label: busy
                          ? const CompanySkeletonButtonContent(width: 96)
                          : const Text('Save Changes'),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  String _buildCredentialShareText({
    required String fullName,
    required String phone,
    required String roleLabel,
    String? password,
  }) {
    final comp = _ctrl.companyName.value.trim();
    final header = comp.isNotEmpty
        ? 'Hello $fullName,\nYour $comp team account is ready!'
        : 'Hello $fullName,\nYour company team account is ready!';
    final lines = <String>[
      header,
      '',
      'Role: $roleLabel',
      if (phone.isNotEmpty) 'Mobile: +91 $phone',
      if (password != null && password.isNotEmpty) 'Password: $password',
      '',
      'Sign in on the app via Company Portal using your mobile number${password != null && password.isNotEmpty ? ' & password' : ''}.',
    ];
    return lines.join('\n');
  }

  Future<void> _launchWhatsAppShare(
    BuildContext context, {
    required String phone,
    required String message,
  }) async {
    final cleanPhone = CompanyPortalAuthController.normalizePhone(phone);
    final encoded = Uri.encodeComponent(message);
    final targetPhone = cleanPhone.length == 10 ? '91$cleanPhone' : cleanPhone;

    final schemeUri = Uri.parse(
      targetPhone.isNotEmpty
          ? 'whatsapp://send?phone=$targetPhone&text=$encoded'
          : 'whatsapp://send?text=$encoded',
    );
    final webUri = Uri.parse(
      targetPhone.isNotEmpty
          ? 'https://wa.me/$targetPhone?text=$encoded'
          : 'https://wa.me/?text=$encoded',
    );

    try {
      if (await canLaunchUrl(schemeUri)) {
        await launchUrl(schemeUri, mode: LaunchMode.externalApplication);
        return;
      }
      if (await canLaunchUrl(webUri)) {
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
        return;
      }
    } catch (_) {}

    await Clipboard.setData(ClipboardData(text: message));
    try {
      await SharePlus.instance.share(
        ShareParams(text: message, subject: 'Company Portal Login Details'),
      );
    } catch (_) {}
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'WhatsApp not installed. Login details copied to clipboard!',
          ),
        ),
      );
    }
  }

  void _openShareCredentialsSheet(
    BuildContext context, {
    required String fullName,
    required String phone,
    required String roleLabel,
    String? password,
  }) {
    final shareText = _buildCredentialShareText(
      fullName: fullName,
      phone: phone,
      roleLabel: roleLabel,
      password: password,
    );

    showPortalSheet(
      context,
      title: 'Share Login Details',
      subtitle: 'Send credentials directly to $fullName',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFBBF7D0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fullName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.dark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Role: $roleLabel',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (phone.isNotEmpty)
                  Text(
                    'Mobile: +91 $phone',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                if (password != null && password.isNotEmpty)
                  Text(
                    'Password: $password',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF15803D),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: double.infinity,
              minHeight: 44,
            ),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                await _launchWhatsAppShare(
                  context,
                  phone: phone,
                  message: shareText,
                );
              },
              icon: const Icon(Icons.chat_rounded, size: 18),
              label: const Text('Send on WhatsApp'),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await SharePlus.instance.share(
                      ShareParams(
                        text: shareText,
                        subject: 'Company Portal Login Details',
                      ),
                    );
                  },
                  icon: const Icon(Icons.share_outlined, size: 16),
                  label: const Text('Share'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: shareText));
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Login details copied to clipboard'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('Copy'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
