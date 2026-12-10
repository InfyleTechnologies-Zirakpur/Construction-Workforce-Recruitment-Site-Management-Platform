import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_colors.dart';

class CompleteProfileTradeGrid extends StatelessWidget {
  final List<Map<String, dynamic>> tradeOptions;
  final String selectedTrade;
  final List<String>? selectedTrades;
  final ValueChanged<String> onTradeSelected;
  final String searchQuery;
  final ValueChanged<String>? onAddCustomSkill;

  const CompleteProfileTradeGrid({
    super.key,
    required this.tradeOptions,
    required this.selectedTrade,
    this.selectedTrades,
    required this.onTradeSelected,
    this.searchQuery = '',
    this.onAddCustomSkill,
  });

  @override
  Widget build(BuildContext context) {
    if (tradeOptions.isEmpty) return _buildEmpty();

    // Same height for every card; grows with the phone's font size
    final cardHeight = 20 + MediaQuery.textScalerOf(context).scale(36);

    return LayoutBuilder(
      builder: (context, box) {
        const gap = 10.0;
        final full = box.maxWidth;
        final columns = full >= 520 ? 3 : (full >= 260 ? 2 : 1);
        final width =
            ((full - gap * (columns - 1)) / columns).floorToDouble();

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final trade in tradeOptions)
              _TradeCard(
                key: ValueKey(trade['name']),
                name: (trade['name'] ?? '').toString(),
                specialty: (trade['specialty'] ?? '').toString(),
                icon: trade['icon'] as IconData? ?? Icons.handyman_rounded,
                isSelected: selectedTrades != null
                    ? selectedTrades!.contains(trade['name'])
                    : selectedTrade == trade['name'],
                width: width,
                height: cardHeight,
                onTap: () => onTradeSelected((trade['name'] ?? '').toString()),
              ),
          ],
        );
      },
    );
  }

  Widget _buildEmpty() {
    final query = searchQuery.trim();

    if (query.isEmpty || onAddCustomSkill == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            'No matching skills found',
            style: TextStyle(
              fontSize: 13.5,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onAddCustomSkill!(query),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.peachBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.primary, width: 1.4),
          ),
          child: Row(
            children: [
              const Icon(Icons.add_circle_rounded,
                  size: 28, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      query,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.dark,
                      ),
                    ),
                    const Text(
                      'Not in list • Tap to add this skill',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TradeCard extends StatefulWidget {
  const _TradeCard({
    super.key,
    required this.name,
    required this.specialty,
    required this.icon,
    required this.isSelected,
    required this.width,
    required this.height,
    required this.onTap,
  });

  final String name;
  final String specialty;
  final IconData icon;
  final bool isSelected;
  final double width;
  final double height;
  final VoidCallback onTap;

  @override
  State<_TradeCard> createState() => _TradeCardState();
}

class _TradeCardState extends State<_TradeCard> {
  final _popup = OverlayPortalController();

  void _show() {
    HapticFeedback.mediumImpact();
    _popup.show();
  }

  @override
  Widget build(BuildContext context) {
    return OverlayPortal(
      controller: _popup,
      overlayChildBuilder: (_) => _buildPopup(),
      child: GestureDetector(
        onTap: widget.onTap,
        onLongPressStart: (_) => _show(),
        onLongPressEnd: (_) => _popup.hide(),
        onLongPressCancel: _popup.hide,
        child: SizedBox(
          width: widget.width,
          height: widget.height,
          child: _card(popup: false),
        ),
      ),
    );
  }

  Widget _buildPopup() {
    return Positioned.fill(
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          builder: (_, t, child) => ColoredBox(
            color: Colors.black.withValues(alpha: 0.35 * t),
            child: Center(
              child: Opacity(
                opacity: t,
                child: Transform.scale(scale: 0.85 + 0.15 * t, child: child),
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Material(
                color: Colors.transparent,
                child: _card(popup: true),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card({required bool popup}) {
  final selected = widget.isSelected;

  final name = Text(
    widget.name,
    maxLines: popup ? null : 2,
    overflow: popup ? null : TextOverflow.ellipsis,
    style: TextStyle(
      fontSize: popup ? 18 : 12.5,
      height: 1.2,
      fontWeight: FontWeight.w700,
      color: AppColors.dark,
    ),
  );

  return Container(
    width: popup ? double.infinity : null,
    padding: EdgeInsets.all(popup ? 18 : 8),
    decoration: BoxDecoration(
      color: selected ? AppColors.peachBackground : Colors.white,
      borderRadius: BorderRadius.circular(popup ? 14 : 10),
      border: Border.all(
        color: selected ? AppColors.primary : const Color(0xFFE2E8F0),
        width: selected ? 1.8 : 1,
      ),
    ),
    child: popup
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(widget.icon, size: 34, color: AppColors.primary),
              const SizedBox(height: 8),
              name,
              const SizedBox(height: 4),
              Text(
                widget.specialty,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          )
        : Row(
            children: [
              Icon(widget.icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 6),
              Expanded(child: name),
            ],
          ),
  );
}
}