import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Lightweight pulsing skeleton loader matching [HomeScreen]'s dashboard layout
/// so startup feels calm and avoids a sudden layout jump when data arrives.
class HomeDashboardSkeleton extends StatefulWidget {
  const HomeDashboardSkeleton({super.key});

  @override
  State<HomeDashboardSkeleton> createState() => _HomeDashboardSkeletonState();
}

class _HomeDashboardSkeletonState extends State<HomeDashboardSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _opacity = Tween<double>(begin: 0.45, end: 0.9).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLight = MatCareTheme.isLight(context);
    final surface = MatCareTheme.surfaceColor(context);
    final blockColor = isLight
        ? const Color(0xFFF3E2EC)
        : MatCareTheme.tintedSurface;
    final borderColor = MatCareTheme.borderColor(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: MatCareTheme.pageColor(context),
      body: Container(
        decoration: BoxDecoration(
          color: isLight ? MatCareTheme.lightBackground : null,
          gradient: isLight ? null : MatCareTheme.subtleBackgroundGradient,
        ),
        child: SafeArea(
          bottom: false,
          child: AnimatedBuilder(
            animation: _opacity,
            builder: (context, _) {
              final pulse = reduceMotion ? 0.7 : _opacity.value;
              return SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Compact Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _SkeletonBox(
                          width: 50,
                          height: 50,
                          radius: 25,
                          color: blockColor,
                          opacity: pulse,
                        ),
                        Row(
                          children: [
                            _SkeletonBox(
                              width: 76,
                              height: 36,
                              radius: 20,
                              color: blockColor,
                              opacity: pulse,
                            ),
                            const SizedBox(width: 10),
                            _SkeletonBox(
                              width: 40,
                              height: 40,
                              radius: 20,
                              color: blockColor,
                              opacity: pulse,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // 2. Greeting
                    _SkeletonBox(
                      width: 120,
                      height: 16,
                      radius: 8,
                      color: blockColor,
                      opacity: pulse,
                    ),
                    const SizedBox(height: 10),
                    _SkeletonBox(
                      width: 210,
                      height: 28,
                      radius: 10,
                      color: blockColor,
                      opacity: pulse,
                    ),
                    const SizedBox(height: 22),

                    // 3. Primary Pregnancy Journey Card
                    Container(
                      height: 196,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _SkeletonBox(
                            width: 110,
                            height: 24,
                            radius: 12,
                            color: blockColor,
                            opacity: pulse,
                          ),
                          const SizedBox(height: 16),
                          _SkeletonBox(
                            width: 180,
                            height: 22,
                            radius: 8,
                            color: blockColor,
                            opacity: pulse,
                          ),
                          const SizedBox(height: 10),
                          _SkeletonBox(
                            width: double.infinity,
                            height: 14,
                            radius: 7,
                            color: blockColor,
                            opacity: pulse,
                          ),
                          const Spacer(),
                          _SkeletonBox(
                            width: double.infinity,
                            height: 10,
                            radius: 5,
                            color: blockColor,
                            opacity: pulse,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),

                    // 4. Daily Health Summary (2x2 Grid)
                    _SkeletonBox(
                      width: 170,
                      height: 18,
                      radius: 8,
                      color: blockColor,
                      opacity: pulse,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _SkeletonCard(
                            height: 108,
                            surface: surface,
                            border: borderColor,
                            blockColor: blockColor,
                            opacity: pulse,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _SkeletonCard(
                            height: 108,
                            surface: surface,
                            border: borderColor,
                            blockColor: blockColor,
                            opacity: pulse,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _SkeletonCard(
                            height: 108,
                            surface: surface,
                            border: borderColor,
                            blockColor: blockColor,
                            opacity: pulse,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _SkeletonCard(
                            height: 108,
                            surface: surface,
                            border: borderColor,
                            blockColor: blockColor,
                            opacity: pulse,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),

                    // 5. Care Toolkit
                    _SkeletonBox(
                      width: 130,
                      height: 18,
                      radius: 8,
                      color: blockColor,
                      opacity: pulse,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _SkeletonCard(
                            height: 100,
                            surface: surface,
                            border: borderColor,
                            blockColor: blockColor,
                            opacity: pulse,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _SkeletonCard(
                            height: 100,
                            surface: surface,
                            border: borderColor,
                            blockColor: blockColor,
                            opacity: pulse,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _SkeletonCard(
                            height: 100,
                            surface: surface,
                            border: borderColor,
                            blockColor: blockColor,
                            opacity: pulse,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard({
    required this.height,
    required this.surface,
    required this.border,
    required this.blockColor,
    required this.opacity,
  });

  final double height;
  final Color surface;
  final Color border;
  final Color blockColor;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _SkeletonBox(
            width: 28,
            height: 28,
            radius: 9,
            color: blockColor,
            opacity: opacity,
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SkeletonBox(
                width: 72,
                height: 12,
                radius: 6,
                color: blockColor,
                opacity: opacity,
              ),
              const SizedBox(height: 6),
              _SkeletonBox(
                width: 52,
                height: 14,
                radius: 6,
                color: blockColor,
                opacity: opacity,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({
    required this.width,
    required this.height,
    required this.radius,
    required this.color,
    required this.opacity,
  });

  final double width;
  final double height;
  final double radius;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}
