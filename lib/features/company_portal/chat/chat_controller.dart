import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/api_error_parser.dart';
import '../core/company_portal_repository.dart';

class ChatController extends GetxController {
  final CompanyPortalRepository _repo = CompanyPortalRepository();

  final loading = true.obs;
  final conversations = <Map<String, dynamic>>[].obs;
  final filterIndex = 0.obs; // 0: All, 1: Unread
  final currentUserId = RxnString();

  final messagesLoading = false.obs;
  final sending = false.obs;
  final messages = <Map<String, dynamic>>[].obs;
  final messageCtrl = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    _initAndLoad();
  }

  @override
  void onClose() {
    messageCtrl.dispose();
    super.onClose();
  }

  Future<void> _initAndLoad() async {
    currentUserId.value = await CompanyPortalRepository.readKey('userId');
    await loadConversations();
  }

  Future<void> loadConversations() async {
    loading.value = true;
    try {
      final list = await _repo.getConversations();
      conversations.assignAll(list);
    } catch (_) {
      conversations.clear();
    } finally {
      loading.value = false;
    }
  }

  List<Map<String, dynamic>> get filteredConversations {
    if (filterIndex.value == 1) {
      return conversations
          .where((c) => ((c['unreadCount'] as num?)?.toInt() ?? 0) > 0)
          .toList();
    }
    return conversations;
  }

  int get totalUnread => conversations.fold<int>(
    0,
    (s, c) => s + ((c['unreadCount'] as num?)?.toInt() ?? 0),
  );

  Future<void> openConversation(String conversationId) async {
    messagesLoading.value = true;
    messages.clear();
    try {
      final msgs = await _repo.getMessages(conversationId);
      messages.assignAll(msgs);
      await _repo.markConversationRead(conversationId);
      loadConversations();
    } catch (e) {
      Get.snackbar(
        'Error',
        ApiErrorParser.extractMessage(e, fallback: 'Unable to load messages.'),
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      messagesLoading.value = false;
    }
  }

  Future<void> sendMessage(String conversationId) async {
    final text = messageCtrl.text.trim();
    if (text.isEmpty || sending.value) return;
    sending.value = true;
    try {
      await _repo.sendMessage(conversationId, text);
      messageCtrl.clear();
      final msgs = await _repo.getMessages(conversationId);
      messages.assignAll(msgs);
      loadConversations();
    } catch (e) {
      Get.snackbar(
        'Error',
        ApiErrorParser.extractMessage(e, fallback: 'Failed to send message.'),
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      sending.value = false;
    }
  }

  Future<void> updateTags(String conversationId, List<String> tags) async {
    final clean = tags.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    final idx = conversations.indexWhere(
      (c) => (c['id'] ?? '').toString() == conversationId,
    );
    final prevTags = idx != -1 ? conversations[idx]['customTags'] : null;
    if (idx != -1) {
      conversations[idx] = {...conversations[idx], 'customTags': clean};
      conversations.refresh();
    }
    try {
      await _repo.updateConversationTags(conversationId, clean);
    } catch (e) {
      if (idx != -1) {
        conversations[idx] = {...conversations[idx], 'customTags': prevTags};
        conversations.refresh();
      }
      Get.snackbar(
        'Error',
        ApiErrorParser.extractMessage(e, fallback: 'Failed to update tags.'),
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> deleteConversation(String conversationId) async {
    final idx = conversations.indexWhere(
      (c) => (c['id'] ?? '').toString() == conversationId,
    );
    final removed = idx != -1 ? conversations[idx] : null;
    if (idx != -1) {
      conversations.removeAt(idx);
    }
    try {
      await _repo.deleteConversation(conversationId);
      Get.snackbar(
        'Chat Deleted',
        'Conversation removed.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      if (removed != null) {
        conversations.insert(idx.clamp(0, conversations.length), removed);
      }
      Get.snackbar(
        'Error',
        ApiErrorParser.extractMessage(e, fallback: 'Failed to delete chat.'),
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}
