import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../theme/app_colors.dart';
import '../../theme/widgets/gung_card.dart';

enum LoadingSkeletonVariant {
  list,
  dashboard,
  detail,
  chat,
  analytics,
}

class _ShimmerScope extends InheritedWidget {
  const _ShimmerScope({
    required this.progress,
    required super.child,
  });

  final double progress;

  static double of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_ShimmerScope>()?.progress ??
        0.5;
  }

  @override
  bool updateShouldNotify(_ShimmerScope oldWidget) =>
      progress != oldWidget.progress;
}

class ShimmerSweep extends StatefulWidget {
  const ShimmerSweep({super.key, required this.child});

  final Widget child;

  @override
  State<ShimmerSweep> createState() => _ShimmerSweepState();
}

class _ShimmerSweepState extends State<ShimmerSweep>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => _ShimmerScope(
        progress: _controller.value,
        child: child!,
      ),
      child: widget.child,
    );
  }
}

class ShimmerBox extends StatelessWidget {
  const ShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 10,
  });

  final double? width;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final t = _ShimmerScope.of(context);
    final slide = -1.2 + (t * 2.4);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment(slide - 0.8, -0.2),
          end: Alignment(slide + 0.8, 0.2),
          colors: const [
            Color(0xFFE4E9F4),
            Color(0xFFF6F8FD),
            Color(0xFFE4E9F4),
          ],
          stops: const [0.1, 0.5, 0.9],
        ),
      ),
    );
  }
}

class InlineShimmerPill extends StatelessWidget {
  const InlineShimmerPill({
    super.key,
    this.width = 56,
    this.height = 12,
  });

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ShimmerSweep(
      child: ShimmerBox(
        width: width,
        height: height,
        borderRadius: 999,
      ),
    );
  }
}

class TrackingShimmerSkeleton extends StatelessWidget {
  const TrackingShimmerSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerSweep(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                ShimmerBox(width: 110, height: 22, borderRadius: 999),
                SizedBox(width: 8),
                ShimmerBox(width: 90, height: 22, borderRadius: 999),
              ],
            ),
            const SizedBox(height: 10),
            const ShimmerBox(width: 190, height: 12),
            const SizedBox(height: 14),
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerBox(width: 12, height: 12, borderRadius: 999),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerBox(height: 12),
                        SizedBox(height: 6),
                        ShimmerBox(width: 130, height: 10),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class LoadingStateView extends StatelessWidget {
  const LoadingStateView({
    super.key,
    this.message = 'Memuat data...',
    this.variant = LoadingSkeletonVariant.list,
  });

  final String message;
  final LoadingSkeletonVariant variant;

  @override
  Widget build(BuildContext context) {
    final skeletonBody = switch (variant) {
      LoadingSkeletonVariant.dashboard => const _DashboardSkeleton(),
      LoadingSkeletonVariant.detail => const _DetailSkeleton(),
      LoadingSkeletonVariant.chat => const _ChatSkeleton(),
      LoadingSkeletonVariant.analytics => const _AnalyticsSkeleton(),
      LoadingSkeletonVariant.list => const _ListSkeleton(),
    };

    return Semantics(
      label: message,
      child: ShimmerSweep(
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.hasBoundedHeight) {
              return SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                child: skeletonBody,
              );
            }
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
              child: skeletonBody,
            );
          },
        ),
      ),
    );
  }
}

class _ListSkeleton extends StatelessWidget {
  const _ListSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 4; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          const GungCard(
            padding: EdgeInsets.all(14),
            child: Row(
              children: [
                ShimmerBox(width: 52, height: 52, borderRadius: 14),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerBox(width: 160, height: 14),
                      SizedBox(height: 8),
                      ShimmerBox(height: 12),
                      SizedBox(height: 8),
                      ShimmerBox(width: 96, height: 18, borderRadius: 999),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GungCard(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBox(width: 140, height: 14),
              SizedBox(height: 8),
              ShimmerBox(width: 220, height: 24),
              SizedBox(height: 12),
              ShimmerBox(height: 36, borderRadius: 12),
            ],
          ),
        ),
        SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: GungCard(
                padding: EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(width: 68, height: 12),
                    SizedBox(height: 10),
                    ShimmerBox(width: 52, height: 22),
                  ],
                ),
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: GungCard(
                padding: EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(width: 78, height: 12),
                    SizedBox(height: 10),
                    ShimmerBox(width: 52, height: 22),
                  ],
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 12),
        _ListSkeleton(),
      ],
    );
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GungCard(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ShimmerBox(width: 140, height: 16),
                  ShimmerBox(width: 84, height: 24, borderRadius: 999),
                ],
              ),
              SizedBox(height: 10),
              ShimmerBox(width: 190, height: 12),
            ],
          ),
        ),
        SizedBox(height: 12),
        GungCard(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBox(width: 120, height: 14),
              SizedBox(height: 12),
              ShimmerBox(height: 14),
              SizedBox(height: 8),
              ShimmerBox(width: 240, height: 14),
              SizedBox(height: 8),
              ShimmerBox(width: 170, height: 14),
            ],
          ),
        ),
        SizedBox(height: 12),
        GungCard(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBox(width: 110, height: 14),
              SizedBox(height: 12),
              ShimmerBox(height: 54, borderRadius: 12),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChatSkeleton extends StatelessWidget {
  const _ChatSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: ShimmerBox(width: 220, height: 48, borderRadius: 18),
        ),
        SizedBox(height: 12),
        Align(
          alignment: Alignment.centerRight,
          child: ShimmerBox(width: 180, height: 42, borderRadius: 18),
        ),
        SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: ShimmerBox(width: 250, height: 58, borderRadius: 18),
        ),
        SizedBox(height: 12),
        Align(
          alignment: Alignment.centerRight,
          child: ShimmerBox(width: 160, height: 44, borderRadius: 18),
        ),
      ],
    );
  }
}

class _AnalyticsSkeleton extends StatelessWidget {
  const _AnalyticsSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GungCard(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBox(width: 150, height: 16),
              SizedBox(height: 14),
              ShimmerBox(height: 160, borderRadius: 16),
            ],
          ),
        ),
        SizedBox(height: 12),
        _ListSkeleton(),
      ],
    );
  }
}

class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String description;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: GungCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: AppColors.cobaltSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: AppColors.cobalt, size: 22),
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: 18),
                  OutlinedButton(
                    onPressed: onAction,
                    child: Text(actionLabel!),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ErrorStateView extends StatelessWidget {
  const ErrorStateView({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: GungCard(
            padding: const EdgeInsets.all(24),
            borderColor: AppColors.statusDangerBorder,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: AppColors.statusDangerBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    PhosphorIconsRegular.warning,
                    color: AppColors.statusDanger,
                    size: 24,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Gagal memuat data',
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: Icon(PhosphorIconsRegular.arrowClockwise, size: 18),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
