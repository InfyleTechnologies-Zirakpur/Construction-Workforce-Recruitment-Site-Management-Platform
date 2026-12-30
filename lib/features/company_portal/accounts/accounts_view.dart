import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/csv_export_helper.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/portal_widgets.dart';
import '../core/role_access.dart';
import '../projects/attendance_widgets.dart';
import 'accounts_controller.dart';

class AccountsView extends StatelessWidget {
  const AccountsView({super.key});

  int _toInt(dynamic v) => v is num
      ? v.round()
      : (double.tryParse((v ?? '0').toString()) ?? 0).round();

  double _scale(BuildContext c) =>
      (MediaQuery.sizeOf(c).width / 390).clamp(0.85, 1.15);

  String _monthOf(dynamic date) {
    final s = (date ?? '').toString().trim();
    return s.length >= 7 ? s.substring(0, 7) : '';
  }

  InputDecoration _dec(String label, {String? hint, Widget? suffixIcon}) {
    return InputDecoration(
      labelText: label.isEmpty ? null : label,
      hintText: hint,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      suffixIcon: suffixIcon,
      suffixIconConstraints: suffixIcon != null
          ? const BoxConstraints(minWidth: 34, minHeight: 34)
          : null,
    );
  }

  Widget _dropdown<T>({
    required BuildContext context,
    required String label,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?>? onChanged,
    String? hint,
  }) {
    final hasMatch = value != null && items.any((item) => item.value == value);
    return DropdownButtonFormField<T>(
      initialValue: hasMatch ? value : null,
      isExpanded: true,
      menuMaxHeight: MediaQuery.sizeOf(context).height * 0.4,
      borderRadius: BorderRadius.circular(12),
      dropdownColor: Colors.white,
      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
      style: const TextStyle(fontSize: 12.5, color: AppColors.dark),
      decoration: _dec(label, hint: hint),
      hint: hint != null
          ? Text(
              hint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textMuted,
              ),
            )
          : null,
      items: items,
      onChanged: onChanged,
    );
  }

  Future<void> _pickIsoDate(
    BuildContext context,
    TextEditingController controller,
  ) async {
    final initial = DateTime.tryParse(controller.text.trim()) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      controller.text =
          '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    }
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dCtx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Delete entry?',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.dark,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'This cashbook entry will be permanently removed.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(dCtx, false),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.error,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 36),
                      ),
                      onPressed: () => Navigator.pop(dCtx, true),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return ok == true;
  }

  Widget _exportShareBar(
    BuildContext context, {
    required VoidCallback onDownloadCsv,
    required VoidCallback onShareSummary,
    required VoidCallback onShareCsv,
  }) {
    final compact = MediaQuery.sizeOf(context).width < 380;
    final btnStyle = OutlinedButton.styleFrom(
      minimumSize: const Size(0, 34),
      maximumSize: const Size(double.infinity, 34),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 34,
            child: OutlinedButton.icon(
              style: btnStyle,
              onPressed: onDownloadCsv,
              icon: const Icon(Icons.download_rounded, size: 14),
              label: Text(
                compact ? 'Download' : 'Download CSV',
                maxLines: 1,
                style: const TextStyle(fontSize: 10.5),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: SizedBox(
            height: 34,
            child: OutlinedButton.icon(
              style: btnStyle,
              onPressed: onShareSummary,
              icon: const Icon(Icons.share_outlined, size: 14),
              label: Text(
                compact ? 'Summary' : 'Share summary',
                maxLines: 1,
                style: const TextStyle(fontSize: 10.5),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: SizedBox(
            height: 34,
            child: OutlinedButton.icon(
              style: btnStyle,
              onPressed: onShareCsv,
              icon: const Icon(Icons.ios_share_rounded, size: 14),
              label: Text(
                compact ? 'CSV' : 'Share CSV',
                maxLines: 1,
                style: const TextStyle(fontSize: 10.5),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _openAddCashModal(
    BuildContext context,
    AccountsController ctrl,
    String kind,
  ) {
    final amtCtrl = TextEditingController();
    final dateCtrl = TextEditingController(text: AppFormatters.todayIso());
    final catCtrl = TextEditingController(
      text: kind == 'income'
          ? 'Client payment'
          : kind == 'expense'
          ? 'Material'
          : 'Bank deposit',
    );
    final noteCtrl = TextEditingController(
      text: kind == 'transfer' ? 'Cash → Bank' : '',
    );
    final siteList = ctrl.projCtrl.sites;
    String? siteId = ctrl.activeSites.isNotEmpty
        ? ctrl.activeSites.first['id'].toString()
        : (siteList.isNotEmpty ? siteList.first['id'].toString() : null);
    if (siteId != null && !siteList.any((s) => s['id'].toString() == siteId)) {
      siteId = siteList.isNotEmpty ? siteList.first['id'].toString() : null;
    }
    var partyId = '';
    var method = kind == 'income' ? 'bank' : 'cash';

    showPortalSheet(
      context,
      title: 'Add ${kind.toLowerCase()}',
      subtitle: 'One line in the site cashbook',
      builder: (ctx) => StatefulBuilder(
        builder: (sheetCtx, setS) => Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: amtCtrl,
                    keyboardType: TextInputType.number,
                    decoration: _dec('Amount (₹)'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: dateCtrl,
                    readOnly: true,
                    onTap: () => _pickIsoDate(sheetCtx, dateCtrl),
                    decoration: _dec(
                      'Date',
                      suffixIcon: const Icon(
                        Icons.calendar_today_outlined,
                        size: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _dropdown<String>(
              context: sheetCtx,
              label: 'Site',
              value: siteId,
              hint: siteList.isEmpty ? 'No sites available' : null,
              items: siteList
                  .map(
                    (s) => DropdownMenuItem<String>(
                      value: s['id'].toString(),
                      child: Text(
                        (s['name'] ?? '').toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: siteList.isEmpty
                  ? null
                  : (v) => setS(() => siteId = v),
            ),
            if (kind != 'transfer') ...[
              const SizedBox(height: 10),
              _dropdown<String>(
                context: sheetCtx,
                label: 'Party',
                value: partyId,
                items: [
                  const DropdownMenuItem<String>(
                    value: '',
                    child: Text(
                      'No party',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ...ctrl.projCtrl.parties.map(
                    (p) => DropdownMenuItem<String>(
                      value: p['id'].toString(),
                      child: Text(
                        (p['name'] ?? '').toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: (v) => setS(() => partyId = v ?? ''),
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: catCtrl,
              decoration: _dec(
                kind == 'transfer' ? 'Transfer details' : 'Category',
              ),
            ),
            const SizedBox(height: 10),
            _dropdown<String>(
              context: sheetCtx,
              label: 'Paid / received via',
              value: method,
              items: const [
                DropdownMenuItem(
                  value: 'cash',
                  child: Text(
                    'Cash',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                DropdownMenuItem(
                  value: 'bank',
                  child: Text(
                    'Bank',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                DropdownMenuItem(
                  value: 'upi',
                  child: Text(
                    'UPI',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                DropdownMenuItem(
                  value: 'cheque',
                  child: Text(
                    'Cheque',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              onChanged: (v) => setS(() => method = v ?? method),
            ),
            if (kind != 'transfer') ...[
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration: _dec('Note (optional)'),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  final selectedSite = siteId;
                  if (selectedSite == null || selectedSite.isEmpty) return;
                  final amt = int.tryParse(amtCtrl.text.trim()) ?? 0;
                  if (amt <= 0) return;
                  Navigator.pop(ctx);
                  await ctrl.projCtrl.createCashEntry({
                    'date': dateCtrl.text.trim(),
                    'kind': kind,
                    'amount': amt,
                    'category': catCtrl.text.trim(),
                    'partyId': kind != 'transfer' && partyId.isNotEmpty
                        ? partyId
                        : null,
                    'note': noteCtrl.text.trim(),
                    'method': method,
                    'siteId': selectedSite,
                  });
                },
                child: const Text('Save entry'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openEditCashModal(
    BuildContext context,
    AccountsController ctrl,
    Map<String, dynamic> entry,
    String partyName,
  ) {
    final eid = entry['id'].toString();
    final amtCtrl = TextEditingController(
      text: (entry['amount'] ?? 0).toString(),
    );
    final dateCtrl = TextEditingController(
      text: (entry['date'] ?? '').toString(),
    );
    final catCtrl = TextEditingController(
      text: (entry['category'] ?? '').toString(),
    );
    final noteCtrl = TextEditingController(
      text: (entry['note'] ?? '').toString(),
    );
    final accNoteCtrl = TextEditingController(
      text: (entry['accountantNote'] ?? '').toString(),
    );
    final monthKey = _monthOf(entry['date']);
    final isClosedMonth =
        monthKey.isNotEmpty && ctrl.projCtrl.closedMonths.contains(monthKey);

    showPortalSheet(
      context,
      title: (entry['category'] ?? 'Entry').toString(),
      subtitle:
          '${AppFormatters.shortDate((entry['date'] ?? '').toString())} · ${entry['method']}',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (entry['kind'] ?? '').toString().toUpperCase(),
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textMuted,
                  ),
                ),
                Text(
                  AppFormatters.inr(_toInt(entry['amount'])),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  '$partyName · ${entry['method']}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (isClosedMonth)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.warningSoft,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Month is closed. Reopen the month in Filters to edit.',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.warning,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: amtCtrl,
                  keyboardType: TextInputType.number,
                  enabled: !isClosedMonth,
                  decoration: _dec('Amount (₹)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: dateCtrl,
                  readOnly: true,
                  enabled: !isClosedMonth,
                  onTap: isClosedMonth
                      ? null
                      : () => _pickIsoDate(ctx, dateCtrl),
                  decoration: _dec(
                    'Date',
                    suffixIcon: const Icon(
                      Icons.calendar_today_outlined,
                      size: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: catCtrl,
            enabled: !isClosedMonth,
            decoration: _dec('Category'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: noteCtrl,
            enabled: !isClosedMonth,
            decoration: _dec('Note'),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.dark),
              onPressed: isClosedMonth
                  ? null
                  : () async {
                      final amt = int.tryParse(amtCtrl.text.trim()) ?? 0;
                      if (amt <= 0) return;
                      Navigator.pop(ctx);
                      await ctrl.projCtrl.updateCashEntry(eid, {
                        'amount': amt,
                        'date': dateCtrl.text.trim(),
                        'category': catCtrl.text.trim(),
                        'note': noteCtrl.text.trim(),
                      });
                    },
              child: const Text('Save changes'),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'ACCOUNTANT REVIEW',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: isClosedMonth
                      ? null
                      : () async {
                          Navigator.pop(ctx);
                          await ctrl.projCtrl.updateCashEntry(eid, {
                            'review': 'checked',
                            'accountantNote': null,
                          });
                        },
                  child: const Text('Checked'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: isClosedMonth
                      ? null
                      : () async {
                          Navigator.pop(ctx);
                          await ctrl.projCtrl.updateCashEntry(eid, {
                            'review': 'corrected',
                            'accountantNote': null,
                          });
                        },
                  child: const Text('Corrected'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextField(
            controller: accNoteCtrl,
            enabled: !isClosedMonth,
            decoration: _dec('Issue note…'),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: isClosedMonth
                      ? null
                      : () async {
                          if (accNoteCtrl.text.trim().isEmpty) return;
                          Navigator.pop(ctx);
                          await ctrl.projCtrl.updateCashEntry(eid, {
                            'review': 'note',
                            'accountantNote': accNoteCtrl.text.trim(),
                          });
                        },
                  child: const Text('Issue note'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  minimumSize: const Size(0, 38),
                ),
                onPressed: isClosedMonth
                    ? null
                    : () async {
                        final confirmed = await _confirmDelete(ctx);
                        if (!confirmed) return;
                        if (ctx.mounted) Navigator.pop(ctx);
                        await ctrl.projCtrl.deleteCashEntry(eid);
                      },
                icon: const Icon(Icons.delete_outline, size: 17),
                label: const Text('Delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openPartyModal(
    BuildContext context,
    AccountsController ctrl,
    Map<String, dynamic> party,
    int received,
    int paid,
    int balance,
    List<Map<String, dynamic>> linked,
  ) {
    showPortalSheet(
      context,
      title: party['name'].toString(),
      subtitle: 'Khata · ${party['type']}',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _miniBox(
                  ctx,
                  'Opening',
                  AppFormatters.inr(_toInt(party['opening'])),
                  AppColors.dark,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _miniBox(
                  ctx,
                  'Received',
                  AppFormatters.inr(received),
                  AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _miniBox(
                  ctx,
                  'Paid',
                  AppFormatters.inr(paid),
                  AppColors.error,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _miniBox(
                  ctx,
                  'Balance',
                  AppFormatters.inr(balance),
                  balance < 0 ? AppColors.error : AppColors.dark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.dark),
              onPressed: () {
                Navigator.pop(ctx);
                _openAddCashModal(
                  context,
                  ctrl,
                  balance > 0 ? 'income' : 'expense',
                );
              },
              child: Text(balance > 0 ? 'Record receipt' : 'Record payment'),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'LEDGER',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          if (linked.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'No ledger entries yet.',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            )
          else
            ...linked.map((e) {
              final isInc = e['kind'] == 'income';
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  (e['category'] ?? '').toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  '${AppFormatters.shortDate((e['date'] ?? '').toString())} · ${e['method']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10),
                ),
                trailing: Text(
                  '${isInc ? '+' : '−'}${AppFormatters.inr(_toInt(e['amount']))}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: isInc ? AppColors.success : AppColors.error,
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _miniBox(BuildContext context, String label, String val, Color c) {
    final s = _scale(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 8.5 * s,
              fontWeight: FontWeight.w700,
              color: AppColors.textMuted,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              val,
              maxLines: 1,
              style: TextStyle(
                fontSize: 12.5 * s,
                fontWeight: FontWeight.w800,
                color: c,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.isRegistered<AccountsController>()
        ? Get.find<AccountsController>()
        : Get.put(AccountsController());

    return Theme(
      data: AppTheme.companyTheme(context),
      child: Builder(
        builder: (context) => Obx(() {
          final s = _scale(context);
          final sites = ctrl.projCtrl.sites;
          final activeSiteIds = ctrl.activeSiteIds;
          final tab = ctrl.selectedTab.value;
          final roleAccess = Get.isRegistered<RoleAccess>()
              ? Get.find<RoleAccess>()
              : null;
          final isAccountant = roleAccess?.role.value == 'accountant';
          const sectionTitles = [
            'Cashbook',
            'Attendance',
            'Inventory',
            'Fleet',
          ];

          // Global summary KPIs
          final curMonth = AppFormatters.currentMonthIso();
          var wagesThisMonth = 0;
          var totalOnSiteToday = 0;
          var markedToday = 0;
          var presentToday = 0;
          final today = AppFormatters.todayIso();
          for (final s in ctrl.activeSites) {
            final sid = s['id'].toString();
            final workers = ctrl.projCtrl.workersBySite[sid] ?? [];
            for (final w in workers) {
              wagesThisMonth +=
                  ctrl.projCtrl.workerAttendanceSummary(
                    siteId: sid,
                    worker: w,
                    startDate: '$curMonth-01',
                    endDate: '$curMonth-31',
                  )['earned'] ??
                  0;
            }
            for (final item
                in ctrl.projCtrl.labourByCategoryBySite[sid] ?? const []) {
              if (AttendanceHelpers.labourItemDate(item).startsWith(curMonth)) {
                wagesThisMonth += AttendanceHelpers.labourItemCost(
                  item,
                ).round();
              }
            }
            final dayStats = ctrl.projCtrl.siteDayAttendanceStats(sid, today);
            totalOnSiteToday += (dayStats['total'] as int?) ?? 0;
            markedToday += (dayStats['marked'] as int?) ?? 0;
            presentToday += (dayStats['present'] as int?) ?? 0;
          }

          var unpaidBillsTotal = 0;
          var unpaidBillsCount = 0;
          for (final sid in activeSiteIds) {
            for (final inv in ctrl.projCtrl.inventoryBySite[sid] ?? []) {
              if (inv['kind'] == 'received' && inv['billPaid'] != true) {
                unpaidBillsCount++;
                unpaidBillsTotal += AppFormatters.calcBillTotal(
                  amount: _toInt(inv['amount']),
                  gstRate: _toInt(inv['gstRate']),
                  transport: _toInt(inv['transport']),
                );
              }
            }
          }

          return Scaffold(
            backgroundColor: AppColors.background,
            body: Column(
              children: [
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isAccountant
                                      ? sectionTitles[tab.clamp(0, 3)]
                                      : 'Accounts',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.dark,
                                  ),
                                ),
                                Text(
                                  isAccountant
                                      ? 'Company-wide site accounts'
                                      : 'Site accounts profile',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${ctrl.activeSites.length} site${ctrl.activeSites.length == 1 ? '' : 's'}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _sitePill(ctrl, 'all', 'All sites'),
                            ...sites.map(
                              (s) => _sitePill(
                                ctrl,
                                s['id'].toString(),
                                s['name'].toString(),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (!isAccountant)
                        Row(
                          children:
                              [
                                (0, 'Cashbook', Icons.menu_book_outlined),
                                (1, 'Attendance', Icons.people_outline_rounded),
                                (2, 'Inventory', Icons.inventory_2_outlined),
                                (3, 'Fleet', Icons.build_outlined),
                              ].map((t) {
                                final sel = tab == t.$1;
                                return Expanded(
                                  child: GestureDetector(
                                    onTap: () => ctrl.selectedTab.value = t.$1,
                                    child: Container(
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 2,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: sel
                                            ? AppColors.companyTagBackground
                                            : Colors.white,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: sel
                                              ? AppColors.companyPrimary
                                              : AppColors.border,
                                        ),
                                      ),
                                      child: Column(
                                        children: [
                                          Icon(
                                            t.$3,
                                            size: 15 * s,
                                            color: sel
                                                ? AppColors.companyPrimaryDark
                                                : AppColors.textMuted,
                                          ),
                                          const SizedBox(height: 2),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 2,
                                            ),
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                t.$2,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 9.5 * s,
                                                  fontWeight: FontWeight.w800,
                                                  color: sel
                                                      ? AppColors.dark
                                                      : AppColors.textMuted,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                        ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            _topKpi(
                              context,
                              'Wages',
                              AppFormatters.compactInr(wagesThisMonth),
                              AppFormatters.monthShortYear(curMonth),
                              () => ctrl.selectedTab.value = 1,
                            ),
                            const SizedBox(width: 6),
                            _topKpi(
                              context,
                              'Bills due',
                              AppFormatters.compactInr(unpaidBillsTotal),
                              '$unpaidBillsCount bills',
                              () => ctrl.selectedTab.value = 2,
                              valueColor: unpaidBillsTotal > 0
                                  ? AppColors.error
                                  : null,
                            ),
                            const SizedBox(width: 6),
                            _topKpi(
                              context,
                              'On site',
                              totalOnSiteToday == 0
                                  ? '—'
                                  : '$presentToday/$totalOnSiteToday',
                              totalOnSiteToday == 0
                                  ? 'No workers'
                                  : '$markedToday/$totalOnSiteToday marked today',
                              () => ctrl.selectedTab.value = 1,
                            ),
                          ],
                        ),
                      ),
                      if (tab == 0)
                        ..._buildCashbookTab(context, ctrl, activeSiteIds),
                      if (tab == 1) ..._buildAttendanceTab(context, ctrl),
                      if (tab == 2)
                        ..._buildInventoryTab(context, ctrl, activeSiteIds),
                      if (tab == 3)
                        ..._buildFleetTab(context, ctrl, activeSiteIds),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _sitePill(AccountsController ctrl, String id, String label) {
    final sel = ctrl.selectedSiteId.value == id;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: sel,
        showCheckmark: false,
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        selectedColor: AppColors.dark,
        backgroundColor: Colors.white,
        side: BorderSide(color: sel ? AppColors.dark : AppColors.border),
        labelStyle: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: sel ? Colors.white : AppColors.textSecondary,
        ),
        onSelected: (_) => ctrl.selectedSiteId.value = id,
      ),
    );
  }

  Widget _topKpi(
    BuildContext context,
    String label,
    String val,
    String hint,
    VoidCallback onTap, {
    Color? valueColor,
  }) {
    final s = _scale(context);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 8.5 * s,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  val,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 13.5 * s,
                    fontWeight: FontWeight.w800,
                    color: valueColor ?? AppColors.dark,
                  ),
                ),
              ),
              Text(
                hint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 9.5 * s, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildCashbookTab(
    BuildContext context,
    AccountsController ctrl,
    Set<String> activeSiteIds,
  ) {
    final allSiteCash = ctrl.projCtrl.cashEntries
        .where((e) => activeSiteIds.contains(e['siteId']?.toString()))
        .toList();
    final months = <String>{
      AppFormatters.currentMonthIso(),
      ...allSiteCash.map((e) => _monthOf(e['date'])).where((m) => m.isNotEmpty),
    }.toList()..sort((a, b) => b.compareTo(a));

    final selMonth = ctrl.cashMonth.value;
    final periodList = selMonth == 'all'
        ? allSiteCash
        : allSiteCash
              .where((e) => (e['date'] ?? '').toString().startsWith(selMonth))
              .toList();

    final q = ctrl.cashSearch.value.trim().toLowerCase();
    final partyMap = {
      for (final p in ctrl.projCtrl.parties) p['id'].toString(): p,
    };

    final filtered =
        periodList.where((e) {
          if (ctrl.cashKindFilter.value != 'all' &&
              e['kind'] != ctrl.cashKindFilter.value) {
            return false;
          }
          if (ctrl.cashMethodFilter.value != 'all' &&
              e['method'] != ctrl.cashMethodFilter.value) {
            return false;
          }
          if (ctrl.cashReviewFilter.value != 'all' &&
              e['review'] != ctrl.cashReviewFilter.value) {
            return false;
          }
          if (q.isNotEmpty) {
            final pName =
                partyMap[e['partyId']?.toString() ?? '']?['name']
                    ?.toString()
                    .toLowerCase() ??
                '';
            final cat = (e['category'] ?? '').toString().toLowerCase();
            final note = (e['note'] ?? '').toString().toLowerCase();
            if (!pName.contains(q) && !cat.contains(q) && !note.contains(q)) {
              return false;
            }
          }
          return true;
        }).toList()..sort(
          (a, b) => (b['date'] ?? '').toString().compareTo(
            (a['date'] ?? '').toString(),
          ),
        );

    var cashNet = 0;
    var bankNet = 0;
    for (final e in allSiteCash) {
      final amt = _toInt(e['amount']);
      final delta = e['kind'] == 'income'
          ? amt
          : e['kind'] == 'expense'
          ? -amt
          : 0;
      if (e['method'] == 'cash') {
        cashNet += delta;
      } else {
        bankNet += delta;
      }
    }
    // Opening cash will be fetched from backend API; using 0 as default
    final cashInHand = cashNet;

    final periodIn = periodList
        .where((e) => e['kind'] == 'income')
        .fold<int>(0, (s, e) => s + _toInt(e['amount']));
    final periodOut = periodList
        .where((e) => e['kind'] == 'expense')
        .fold<int>(0, (s, e) => s + _toInt(e['amount']));

    final partySearchQ = ctrl.partySearch.value.trim().toLowerCase();
    final partyRows = ctrl.projCtrl.parties
        .map((p) {
          final pid = p['id'].toString();
          final linked = allSiteCash.where((e) => e['partyId'] == pid).toList();
          final rec = linked
              .where((e) => e['kind'] == 'income')
              .fold<int>(0, (s, e) => s + _toInt(e['amount']));
          final paid = linked
              .where((e) => e['kind'] == 'expense')
              .fold<int>(0, (s, e) => s + _toInt(e['amount']));
          final bal = _toInt(p['opening']) - rec + paid;
          return (p, rec, paid, bal, linked);
        })
        .where((row) {
          if (row.$5.isEmpty) return false;
          if (partySearchQ.isEmpty) return true;
          return row.$1['name'].toString().toLowerCase().contains(partySearchQ);
        })
        .toList();

    return [
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.dark,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'CASH IN HAND',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white60,
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          AppFormatters.inr(cashInHand),
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'BANK & UPI',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: Colors.white54,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        AppFormatters.compactInr(bankNet),
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Divider(color: Colors.white12, height: 20),
            Row(
              children: [
                _darkStat(
                  context,
                  'In',
                  AppFormatters.compactInr(periodIn),
                  AppColors.success,
                ),
                _darkStat(
                  context,
                  'Out',
                  AppFormatters.compactInr(periodOut),
                  AppColors.error,
                ),
                _darkStat(
                  context,
                  'Net',
                  AppFormatters.compactInr(periodIn - periodOut),
                  AppColors.companyPrimary,
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 36,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  maximumSize: const Size(double.infinity, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => _openAddCashModal(context, ctrl, 'income'),
                icon: const Icon(Icons.add, size: 15),
                label: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Income', style: TextStyle(fontSize: 11.5)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: SizedBox(
              height: 36,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.dark,
                  minimumSize: const Size(0, 36),
                  maximumSize: const Size(double.infinity, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => _openAddCashModal(context, ctrl, 'expense'),
                icon: const Icon(Icons.add, size: 15),
                label: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Expense', style: TextStyle(fontSize: 11.5)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: SizedBox(
              height: 36,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  maximumSize: const Size(double.infinity, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => _openAddCashModal(context, ctrl, 'transfer'),
                icon: const Icon(Icons.swap_horiz_rounded, size: 15),
                label: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Transfer', style: TextStyle(fontSize: 11.5)),
                ),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      _exportShareBar(
        context,
        onDownloadCsv: () {
          final periodLabel = selMonth == 'all'
              ? 'All time'
              : AppFormatters.monthLongYear(selMonth);
          CsvExportHelper.downloadCsv(
            fileName: 'cashbook_${selMonth}_${ctrl.selectedSiteId.value}.csv',
            csvContent: ctrl.buildCashbookCsv(
              filtered,
              periodLabel: periodLabel,
              cashInHand: cashInHand,
              bankNet: bankNet,
              periodIn: periodIn,
              periodOut: periodOut,
            ),
          );
        },
        onShareSummary: () {
          final periodLabel = selMonth == 'all'
              ? 'All time'
              : AppFormatters.monthLongYear(selMonth);
          CsvExportHelper.shareSummary(
            title: 'Cashbook Summary ($periodLabel)',
            summaryText: ctrl.buildCashbookSummaryText(
              filtered,
              periodLabel: periodLabel,
              cashInHand: cashInHand,
              bankNet: bankNet,
              periodIn: periodIn,
              periodOut: periodOut,
            ),
          );
        },
        onShareCsv: () {
          final periodLabel = selMonth == 'all'
              ? 'All time'
              : AppFormatters.monthLongYear(selMonth);
          CsvExportHelper.shareCsvWithDetails(
            title: 'Cashbook CSV & Details ($periodLabel)',
            summaryText: ctrl.buildCashbookSummaryText(
              filtered,
              periodLabel: periodLabel,
              cashInHand: cashInHand,
              bankNet: bankNet,
              periodIn: periodIn,
              periodOut: periodOut,
            ),
            fileName: 'cashbook_${selMonth}_${ctrl.selectedSiteId.value}.csv',
            csvContent: ctrl.buildCashbookCsv(
              filtered,
              periodLabel: periodLabel,
              cashInHand: cashInHand,
              bankNet: bankNet,
              periodIn: periodIn,
              periodOut: periodOut,
            ),
          );
        },
      ),
      const SizedBox(height: 12),
      SectionCard(
        title: 'Filters',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              onChanged: (v) => ctrl.cashSearch.value = v,
              decoration: const InputDecoration(
                hintText: 'Search category, party or note',
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['all', ...months].map((m) {
                  final sel = selMonth == m;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(
                        m == 'all'
                            ? 'All time'
                            : AppFormatters.monthShortYear(m),
                      ),
                      selected: sel,
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      selectedColor: AppColors.dark,
                      backgroundColor: Colors.white,
                      side: BorderSide(
                        color: sel ? AppColors.dark : AppColors.border,
                      ),
                      labelStyle: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: sel ? Colors.white : AppColors.textSecondary,
                      ),
                      onSelected: (_) => ctrl.cashMonth.value = m,
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 8),
            SegmentedBar<String>(
              value: ctrl.cashKindFilter.value,
              onChanged: (v) => ctrl.cashKindFilter.value = v,
              options: const [
                ('all', 'All'),
                ('income', 'Income'),
                ('expense', 'Expense'),
                ('transfer', 'Transfer'),
              ],
            ),
            if (selMonth != 'all') ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      ctrl.projCtrl.closedMonths.contains(selMonth)
                          ? '${AppFormatters.monthShortYear(selMonth)} closed · read-only'
                          : '${AppFormatters.monthShortYear(selMonth)} open',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => ctrl.projCtrl.toggleCloseMonth(selMonth),
                    child: Text(
                      ctrl.projCtrl.closedMonths.contains(selMonth)
                          ? 'Reopen'
                          : 'Close month',
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
      SectionCard(
        title: 'Party khata',
        hint: 'Who owes you, whom you owe',
        trailing: Text(
          '${partyRows.length} parties',
          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
        child: Column(
          children: [
            TextField(
              onChanged: (v) => ctrl.partySearch.value = v,
              decoration: const InputDecoration(
                hintText: 'Search party',
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            if (partyRows.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  'No parties with entries for selected sites.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              )
            else
              ...partyRows.map((row) {
                final p = row.$1;
                final bal = row.$4;
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  onTap: () => _openPartyModal(
                    context,
                    ctrl,
                    p,
                    row.$2,
                    row.$3,
                    bal,
                    row.$5,
                  ),
                  leading: CircleAvatar(
                    radius: 16,
                    backgroundColor: const Color(0xFFF3F4F6),
                    child: Text(
                      AppFormatters.initials(p['name'].toString()),
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  title: Text(
                    p['name'].toString(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '${p['type']} · ${row.$5.length} entries',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10),
                  ),
                  trailing: Text(
                    '${bal > 0
                        ? 'To receive '
                        : bal < 0
                        ? 'To pay '
                        : ''}${AppFormatters.inr(bal.abs())}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: bal > 0
                          ? AppColors.success
                          : bal < 0
                          ? AppColors.error
                          : AppColors.textMuted,
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
      Text(
        'TIMELINE · ${filtered.length} ENTRIES',
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: AppColors.textMuted,
        ),
      ),
      const SizedBox(height: 8),
      if (filtered.isEmpty)
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: const Text(
            'No cashbook entries match the current filters.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        )
      else
        ...filtered.map((e) {
          final pName =
              partyMap[e['partyId']?.toString() ?? '']?['name']?.toString() ??
              'No party';
          final isInc = e['kind'] == 'income';
          final rev = (e['review'] ?? 'checked').toString();
          final revTone = rev == 'checked'
              ? 'green'
              : rev == 'note'
              ? 'amber'
              : 'blue';

          return InkWell(
            onTap: () => _openEditCashModal(context, ctrl, e, pName),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (e['category'] ?? '').toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '$pName · ${e['method']} · ${AppFormatters.shortDate((e['date'] ?? '').toString())}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${isInc
                            ? '+'
                            : e['kind'] == 'expense'
                            ? '−'
                            : ''}${AppFormatters.inr(_toInt(e['amount']))}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: isInc ? AppColors.success : AppColors.error,
                        ),
                      ),
                      const SizedBox(height: 3),
                      StatusPill.tone(rev, revTone),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
    ];
  }

  List<Widget> _buildAttendanceTab(
    BuildContext context,
    AccountsController ctrl,
  ) {
    final anchor = ctrl.wageAnchorDate.value;
    final period = ctrl.wagePeriod.value;
    final anchorMonth = _monthOf(anchor).isNotEmpty
        ? _monthOf(anchor)
        : AppFormatters.currentMonthIso();
    final anchorYear = anchor.length >= 4
        ? anchor.substring(0, 4)
        : DateTime.now().year.toString();
    final start = period == 'day'
        ? anchor
        : period == 'month'
        ? '$anchorMonth-01'
        : '$anchorYear-01-01';
    final end = period == 'day'
        ? anchor
        : period == 'month'
        ? '$anchorMonth-31'
        : '$anchorYear-12-31';
    final periodLabel = period == 'day'
        ? AppFormatters.mediumDate(anchor)
        : period == 'month'
        ? AppFormatters.monthLongYear(anchorMonth)
        : anchorYear;

    final allRows = ctrl.buildAttendanceReportRows(
      sites: ctrl.activeSites,
      startDate: start,
      endDate: end,
    );
    final companyRows = allRows
        .where((r) => r['employer'] == 'company')
        .toList();
    final subRows = allRows.where((r) => r['employer'] != 'company').toList();

    final compTotal = companyRows.fold<int>(
      0,
      (s, r) => s + _toInt(r['earned']),
    );
    final subTotal = subRows.fold<int>(0, (s, r) => s + _toInt(r['earned']));
    final totalPresent = allRows.fold<int>(
      0,
      (s, r) => s + _toInt(r['present']),
    );
    final totalHalf = allRows.fold<int>(0, (s, r) => s + _toInt(r['half']));
    final totalAbsent = allRows.fold<int>(0, (s, r) => s + _toInt(r['absent']));
    final totalDue = allRows.fold<int>(0, (s, r) => s + _toInt(r['due']));
    final csvSlug = period == 'day'
        ? anchor
        : period == 'month'
        ? anchorMonth
        : anchorYear;

    return [
      SectionCard(
        title: 'Wage & attendance report',
        hint: '${allRows.length} staff & labour · $periodLabel',
        child: Column(
          children: [
            SegmentedBar<String>(
              value: period,
              onChanged: (v) => ctrl.wagePeriod.value = v,
              options: const [
                ('day', 'Daily'),
                ('month', 'Monthly'),
                ('year', 'Yearly'),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => ctrl.shiftWagePeriod(-1),
                ),
                Flexible(
                  child: Text(
                    periodLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => ctrl.shiftWagePeriod(1),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: _miniBox(
                    context,
                    'Present / Half',
                    '$totalPresent P · $totalHalf H',
                    AppColors.success,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _miniBox(
                    context,
                    'Absent',
                    '$totalAbsent A',
                    totalAbsent > 0 ? AppColors.error : AppColors.textMuted,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _miniBox(
                    context,
                    'Net due',
                    AppFormatters.compactInr(totalDue),
                    AppColors.dark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _exportShareBar(
              context,
              onDownloadCsv: () => CsvExportHelper.downloadCsv(
                fileName: 'attendance_$csvSlug.csv',
                csvContent: ctrl.buildAttendanceCsv(
                  allRows,
                  periodLabel: periodLabel,
                ),
              ),
              onShareSummary: () => CsvExportHelper.shareSummary(
                title: 'Attendance & Wages ($periodLabel)',
                summaryText: ctrl.buildAttendanceSummaryText(
                  allRows,
                  periodLabel: periodLabel,
                ),
              ),
              onShareCsv: () => CsvExportHelper.shareCsvWithDetails(
                title: 'Attendance & Wages CSV ($periodLabel)',
                summaryText: ctrl.buildAttendanceSummaryText(
                  allRows,
                  periodLabel: periodLabel,
                ),
                fileName: 'attendance_$csvSlug.csv',
                csvContent: ctrl.buildAttendanceCsv(
                  allRows,
                  periodLabel: periodLabel,
                ),
              ),
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: SegmentedBar<String>(
          value: ctrl.attendanceEmployer.value,
          onChanged: (v) => ctrl.attendanceEmployer.value = v,
          options: [
            ('company', 'Company (${companyRows.length})'),
            ('subcontractor', 'Subcontractor (${subRows.length})'),
          ],
        ),
      ),
      if (ctrl.attendanceEmployer.value == 'company')
        SectionCard(
          title: 'Company staff & labour',
          hint: '${companyRows.length} people',
          trailing: Text(
            AppFormatters.inr(compTotal),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
          ),
          child: companyRows.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    'No company staff or labour found for selected sites.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                )
              : Column(
                  children: companyRows.map((r) {
                    final earned = _toInt(r['earned']);
                    final due = _toInt(r['due']);
                    final p = _toInt(r['present']);
                    final h = _toInt(r['half']);
                    final a = _toInt(r['absent']);
                    final ot = AttendanceHelpers.parseNum(r['otHours']);
                    final daySt = (r['dayStatus'] ?? 'unmarked').toString();
                    final otPart = ot > 0
                        ? ' · ${ot == ot.roundToDouble() ? ot.toInt() : ot}h OT'
                        : '';
                    final attSub = period == 'day'
                        ? (daySt == 'full'
                              ? 'Present$otPart'
                              : daySt == 'half'
                              ? 'Half day$otPart'
                              : daySt == 'absent'
                              ? 'Absent'
                              : 'Not marked')
                        : 'P:$p · H:$h · A:$a$otPart';
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Row(
                        children: [
                          Flexible(
                            child: Text(
                              r['name'].toString(),
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          StatusPill.tone(
                            r['kind'] == 'staff' ? 'Staff' : 'Labour',
                            r['kind'] == 'staff' ? 'blue' : 'amber',
                          ),
                        ],
                      ),
                      subtitle: Text(
                        '${r['role']} · ${r['siteName']} · $attSub',
                        style: const TextStyle(fontSize: 10.5),
                      ),
                      trailing: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            AppFormatters.inr(earned),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            due > 0
                                ? '${AppFormatters.compactInr(due)} due'
                                : (earned > 0 ? 'Settled' : attSub),
                            style: TextStyle(
                              fontSize: 10,
                              color: due > 0
                                  ? AppColors.warning
                                  : daySt == 'absent'
                                  ? AppColors.error
                                  : AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
      if (ctrl.attendanceEmployer.value != 'company')
        SectionCard(
          title: 'Sub-contractor staff & labour',
          hint: '${subRows.length} people',
          trailing: Text(
            AppFormatters.inr(subTotal),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
          ),
          child: subRows.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    'No sub-contractor workers on selected sites.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                )
              : Column(
                  children: subRows.map((r) {
                    final earned = _toInt(r['earned']);
                    final p = _toInt(r['present']);
                    final h = _toInt(r['half']);
                    final a = _toInt(r['absent']);
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        r['name'].toString(),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        '${(r['contractor'] ?? '').toString().isNotEmpty ? r['contractor'] : 'Contractor'} · ${r['role']} · ${r['siteName']} · P:$p H:$h A:$a',
                        style: const TextStyle(fontSize: 10.5),
                      ),
                      trailing: Text(
                        AppFormatters.inr(earned),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    );
                  }).toList(),
                ),
        ),
    ];
  }

  List<Widget> _buildInventoryTab(
    BuildContext context,
    AccountsController ctrl,
    Set<String> activeSiteIds,
  ) {
    final received = <(Map<String, dynamic>, Map<String, dynamic>)>[];
    final requests = <(Map<String, dynamic>, Map<String, dynamic>)>[];

    for (final s in ctrl.activeSites) {
      final sid = s['id'].toString();
      for (final inv in ctrl.projCtrl.inventoryBySite[sid] ?? []) {
        if (inv['kind'] == 'received') received.add((s, inv));
      }
      for (final rq in ctrl.projCtrl.requestsBySite[sid] ?? []) {
        requests.add((s, rq));
      }
    }

    final pendingBills = received
        .where((r) => r.$2['billPaid'] != true)
        .toList();
    final paidBills = received.where((r) => r.$2['billPaid'] == true).toList();
    final pendingTotal = pendingBills.fold<int>(
      0,
      (s, r) =>
          s +
          AppFormatters.calcBillTotal(
            amount: _toInt(r.$2['amount']),
            gstRate: _toInt(r.$2['gstRate']),
            transport: _toInt(r.$2['transport']),
          ),
    );
    final paidTotal = paidBills.fold<int>(
      0,
      (s, r) =>
          s +
          AppFormatters.calcBillTotal(
            amount: _toInt(r.$2['amount']),
            gstRate: _toInt(r.$2['gstRate']),
            transport: _toInt(r.$2['transport']),
          ),
    );

    final billFilter = ctrl.billFilter.value;
    final filteredBills =
        (billFilter == 'unpaid'
                ? pendingBills
                : billFilter == 'paid'
                ? paidBills
                : received)
            .where((r) {
              final q = ctrl.billSearch.value.trim().toLowerCase();
              if (q.isEmpty) return true;
              return r.$2['itemName'].toString().toLowerCase().contains(q) ||
                  r.$2['partyName'].toString().toLowerCase().contains(q);
            })
            .toList();

    return [
      SectionCard(
        title: 'Inventory cost & bills',
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _miniBox(
                    context,
                    'Pending bill',
                    AppFormatters.compactInr(pendingTotal),
                    AppColors.warning,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _miniBox(
                    context,
                    'Paid bill',
                    AppFormatters.compactInr(paidTotal),
                    AppColors.success,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _exportShareBar(
              context,
              onDownloadCsv: () => CsvExportHelper.downloadCsv(
                fileName: 'inventory_bills_${ctrl.selectedSiteId.value}.csv',
                csvContent: ctrl.buildInventoryBillsCsv(filteredBills),
              ),
              onShareSummary: () => CsvExportHelper.shareSummary(
                title: 'Inventory Bills Summary',
                summaryText:
                    'INVENTORY BILLS SUMMARY\nPending: ${AppFormatters.inr(pendingTotal)} (${pendingBills.length} bills)\nPaid: ${AppFormatters.inr(paidTotal)} (${paidBills.length} bills)',
              ),
              onShareCsv: () => CsvExportHelper.shareCsvWithDetails(
                title: 'Inventory Bills CSV & Details',
                summaryText:
                    'INVENTORY BILLS SUMMARY\nPending: ${AppFormatters.inr(pendingTotal)} (${pendingBills.length} bills)\nPaid: ${AppFormatters.inr(paidTotal)} (${paidBills.length} bills)',
                fileName: 'inventory_bills_${ctrl.selectedSiteId.value}.csv',
                csvContent: ctrl.buildInventoryBillsCsv(filteredBills),
              ),
            ),
          ],
        ),
      ),
      SectionCard(
        title: 'Supplier bills',
        trailing: Text(
          '${filteredBills.length}',
          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
        child: Column(
          children: [
            TextField(
              onChanged: (v) => ctrl.billSearch.value = v,
              decoration: const InputDecoration(
                hintText: 'Search item or supplier',
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedBar<String>(
              value: billFilter,
              onChanged: (v) => ctrl.billFilter.value = v,
              options: [
                ('all', 'All (${received.length})'),
                ('unpaid', 'Unpaid (${pendingBills.length})'),
                ('paid', 'Paid (${paidBills.length})'),
              ],
            ),
            if (ctrl.selectedBillIds.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${ctrl.selectedBillIds.length} selected',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => ctrl.markSelectedBillsPaid(true),
                    child: const Text('Mark paid'),
                  ),
                  TextButton(
                    onPressed: () => ctrl.markSelectedBillsPaid(false),
                    child: const Text('Mark unpaid'),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 6),
            if (filteredBills.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  'No supplier bills found.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              )
            else
              ...filteredBills.map((r) {
                final e = r.$2;
                final eid = e['id'].toString();
                final isPaid = e['billPaid'] == true;
                final total = AppFormatters.calcBillTotal(
                  amount: _toInt(e['amount']),
                  gstRate: _toInt(e['gstRate']),
                  transport: _toInt(e['transport']),
                );
                final selected = ctrl.selectedBillIds.contains(eid);

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Checkbox(
                    value: selected,
                    onChanged: (_) => ctrl.toggleBillSelection(eid),
                  ),
                  title: Text(
                    e['itemName'].toString(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '${e['partyName']} · ${AppFormatters.shortDate((e['date'] ?? '').toString())} · ${r.$1['name']}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10.5),
                  ),
                  trailing: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        AppFormatters.inr(total),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      GestureDetector(
                        onTap: () =>
                            ctrl.projCtrl.bulkSetBillsPaid([eid], !isPaid),
                        child: StatusPill.tone(
                          isPaid ? 'Paid' : 'Pending',
                          isPaid ? 'green' : 'amber',
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
      SectionCard(
        title: 'Pending requests',
        trailing: Text(
          '${requests.length}',
          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
        child: requests.isEmpty
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  'No material requests on selected sites.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              )
            : Column(
                children: requests.map((r) {
                  final siteId = r.$1['id'].toString();
                  final req = r.$2;
                  final st = req['status'].toString();
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      req['item'].toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '${r.$1['name']} · ${req['requestedBy']} · ${req['qty']} ${req['unit']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10.5),
                    ),
                    trailing: st == 'received'
                        ? StatusPill.tone('received', 'gray')
                        : OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 34),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () =>
                                ctrl.projCtrl.advanceMaterialRequest(
                                  siteId,
                                  req['id'].toString(),
                                  (st == 'pending' || st == 'urgent')
                                      ? 'ordered'
                                      : 'received',
                                ),
                            child: Text(
                              (st == 'pending' || st == 'urgent')
                                  ? 'Order'
                                  : 'Receive',
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                  );
                }).toList(),
              ),
      ),
    ];
  }

  List<Widget> _buildFleetTab(
    BuildContext context,
    AccountsController ctrl,
    Set<String> activeSiteIds,
  ) {
    final machines = ctrl.projCtrl.fleetMachines
        .where((m) => activeSiteIds.contains(m['siteId']))
        .toList();
    final q = ctrl.fleetSearch.value.trim().toLowerCase();
    final filtered = q.isEmpty
        ? machines
        : machines
              .where(
                (m) =>
                    m['name'].toString().toLowerCase().contains(q) ||
                    m['type'].toString().toLowerCase().contains(q),
              )
              .toList();

    return [
      SectionCard(
        title: 'Fleet cost',
        hint: 'Diesel, repairs and service by machine',
        child: TextField(
          onChanged: (v) => ctrl.fleetSearch.value = v,
          decoration: const InputDecoration(
            hintText: 'Search machine, type or driver',
            isDense: true,
          ),
        ),
      ),
      ...['Machinery', 'Equipment'].map((cat) {
        final catMachines = filtered
            .where((m) => m['category'] == cat)
            .toList();
        return SectionCard(
          title: cat,
          hint: '${catMachines.length} on these sites',
          child: catMachines.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    'No ${cat.toLowerCase()} on selected sites.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                )
              : Column(
                  children: catMachines.map((m) {
                    final sid = m['siteId'].toString();
                    final mid = m['id'].toString();
                    final logs = (ctrl.projCtrl.fleetLogsBySite[sid] ?? [])
                        .where((l) => l['machineId'] == mid)
                        .toList();
                    final diesel = logs
                        .where((l) => l['kind'] == 'fuel')
                        .fold<int>(0, (s, l) => s + _toInt(l['amount']));
                    final repair = logs
                        .where(
                          (l) =>
                              l['kind'] == 'repair' ||
                              l['kind'] == 'issue' ||
                              l['kind'] == 'parts',
                        )
                        .fold<int>(0, (s, l) => s + _toInt(l['amount']));
                    final service = logs
                        .where((l) => l['kind'] == 'service')
                        .fold<int>(0, (s, l) => s + _toInt(l['amount']));
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        m['name'].toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        'Diesel ${AppFormatters.compactInr(diesel)} · Repair ${AppFormatters.compactInr(repair)} · Service ${AppFormatters.compactInr(service)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10.5),
                      ),
                      trailing: Text(
                        AppFormatters.compactInr(diesel + repair + service),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                        ),
                      ),
                    );
                  }).toList(),
                ),
        );
      }),
    ];
  }

  Widget _darkStat(
    BuildContext context,
    String label,
    String val,
    Color color,
  ) {
    final s = _scale(context);
    return Expanded(
      child: Column(
        children: [
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9 * s,
              color: Colors.white54,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              val,
              maxLines: 1,
              style: TextStyle(
                fontSize: 13.5 * s,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
