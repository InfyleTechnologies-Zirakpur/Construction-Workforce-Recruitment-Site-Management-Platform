import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_colors.dart';
import 'hiring_repository.dart';

class HiringController extends GetxController {
  final HiringRepository _repo = HiringRepository();

  final loading = true.obs;
  final selectedTab = 0.obs; // 0: Jobs, 1: Subcontract Work, 2: Chats

  final jobs = <Map<String, dynamic>>[].obs;
  final applicantsByJob = <String, List<Map<String, dynamic>>>{}.obs;

  final workPosts = <Map<String, dynamic>>[].obs;
  final workApplications = <Map<String, dynamic>>[].obs;
  final deletingJobIds = <String>{}.obs;
  final deletingWorkIds = <String>{}.obs;

  final activeChatMessages = <Map<String, dynamic>>[].obs;
  final chatLoading = false.obs;
  final applicantChatMeta = <String, Map<String, dynamic>>{}.obs;

  final jobStatusCounts = <String, int>{
    'active': 0,
    'closed': 0,
    'draft': 0,
    'total': 0,
  }.obs;
  final jobStatusLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadAll();
  }

  Future<void> loadAll({bool silent = false}) async {
    if (!silent) loading.value = true;
    try {
      final results = await Future.wait([
        _repo.getJobs(),
        _repo.getWorkPosts(),
        _repo.getWorkApplications(),
        _repo.getJobStatusCounts(),
        _repo.getCompanyApplicantChatThreads(),
      ]);
      final jobList = results[0] as List<Map<String, dynamic>>;
      jobs.assignAll(jobList);
      workPosts.assignAll(results[1] as List<Map<String, dynamic>>);
      workApplications.assignAll(results[2] as List<Map<String, dynamic>>);
      final statusCounts = results[3] as Map<String, int>;
      jobStatusCounts.assignAll(statusCounts);
      final chatList = results[4] as List<Map<String, dynamic>>;
      final metaMap = <String, Map<String, dynamic>>{};
      for (final row in chatList) {
        final key = (row['chatKey'] ?? '').toString();
        if (key.isNotEmpty) metaMap[key] = row;
      }
      applicantChatMeta.assignAll(metaMap);
      jobStatusLoading.value = false;

      final appMap = <String, List<Map<String, dynamic>>>{};
      await Future.wait(
        jobList.map((j) async {
          final jid = j['id'].toString();
          appMap[jid] = await _repo.getJobApplicants(jid);
        }),
      );
      applicantsByJob.assignAll(appMap);
    } catch (_) {
    } finally {
      if (!silent) loading.value = false;
    }
  }

  Future<void> refreshApplications() => loadAll(silent: true);

  int get pendingApplicationsCount {
    var count = 0;
    for (final apps in applicantsByJob.values) {
      count += apps
          .where((a) => (a['status'] ?? '').toString() == 'pending')
          .length;
    }
    count += workApplications
        .where((a) => (a['status'] ?? '').toString() == 'pending')
        .length;
    return count;
  }

  int get activeJobsCount => jobs.where((j) => j['status'] == 'active').length;

  int get openWorkPostsCount =>
      workPosts.where((w) => w['active'] == true).length;

  List<Map<String, dynamic>> applicantsForJob(String jobId) =>
      applicantsByJob[jobId] ?? const [];

  List<Map<String, dynamic>> applicationsForWork(String postId) =>
      workApplications.where((a) => a['postId'].toString() == postId).toList();

  List<Map<String, dynamic>> get allCompanyChatThreads {
    final threads = <Map<String, dynamic>>[];

    for (final j in jobs) {
      final ownerRole = (j['ownerRole'] ?? 'company').toString();
      if (ownerRole == 'subcontractor') continue;
      final jid = j['id'].toString();
      final apps = applicantsByJob[jid] ?? [];
      for (final a in apps) {
        final aid = (a['id'] ?? '').toString();
        if (aid.isEmpty) continue;
        final key = 'job:$jid:$aid';
        final meta = applicantChatMeta[key];
        if (meta?['isDeleted'] == true) continue;

        final st = (a['status'] ?? '').toString().toLowerCase();
        final msgCount = (meta?['messageCount'] as num?)?.toInt() ?? 0;
        final customTags = (meta?['customTags'] is List)
            ? (meta!['customTags'] as List)
                  .map((e) => e.toString().trim())
                  .where((e) => e.isNotEmpty)
                  .toList()
            : <String>[];
        final remark = (a['reviewRemarks'] ?? '').toString().trim();
        final lastMsg = (meta?['lastMessage'] ?? remark).toString().trim();

        final hasActivity =
            st == 'shortlisted' ||
            st == 'hired' ||
            st == 'accepted' ||
            msgCount > 0 ||
            customTags.isNotEmpty ||
            remark.isNotEmpty;
        if (!hasActivity) continue;

        final company = (a['currentCompany'] ?? a['company'] ?? '').toString();
        threads.add({
          'key': key,
          'sourceType': 'job',
          'postId': jid,
          'appId': aid,
          'name': a['name'] ?? 'Applicant',
          'postTitle': (j['title'] ?? 'Job').toString(),
          'headline': company.isNotEmpty
              ? '${j['title']} · $company'
              : (j['title'] ?? 'Job').toString(),
          'status': st,
          'lastMessage': lastMsg,
          'lastMessageAt': meta?['lastMessageAt'] ?? a['updatedAt'],
          'messageCount': msgCount,
          'customTags': customTags,
          'isCompanyChat': true,
          'seed':
              "Hi, I've applied for the ${j['title']} role. Could we discuss the site and salary details?",
        });
      }
    }

    for (final w in workPosts) {
      final wid = w['id'].toString();
      final apps = workApplications.where((a) => a['postId'].toString() == wid);
      for (final a in apps) {
        final aid = (a['id'] ?? '').toString();
        if (aid.isEmpty) continue;
        final key = 'work:$wid:$aid';
        final meta = applicantChatMeta[key];
        if (meta?['isDeleted'] == true) continue;

        final st = (a['status'] ?? '').toString().toLowerCase();
        final msgCount = (meta?['messageCount'] as num?)?.toInt() ?? 0;
        final customTags = (meta?['customTags'] is List)
            ? (meta!['customTags'] as List)
                  .map((e) => e.toString().trim())
                  .where((e) => e.isNotEmpty)
                  .toList()
            : <String>[];
        final remark = (a['reviewRemarks'] ?? '').toString().trim();
        final lastMsg = (meta?['lastMessage'] ?? remark).toString().trim();

        final hasActivity =
            st == 'shortlisted' ||
            st == 'hired' ||
            st == 'accepted' ||
            msgCount > 0 ||
            customTags.isNotEmpty ||
            remark.isNotEmpty;
        if (!hasActivity) continue;

        final company = (a['company'] ?? '').toString();
        threads.add({
          'key': key,
          'sourceType': 'subcontractor',
          'postId': wid,
          'appId': aid,
          'name': a['name'] ?? 'Contractor',
          'postTitle': (w['title'] ?? 'Subcontract Work').toString(),
          'headline': company.isNotEmpty
              ? '${w['title']} · $company'
              : (w['title'] ?? 'Subcontract Work').toString(),
          'status': st,
          'lastMessage': lastMsg,
          'lastMessageAt': meta?['lastMessageAt'] ?? a['updatedAt'],
          'messageCount': msgCount,
          'customTags': customTags,
          'isCompanyChat': true,
          'seed':
              "Hello, I've submitted a quote for ${w['title']}. Can we go over the scope and site access?",
        });
      }
    }

    return threads;
  }

  List<Map<String, dynamic>> get shortlistedAndHiredThreads =>
      allCompanyChatThreads
          .where(
            (t) =>
                t['status'] == 'shortlisted' ||
                t['status'] == 'hired' ||
                t['status'] == 'accepted',
          )
          .toList();

  Future<bool> createJob(Map<String, dynamic> body) async {
    await _repo.createJob(body);
    await loadAll();
    Get.snackbar(
      'Job Posted',
      '${body['title']} is now accepting applications.',
      backgroundColor: AppColors.success,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
    );
    return true;
  }

  Future<void> updateJob(String jobId, Map<String, dynamic> body) async {
    await _repo.updateJob(jobId, body);
    await loadAll();
    Get.snackbar(
      'Updated',
      'Job posting updated.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> toggleJobStatus(String jobId) async {
    final idx = jobs.indexWhere((j) => j['id'].toString() == jobId);
    if (idx == -1) return;
    final isActive = jobs[idx]['status'] == 'active';
    final nextStatus = isActive ? 'closed' : 'active';
    await _repo.updateJob(jobId, {'status': nextStatus});
    await loadAll();
    Get.snackbar(
      isActive ? 'Job Closed' : 'Job Reopened',
      isActive
          ? 'No new applications will be accepted.'
          : 'Applications reopened.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> deleteJob(String jobId) async {
    deletingJobIds.add(jobId);
    try {
      await _repo.deleteJob(jobId);
      await loadAll();
      Get.snackbar(
        'Deleted',
        'Job posting deleted.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      deletingJobIds.remove(jobId);
    }
  }

  Future<void> updateJobApplicantStatus({
    required String jobId,
    required String applicantId,
    required String status,
  }) async {
    await _repo.updateJobApplicantStatus(
      jobId: jobId,
      applicantId: applicantId,
      status: status,
    );
    final updated = await _repo.getJobApplicants(jobId);
    applicantsByJob[jobId] = updated;
    applicantsByJob.refresh();
    Get.snackbar(
      'Applicant Updated',
      'Status changed to ${status.capitalizeFirst}.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> deleteJobApplicant(String jobId, String applicantId) async {
    await _repo.deleteJobApplicant(jobId, applicantId);
    applicantsByJob[jobId] = await _repo.getJobApplicants(jobId);
    applicantsByJob.refresh();
    Get.snackbar(
      'Removed',
      'Applicant removed.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> bulkDeleteJobApplicants(
    String jobId,
    List<String> applicantIds,
  ) async {
    final ids = applicantIds
        .where((id) => id.trim().isNotEmpty)
        .toSet()
        .toList();
    if (ids.isEmpty) return;
    await Future.wait(ids.map((id) => _repo.deleteJobApplicant(jobId, id)));
    applicantsByJob[jobId] = await _repo.getJobApplicants(jobId);
    applicantsByJob.refresh();
    Get.snackbar(
      'Removed',
      ids.length == 1
          ? '1 candidate removed.'
          : '${ids.length} candidates removed.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<bool> createWorkPost(Map<String, dynamic> body) async {
    await _repo.createWorkPost(body);
    await loadAll();
    Get.snackbar(
      'Subcontract Posted',
      '${body['title']} published.',
      backgroundColor: AppColors.success,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
    );
    return true;
  }

  Future<void> updateWorkPost(String postId, Map<String, dynamic> body) async {
    await _repo.updateWorkPost(postId, body);
    await loadAll();
    Get.snackbar(
      'Updated',
      'Work post updated.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> toggleWorkPostStatus(String postId) async {
    final idx = workPosts.indexWhere((w) => w['id'].toString() == postId);
    if (idx == -1) return;
    final isActive = workPosts[idx]['active'] == true;
    await _repo.updateWorkPost(postId, {'active': !isActive});
    await loadAll();
    Get.snackbar(
      isActive ? 'Work Post Closed' : 'Work Post Reopened',
      isActive ? 'No further bids accepted.' : 'Work post reopened.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> deleteWorkPost(String postId) async {
    deletingWorkIds.add(postId);
    try {
      await _repo.deleteWorkPost(postId);
      await loadAll();
      Get.snackbar(
        'Deleted',
        'Work post deleted.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      deletingWorkIds.remove(postId);
    }
  }

  Future<void> deleteWorkApplication(String applicationId) async {
    await _repo.deleteWorkApplication(applicationId);
    workApplications.assignAll(await _repo.getWorkApplications());
    Get.snackbar(
      'Removed',
      'Subcontract application removed.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> bulkDeleteWorkApplications(List<String> applicationIds) async {
    final ids = applicationIds
        .where((id) => id.trim().isNotEmpty)
        .toSet()
        .toList();
    if (ids.isEmpty) return;
    await Future.wait(ids.map((id) => _repo.deleteWorkApplication(id)));
    workApplications.assignAll(await _repo.getWorkApplications());
    Get.snackbar(
      'Removed',
      ids.length == 1
          ? '1 candidate removed.'
          : '${ids.length} candidates removed.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> updateWorkApplicationStatus({
    required String applicationId,
    required String status,
  }) async {
    await _repo.updateWorkApplicationStatus(
      applicationId: applicationId,
      status: status,
    );
    workApplications.assignAll(await _repo.getWorkApplications());
    Get.snackbar(
      'Applicant Updated',
      'Marked as ${status.capitalizeFirst}.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> loadApplicantChat(String chatKey, {String? seed}) async {
    chatLoading.value = true;
    try {
      final msgs = await _repo.getApplicantChatMessages(
        chatKey,
        seedMessage: seed,
      );
      activeChatMessages.assignAll(msgs);
    } finally {
      chatLoading.value = false;
    }
  }

  Future<void> sendApplicantMessage(String chatKey, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    await _repo.sendApplicantChatMessage(chatKey, trimmed);
    activeChatMessages.assignAll(await _repo.getApplicantChatMessages(chatKey));
    final prev = applicantChatMeta[chatKey] ?? <String, dynamic>{};
    applicantChatMeta[chatKey] = {
      ...prev,
      'chatKey': chatKey,
      'lastMessage': trimmed,
      'lastMessageAt': DateTime.now().toIso8601String(),
      'messageCount': ((prev['messageCount'] as num?)?.toInt() ?? 0) + 1,
      'isDeleted': false,
    };
    applicantChatMeta.refresh();
  }

  Future<void> updateApplicantChatTags(
    String chatKey,
    List<String> tags,
  ) async {
    final clean = tags.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    final prev = applicantChatMeta[chatKey];
    applicantChatMeta[chatKey] = {
      ...(prev ?? <String, dynamic>{}),
      'chatKey': chatKey,
      'customTags': clean,
      'isDeleted': false,
    };
    applicantChatMeta.refresh();
    try {
      await _repo.updateApplicantChatTags(chatKey, clean);
    } catch (_) {
      if (prev != null) {
        applicantChatMeta[chatKey] = prev;
      } else {
        applicantChatMeta.remove(chatKey);
      }
      applicantChatMeta.refresh();
      Get.snackbar(
        'Tag not saved',
        'Custom tags are only available for company job and subcontractor chats.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> deleteApplicantChat(String chatKey) async {
    final prev = applicantChatMeta[chatKey];
    applicantChatMeta[chatKey] = {
      ...(prev ?? <String, dynamic>{}),
      'chatKey': chatKey,
      'isDeleted': true,
      'customTags': <String>[],
    };
    applicantChatMeta.refresh();
    try {
      await _repo.deleteApplicantChat(chatKey);
      Get.snackbar(
        'Chat Deleted',
        'Chat removed from company inbox.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (_) {
      if (prev != null) {
        applicantChatMeta[chatKey] = prev;
      } else {
        applicantChatMeta.remove(chatKey);
      }
      applicantChatMeta.refresh();
      Get.snackbar(
        'Delete Failed',
        'Unable to delete this chat right now.',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<String?> generateJobDescription(Map<String, String> params) async {
    return _repo.generateJobDescription(params);
  }
}
