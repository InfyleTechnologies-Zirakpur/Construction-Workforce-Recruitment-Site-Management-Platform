import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

class CompleteProfileDocumentsStudio extends StatelessWidget {
  final List<Map<String, dynamic>> documentSpecs;
  final Map<String, String?> uploadedDocs;
  final String? uploadingDocType;
  final void Function(String type, String title) onPickDocument;

  const CompleteProfileDocumentsStudio({
    super.key,
    required this.documentSpecs,
    required this.uploadedDocs,
    required this.uploadingDocType,
    required this.onPickDocument,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final narrow = box.maxWidth < 340;

        return Column(
          children: [
            for (var i = 0; i < documentSpecs.length; i++) ...[
              if (i > 0)
                const Divider(height: 22, color: Color(0xFFF1F5F9)),
              _buildRow(documentSpecs[i], narrow),
            ],
          ],
        );
      },
    );
  }

  Widget _buildRow(Map<String, dynamic> doc, bool narrow) {
    final type = (doc['type'] ?? '').toString();
    final title = (doc['title'] ?? '').toString();
    final subtitle = (doc['subtitle'] ?? '').toString();
    final badge = (doc['badge'] ?? '').toString();
    final icon = doc['icon'] as IconData? ?? Icons.description_outlined;
    final isKey = doc['isKey'] == true;
    final filename = uploadedDocs[type];
    final isUploaded = filename != null;

    final leading = Container(
      width: narrow ? 34 : 40,
      height: narrow ? 34 : 40,
      decoration: BoxDecoration(
        color: isUploaded
            ? const Color(0xFFDCFCE7)
            : AppColors.peachBackground,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        isUploaded ? Icons.verified_rounded : icon,
        color: isUploaded ? const Color(0xFF16A34A) : AppColors.primary,
        size: narrow ? 18 : 20,
      ),
    );

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: narrow ? 14 : 15.5,
                fontWeight: FontWeight.w700,
                color: AppColors.dark,
              ),
            ),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
              decoration: BoxDecoration(
                color: isKey
                    ? const Color(0xFFFEF2F2)
                    : const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: isKey
                      ? const Color(0xFFFECACA)
                      : const Color(0xFFBBF7D0),
                  width: 0.6,
                ),
              ),
              child: Text(
                badge,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: isKey
                      ? const Color(0xFFDC2626)
                      : const Color(0xFF15803D),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          isUploaded ? 'Uploaded: $filename' : subtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: narrow ? 12.5 : 13.5,
            color: isUploaded
                ? const Color(0xFF16A34A)
                : const Color(0xFF64748B),
            fontWeight: isUploaded ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ],
    );

    final Widget action = uploadingDocType == type
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primary,
            ),
          )
        : OutlinedButton(
            onPressed: uploadingDocType != null
                ? null
                : () => onPickDocument(type, title),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              foregroundColor:
                  isUploaded ? AppColors.dark : AppColors.primary,
              backgroundColor:
                  isUploaded ? Colors.white : AppColors.peachBackground,
              side: BorderSide(
                color: isUploaded
                    ? const Color(0xFFCBD5E1)
                    : AppColors.peachBorder,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              isUploaded ? 'Replace' : 'Upload',
              style:
                  const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          children: [
            leading,
            const SizedBox(width: 10),
            Expanded(child: info),
            if (!narrow) ...[const SizedBox(width: 8), action],
          ],
        ),
        if (narrow) ...[const SizedBox(height: 8), action],
      ],
    );
  }
}