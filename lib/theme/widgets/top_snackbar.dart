import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../app_colors.dart';

enum GungSnackBarType {
  success,
  error,
  info,
}

_TopSnackBarState? _activeTopSnackBar;

/// Menampilkan notifikasi snackbar melayang di bagian atas layar dengan
/// animasi geser, pudar, dan skala yang halus.
void showGungSnackBar(
  BuildContext context,
  String message, {
  GungSnackBarType type = GungSnackBarType.info,
  Duration duration = const Duration(milliseconds: 2800),
}) {
  if (!context.mounted) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  _activeTopSnackBar?._dismissImmediately();

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (overlayContext) => _TopSnackBarOverlay(
      message: message,
      type: type,
      duration: duration,
      onDismissed: () {
        if (entry.mounted) {
          entry.remove();
        }
      },
      onRegister: (state) => _activeTopSnackBar = state,
      onUnregister: (state) {
        if (_activeTopSnackBar == state) {
          _activeTopSnackBar = null;
        }
      },
    ),
  );

  overlay.insert(entry);
}

class _TopSnackBarOverlay extends StatefulWidget {
  const _TopSnackBarOverlay({
    required this.message,
    required this.type,
    required this.duration,
    required this.onDismissed,
    required this.onRegister,
    required this.onUnregister,
  });

  final String message;
  final GungSnackBarType type;
  final Duration duration;
  final VoidCallback onDismissed;
  final ValueChanged<_TopSnackBarState> onRegister;
  final ValueChanged<_TopSnackBarState> onUnregister;

  @override
  State<_TopSnackBarOverlay> createState() => _TopSnackBarState();
}

class _TopSnackBarState extends State<_TopSnackBarOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  Timer? _autoDismissTimer;
  bool _isDismissing = false;

  @override
  void initState() {
    super.initState();
    widget.onRegister(this);

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
      reverseDuration: const Duration(milliseconds: 230),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1.15),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.75, curve: Curves.easeOut),
      reverseCurve: Curves.easeIn,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.94,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      ),
    );

    _controller.forward();
    _autoDismissTimer = Timer(widget.duration, _dismissAnimated);
  }

  Future<void> _dismissAnimated() async {
    if (_isDismissing || !mounted) return;
    _isDismissing = true;
    _autoDismissTimer?.cancel();
    await _controller.reverse();
    if (mounted) {
      widget.onUnregister(this);
      widget.onDismissed();
    }
  }

  void _dismissImmediately() {
    _autoDismissTimer?.cancel();
    _isDismissing = true;
    widget.onUnregister(this);
    widget.onDismissed();
  }

  @override
  void dispose() {
    _autoDismissTimer?.cancel();
    widget.onUnregister(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;
    final style = _styleForType(widget.type);

    return Positioned(
      top: topPadding + 10,
      left: 16,
      right: 16,
      child: IgnorePointer(
        ignoring: _isDismissing,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SlideTransition(
              position: _slideAnimation,
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: GestureDetector(
                    onVerticalDragEnd: (details) {
                      if ((details.primaryVelocity ?? 0) < -120) {
                        _dismissAnimated();
                      }
                    },
                    child: Material(
                      color: Colors.transparent,
                      child: Container(
                        key: const Key('gung_top_snackbar'),
                        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.96),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: style.borderColor,
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: style.shadowColor,
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: style.badgeBg,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                style.icon,
                                size: 18,
                                color: style.accentColor,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                widget.message,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: AppColors.textPrimary,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      height: 1.35,
                                    ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip: 'Tutup notifikasi',
                              constraints: const BoxConstraints(
                                minWidth: 40,
                                minHeight: 40,
                              ),
                              padding: EdgeInsets.zero,
                              onPressed: _dismissAnimated,
                              icon: Icon(
                                PhosphorIconsRegular.x,
                                size: 16,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  ({
    IconData icon,
    Color accentColor,
    Color badgeBg,
    Color borderColor,
    Color shadowColor,
  }) _styleForType(GungSnackBarType type) {
    switch (type) {
      case GungSnackBarType.success:
        return (
          icon: PhosphorIconsFill.checkCircle,
          accentColor: AppColors.statusSuccess,
          badgeBg: AppColors.statusSuccessBg,
          borderColor: AppColors.statusSuccessBorder,
          shadowColor: const Color(0x1815803D),
        );
      case GungSnackBarType.error:
        return (
          icon: PhosphorIconsFill.warningCircle,
          accentColor: AppColors.statusDanger,
          badgeBg: AppColors.statusDangerBg,
          borderColor: AppColors.statusDangerBorder,
          shadowColor: const Color(0x18DC2626),
        );
      case GungSnackBarType.info:
        return (
          icon: PhosphorIconsFill.info,
          accentColor: AppColors.cobalt,
          badgeBg: AppColors.cobaltSoft,
          borderColor: AppColors.cobaltBorder,
          shadowColor: AppColors.cobaltShadow,
        );
    }
  }
}
