import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../constants/app_colors.dart';

/// Confirmation dialog for subcontractor delete actions (jobs / candidates)
/// that optionally collects a reason to include in the seeker notification,
/// and displays a shimmer skeleton state while deleting.
class DeleteReasonDialog extends StatefulWidget {
  final String title;
  final String message;
  final String confirmLabel;
  final String reasonHint;
  final String deletingLabel;
  final Future<dynamic> Function(String reason)? onConfirm;

  const DeleteReasonDialog({
    super.key,
    required this.title,
    required this.message,
    required this.confirmLabel,
    this.reasonHint = 'Optional reason (e.g. Position filled, schedule changed)',
    this.deletingLabel = 'Deleting & notifying applicants...',
    this.onConfirm,
  });

  /// Legacy string-only helper (returns trimmed reason on confirm, or null on cancel).
  static Future<String?> show(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    String reasonHint = 'Optional reason (e.g. Position filled, schedule changed)',
  }) {
    final callerTheme = Theme.of(context);
    return showDialog<String>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (_) => Theme(
        data: callerTheme,
        child: DeleteReasonDialog(
          title: title,
          message: message,
          confirmLabel: confirmLabel,
          reasonHint: reasonHint,
        ),
      ),
    );
  }

  /// Shows confirmation with an inline deleting shimmer skeleton while [onConfirm] runs.
  /// Returns the value returned by [onConfirm], or `null` if cancelled / failed.
  static Future<T?> showAndRun<T>(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    required Future<T> Function(String reason) onConfirm,
    String reasonHint = 'Optional reason (e.g. Position filled, schedule changed)',
    String deletingLabel = 'Deleting & notifying applicants...',
  }) async {
    final callerTheme = Theme.of(context);
    final res = await showDialog<dynamic>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (_) => Theme(
        data: callerTheme,
        child: DeleteReasonDialog(
          title: title,
          message: message,
          confirmLabel: confirmLabel,
          reasonHint: reasonHint,
          deletingLabel: deletingLabel,
          onConfirm: onConfirm,
        ),
      ),
    );
    return res is T ? res : null;
  }

  @override
  State<DeleteReasonDialog> createState() => _DeleteReasonDialogState();
}

class _DeleteReasonDialogState extends State<DeleteReasonDialog> {
  final _reasonCtrl = TextEditingController();
  bool _isDeleting = false;
  String? _errorText;

  static const ShimmerEffect _skeletonEffect = ShimmerEffect(
    baseColor: Color(0xFFFEE2E2),
    highlightColor: Color(0xFFFFF5F5),
  );

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleConfirm() async {
    final reason = _reasonCtrl.text.trim();
    if (widget.onConfirm == null) {
      Navigator.pop(context, reason);
      return;
    }

    setState(() {
      _isDeleting = true;
      _errorText = null;
    });

    try {
      final result = await widget.onConfirm!(reason);
      if (mounted) {
        Navigator.pop(context, result);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isDeleting = false;
        _errorText = 'Failed to delete: $e';
      });
    }
  }

  Widget _buildDeletingSkeleton() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 42,
              height: 42,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const CircularProgressIndicator(
                strokeWidth: 2.4,
                color: Color(0xFFDC2626),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Deleting...',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFDC2626),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.deletingLabel,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Skeletonizer(
          enabled: true,
          effect: _skeletonEffect,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Bone.text(width: 150, fontSize: 14),
                    Spacer(),
                    Bone(width: 56, height: 20, borderRadius: BorderRadius.all(Radius.circular(6))),
                  ],
                ),
                const SizedBox(height: 8),
                const Bone.text(width: 190, fontSize: 12),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Bone(
                        height: 36,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Bone(
                        height: 36,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Bone(
                        height: 36,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Please wait while records are removed and applicants are notified...',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final dialogWidth = math.min(screenWidth - 48, 390.0);

    return PopScope(
      canPop: !_isDeleting,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          width: dialogWidth,
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFFECACA), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: _isDeleting
                ? _buildDeletingSkeleton()
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.delete_forever_rounded,
                              color: Color(0xFFDC2626),
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              widget.title,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.dark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        widget.message,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (_errorText != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFFECACA)),
                          ),
                          child: Text(
                            _errorText!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFFDC2626),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      TextField(
                        controller: _reasonCtrl,
                        maxLines: 2,
                        textCapitalization: TextCapitalization.sentences,
                        style: const TextStyle(fontSize: 13, color: AppColors.dark),
                        decoration: InputDecoration(
                          labelText: 'Notification Note (Optional)',
                          labelStyle: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                          hintText: widget.reasonHint,
                          hintStyle: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF9FAFB),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: AppColors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: AppColors.border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: Color(0xFFDC2626),
                              width: 1.4,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(context, null),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.dark,
                                side: const BorderSide(color: AppColors.border),
                                padding: const EdgeInsets.symmetric(vertical: 11),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: const Text(
                                'Cancel',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _handleConfirm,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFDC2626),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(vertical: 11),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: Text(
                                widget.confirmLabel,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
