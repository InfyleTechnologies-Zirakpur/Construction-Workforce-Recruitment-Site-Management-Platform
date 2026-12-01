import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

class CompleteProfileStatsBar extends StatelessWidget {
  final String city;
  final String selectedTrade;
  final int selectedCount;
  final int uploadedDocsCount;

  const CompleteProfileStatsBar({
    super.key,
    required this.city,
    required this.selectedTrade,
    this.selectedCount = 1,
    required this.uploadedDocsCount,
  });

  @override
  Widget build(BuildContext context) {
    final locationLabel = city.trim().isEmpty ? 'Not Set' : city.trim();
    final tradeLabel = selectedCount > 1
        ? '$selectedTrade +${selectedCount - 1}'
        : selectedTrade;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          _buildStatColumn('Location', locationLabel, Icons.location_on_outlined),
          _buildDivider(),
          _buildStatColumn('Trade Skills', tradeLabel, Icons.construction_outlined),
          _buildDivider(),
          _buildStatColumn('Verification', '$uploadedDocsCount/2 Uploaded', Icons.verified_user_outlined),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String label, String value, IconData icon) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: AppColors.dark,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      height: 36,
      width: 1,
      color: AppColors.border,
      margin: const EdgeInsets.symmetric(horizontal: 4),
    );
  }
}
