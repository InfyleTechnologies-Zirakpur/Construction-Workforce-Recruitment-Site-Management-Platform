import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Gradient behind the status bar and header that fades into white.
/// On scroll the gradient moves up and the header + status bar turn white.
class GradientHeaderLayout extends StatefulWidget {
  /// Color at the very top (status bar area).
  final Color color;

  /// Header height, not counting the status bar.
  final double headerHeight;

  /// Builds the header. It covers the status bar area too.
  /// progress: 0.0 = on the gradient, 1.0 = fully white.
  final Widget Function(BuildContext context, double progress) headerBuilder;

  /// Scrollable content (ListView, or RefreshIndicator + ListView).
  final Widget child;

  const GradientHeaderLayout({
    super.key,
    required this.color,
    required this.headerBuilder,
    required this.child,
    this.headerHeight = 60,
  });

  @override
  State<GradientHeaderLayout> createState() => _GradientHeaderLayoutState();
}

class _GradientHeaderLayoutState extends State<GradientHeaderLayout> {
  static const double _gradientBelowHeader = 110; // how far the color goes down
  static const double _fadeDistance = 60; // scroll needed to become fully white

  final ValueNotifier<double> _offset = ValueNotifier<double>(0);

  bool _onNotification(Notification notification) {
    // depth 0 = main vertical list (ignores the horizontal filter chips)
    if (notification is ScrollNotification && notification.depth == 0) {
      _offset.value = math.max(0.0, notification.metrics.pixels);
    } else if (notification is ScrollMetricsNotification &&
        notification.depth == 0) {
      _offset.value = math.max(0.0, notification.metrics.pixels);
    }
    return false;
  }

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final headerExtent = topInset + widget.headerHeight;
    final gradientHeight = headerExtent + _gradientBelowHeader;

    return NotificationListener<Notification>(
      onNotification: _onNotification,
      child: Stack(
        children: [
          // Gradient background, scrolls up with the content
          ValueListenableBuilder<double>(
            valueListenable: _offset,
            builder: (context, offset, child) => Positioned(
              top: -offset,
              left: 0,
              right: 0,
              height: gradientHeight,
              child: child!,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    widget.color,
                    Color.lerp(widget.color, Colors.white, 0.15)!,
                    Colors.white,
                  ],
                  // keeps the color strong behind the header text
                  stops: [0.0, headerExtent / gradientHeight, 1.0],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Column(
              children: [
                // Fixed header, including the status bar area
                ValueListenableBuilder<double>(
                  valueListenable: _offset,
                  builder: (context, offset, _) {
                    final t = (offset / _fadeDistance).clamp(0.0, 1.0);
                    final onColor = t < 0.5;

                    return AnnotatedRegion<SystemUiOverlayStyle>(
                      value: SystemUiOverlayStyle(
                        statusBarColor: Colors.transparent,
                        // Android
                        statusBarIconBrightness:
                            onColor ? Brightness.light : Brightness.dark,
                        // iOS
                        statusBarBrightness:
                            onColor ? Brightness.dark : Brightness.light,
                      ),
                      child: Container(
                        height: headerExtent,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: t),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06 * t),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: widget.headerBuilder(context, t),
                      ),
                    );
                  },
                ),
                Expanded(
                  child: SafeArea(top: false, child: widget.child),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}