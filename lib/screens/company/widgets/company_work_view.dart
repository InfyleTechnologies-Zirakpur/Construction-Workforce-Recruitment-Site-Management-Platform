import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/skeleton/smart_skeleton.dart';
import '../../../features/repositories/company_repository.dart';
import 'company_home_skeleton.dart';
import 'work_post_card.dart';

/// The "Work" tab view for Subcontractor.
///
/// Renders Work Posts / packages published by Companies for Subcontractors,
/// allowing subcontractors to browse, search, filter, save, share, and apply.
class CompanyWorkView extends StatefulWidget {
  final VoidCallback? onRefresh;

  /// When true, loads company subcontract work posts (`GET /work-posts`)
  /// instead of tender-shaped work packages.
  final bool companyWorkPostsOnly;

  const CompanyWorkView({
    super.key,
    this.onRefresh,
    this.companyWorkPostsOnly = false,
  });

  @override
  State<CompanyWorkView> createState() => _CompanyWorkViewState();
}

class _CompanyWorkViewState extends State<CompanyWorkView> {
  final _repo = CompanyRepository();
  final _searchController = TextEditingController();

  List<Map<String, dynamic>> _posts = [];
  bool _isLoading = true;
  String _activeFilter = 'all'; // 'all', 'open', 'applied', 'saved'
  String? _selectedCity;
  String _searchQuery = '';

  final Set<String> _savedPostIds = {};

  @override
  void initState() {
    super.initState();
    _loadWorkPosts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadWorkPosts() async {
    setState(() => _isLoading = true);
    try {
      final posts = widget.companyWorkPostsOnly
          ? await _repo.getSubcontractWorkPosts()
          : await _repo.getWorkPosts();
      if (mounted) {
        setState(() {
          _posts = posts;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _posts = [];
          _isLoading = false;
        });
      }
    }
  }

  void _toggleSave(String id) {
    setState(() {
      if (_savedPostIds.contains(id)) {
        _savedPostIds.remove(id);
      } else {
        _savedPostIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return SmartSkeleton.custom(
        enabled: true,
        itemCount: 1,
        spacing: 0,
        itemBuilder: (_, __) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Bone(
              width: double.infinity,
              height: 46,
              borderRadius: BorderRadius.circular(12),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Bone(
                  width: 110,
                  height: 32,
                  borderRadius: BorderRadius.circular(10),
                ),
                const SizedBox(width: 8),
                Bone(
                  width: 96,
                  height: 32,
                  borderRadius: BorderRadius.circular(10),
                ),
                const SizedBox(width: 8),
                Bone(
                  width: 82,
                  height: 32,
                  borderRadius: BorderRadius.circular(10),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const WorkPostCardSkeleton(),
            const WorkPostCardSkeleton(),
          ],
        ),
      );
    }

    final query = _searchQuery.trim().toLowerCase();

    final filtered = _posts.where((p) {
      final title = (p['title'] ?? '').toString().toLowerCase();
      final desc = (p['description'] ?? '').toString().toLowerCase();
      final comp = (p['company']?['name'] ?? '').toString().toLowerCase();
      final site = p['site'];
      final siteCity = (site is Map ? (site['city'] ?? '') : '')
          .toString()
          .toLowerCase();
      final siteName = (site is Map ? (site['name'] ?? '') : '')
          .toString()
          .toLowerCase();

      final matchesQuery =
          query.isEmpty ||
          title.contains(query) ||
          desc.contains(query) ||
          comp.contains(query) ||
          siteCity.contains(query) ||
          siteName.contains(query);

      final matchesCity =
          _selectedCity == null || siteCity == _selectedCity!.toLowerCase();

      final isApplied = p['hasApplied'] == true;
      final isSaved = _savedPostIds.contains(p['id']);

      if (_activeFilter == 'applied' && !isApplied) return false;
      if (_activeFilter == 'saved' && !isSaved) return false;
      if (_activeFilter == 'open' && (p['status'] ?? 'open') != 'open')
        return false;

      return matchesQuery && matchesCity;
    }).toList();

    final totalApplied = _posts.where((p) => p['hasApplied'] == true).length;
    final totalSaved = _savedPostIds.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Search bar
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: InputDecoration(
              hintText: 'Search work packages, civil trades, site city...',
              hintStyle: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textMuted,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.textSecondary,
                size: 20,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(
                        Icons.clear,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
          ),
        ),

        // Quick Filter Tabs (All, Open, Applied, Saved)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _filterTab('all', 'All Packages (${_posts.length})'),
              const SizedBox(width: 8),
              _filterTab('open', 'Open for Bids'),
              const SizedBox(width: 8),
              _filterTab('applied', 'Applied ($totalApplied)'),
              const SizedBox(width: 8),
              _filterTab('saved', 'Saved ($totalSaved)'),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // City selector chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _cityChip(null, 'All Cities'),
              const SizedBox(width: 6),
              _cityChip('Bengaluru', 'Bengaluru'),
              const SizedBox(width: 6),
              _cityChip('Hyderabad', 'Hyderabad'),
              const SizedBox(width: 6),
              _cityChip('Chennai', 'Chennai'),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // List of Cards or Empty State
        if (filtered.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.search_off_rounded,
                      size: 36,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'No Work Packages Found',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.dark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Try modifying your search query or switching filters.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ...filtered.map((post) {
            final postId = post['id']?.toString() ?? '';
            final isSaved = _savedPostIds.contains(postId);
            return WorkPostCard(
              post: post,
              isSaved: isSaved,
              onSaveToggle: () => _toggleSave(postId),
              onApplied: (updated) {
                setState(() {
                  final idx = _posts.indexWhere((p) => p['id'] == postId);
                  if (idx != -1) _posts[idx] = updated;
                });
              },
            );
          }),
      ],
    );
  }

  Widget _filterTab(String key, String label) {
    final isSelected = _activeFilter == key;
    return InkWell(
      onTap: () => setState(() => _activeFilter = key),
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.companyPrimary : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppColors.companyPrimary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _cityChip(String? city, String label) {
    final isSelected = _selectedCity == city;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppColors.companyPrimary.withValues(alpha: 0.15),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        color: isSelected ? AppColors.companyPrimary : AppColors.dark,
      ),
      backgroundColor: Colors.white,
      side: BorderSide(
        color: isSelected ? AppColors.companyPrimary : AppColors.border,
      ),
      visualDensity: VisualDensity.compact,
      onSelected: (_) => setState(() => _selectedCity = city),
    );
  }
}
