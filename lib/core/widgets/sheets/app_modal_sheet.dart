import 'package:flutter/material.dart';

/// Shared smooth modal bottom sheet launcher with fast curves and an isolated
/// [RepaintBoundary] layer so sliding modals open without re-rasterizing the
/// underlying scrollable route on every frame.
Future<T?> showSmoothModalSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  Color backgroundColor = Colors.transparent,
  Color? barrierColor,
  ShapeBorder? shape,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    backgroundColor: backgroundColor,
    barrierColor: barrierColor ?? Colors.black.withValues(alpha: 0.45),
    shape: shape,
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 190),
      reverseDuration: Duration(milliseconds: 145),
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    ),
    builder: (ctx) => RepaintBoundary(child: builder(ctx)),
  );
}
