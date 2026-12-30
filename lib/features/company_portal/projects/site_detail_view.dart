import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import 'projects_controller.dart';
import 'site_attendance_tab.dart';
import 'site_cashbook_tab.dart';
import 'site_documents_tab.dart';
import 'site_fleet_tab.dart';
import 'site_inventory_tab.dart';
import 'site_overview_tab.dart';

class SiteDetailView extends StatefulWidget {
  final String siteId;
  final int initialTab;

  const SiteDetailView({
    super.key,
    required this.siteId,
    this.initialTab = 0,
  });

  @override
  State<SiteDetailView> createState() => _SiteDetailViewState();
}

class _SiteDetailViewState extends State<SiteDetailView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  final _ctrl = Get.find<ProjectsController>();
  bool _dataLoaded = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(
      length: 6,
      vsync: this,
      initialIndex: widget.initialTab,
    );
    _loadSiteData();
  }

  Future<void> _loadSiteData() async {
    if (_dataLoaded) return;
    _dataLoaded = true;
    await _ctrl.loadSiteData(widget.siteId);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = (MediaQuery.sizeOf(context).width / 390).clamp(0.85, 1.15);

    return Theme(
      data: AppTheme.companyTheme(context),
      child: Obx(() {
        final site = _ctrl.sites.firstWhereOrNull(
          (e) => e['id'] == widget.siteId,
        );
        if (site == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Site')),
            body: const Center(child: Text('Site not found')),
          );
        }

        final location = (site['location'] ?? '').toString();

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            toolbarHeight: 52 * s,
            titleSpacing: 0,
            title: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          (site['name'] ?? 'Site').toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15.5 * s,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (location.isNotEmpty)
                          Text(
                            location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11 * s,
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8 * s,
                      vertical: 3 * s,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.companyTagBackground,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: AppColors.companyBorder),
                    ),
                    child: Text(
                      '${site['progress'] ?? 0}%',
                      style: TextStyle(
                        fontSize: 11 * s,
                        fontWeight: FontWeight.w700,
                        color: AppColors.companyPrimaryDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            bottom: TabBar(
              controller: _tabCtrl,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelPadding: EdgeInsets.symmetric(horizontal: 12 * s),
              indicatorColor: AppColors.companyPrimary,
              labelColor: const Color.fromARGB(255, 255, 255, 255),
              unselectedLabelColor: AppColors.textMuted,
              labelStyle: TextStyle(
                fontSize: 11.5 * s,
                fontWeight: FontWeight.w700,
              ),
              tabs: [
                for (final label in const [
                  'Overview',
                  'Attendance',
                  'Inventory',
                  'Fleet',
                  'Cashbook',
                  'Documents',
                ])
                  Tab(text: label, height: 36 * s),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabCtrl,
            children: [
              SiteOverviewTab(
                site: site,
                onSwitchTab: (idx) => _tabCtrl.animateTo(idx),
              ),
              SiteAttendanceTab(site: site),
              SiteInventoryTab(site: site),
              SiteFleetTab(site: site),
              SiteCashbookTab(site: site),
              SiteDocumentsTab(site: site),
            ],
          ),
        );
      }),
    );
  }
}