import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import 'hiring_post_card.dart';

/// Card for a subcontract work post in [HiringView]'s Subcontract tab,
/// delegating to [HiringPostCard].
class SubcontractWorkCard extends StatelessWidget {
  const SubcontractWorkCard({
    super.key,
    required this.workPost,
    required this.applications,
    this.onViewDetails,
    this.onManage,
    this.onEdit,
    this.onDelete,
    this.isDeleting = false,
  });

  final Map<String, dynamic> workPost;
  final List<Map<String, dynamic>> applications;
  final VoidCallback? onViewDetails;
  final VoidCallback? onManage;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool isDeleting;

  @override
  Widget build(BuildContext context) {
    final title = (workPost['title'] ?? '').toString();
    final trade = (workPost['trade'] ?? '').toString();
    final location = (workPost['siteLocation'] ?? workPost['location'] ?? '')
        .toString();
    final siteMeta =
        [
              workPost['projectName'],
              workPost['site'] ?? workPost['siteName'],
              workPost['city'],
              workPost['state'],
            ]
            .map((e) => e?.toString().trim() ?? '')
            .where((e) => e.isNotEmpty)
            .join(' · ');
    final duration = (workPost['duration'] ?? '').toString().trim();
    final postedAt = (workPost['postedAt'] ?? 'Just now').toString();
    final budget = (workPost['budget'] as num?) ?? 0;
    final active = workPost['active'] == true;
    final description = (workPost['description'] ?? workPost['scope'] ?? '')
        .toString()
        .trim();
    final requirementChips = (workPost['tradeRequirements'] ?? '')
        .toString()
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    return HiringPostCard(
      title: title,
      isActive: active,
      statusLabel: active ? 'Active' : 'Closed',
      location: location,
      subtitle: siteMeta,
      postedAt: postedAt,
      highlightText: budget > 0 ? AppFormatters.compactInr(budget) : '',
      metaItems: [trade, duration],
      description: description,
      chips: requirementChips,
      applications: applications,
      editLabel: 'Edit Work',
      detailsLabel: 'View Work',
      deleteTooltip: 'Delete Work Post',
      deletingMessage: 'Deleting subcontract post & notifying applicants...',
      onViewDetails: onViewDetails,
      onManage: onManage,
      onEdit: onEdit,
      onDelete: onDelete,
      isDeleting: isDeleting,
    );
  }
}
