import 'dart:async';
import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import '../utils/app_spacing.dart';
import '../utils/app_text_styles.dart';

/// Given to MaterialApp, so a toast can be shown from anywhere,
/// even after the screen that asked for it was closed.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

/// Small message at the bottom of the screen.
/// Slides up, stays [seconds] (3 by default), then slides down and fades out.
/// Only one toast is shown at a time.
///
///   showToast('Trip removed', actionLabel: 'Undo', onAction: () {...});
void showToast(
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
  int seconds = 3,
}) {
  final overlay = appNavigatorKey.currentState?.overlay;
  if (overlay == null) return;

  _ToastController.current?.removeNow();
  late final OverlayEntry entry;
  final controller = _ToastController(() => entry.remove());
  entry = OverlayEntry(
    builder: (_) => _Toast(
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: Duration(seconds: seconds),
      controller: controller,
    ),
  );
  _ToastController.current = controller;
  overlay.insert(entry);
}

class _ToastController {
  static _ToastController? current;
  final VoidCallback _remove;
  bool _removed = false;
  _ToastController(this._remove);

  void removeNow() {
    if (_removed) return;
    _removed = true;
    _remove();
    if (current == this) current = null;
  }
}

class _Toast extends StatefulWidget {
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;
  final _ToastController controller;

  const _Toast({
    required this.message,
    required this.actionLabel,
    required this.onAction,
    required this.duration,
    required this.controller,
  });

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _anim.forward(); // slide in
    _timer = Timer(widget.duration, _hide); // auto hide after 3 s
  }

  Future<void> _hide() async {
    _timer?.cancel();
    if (!mounted) return;
    await _anim.reverse(); // slide out
    widget.controller.removeNow();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic);
    final bottom = MediaQuery.paddingOf(context).bottom + 96; // above nav bar

    return Positioned(
      left: AppSpacing.screenH,
      right: AppSpacing.screenH,
      bottom: bottom,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
          child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.6), end: Offset.zero)
                .animate(curve),
            child: FadeTransition(
              opacity: curve,
              child: Material(
                color: AppColors.brandDark,
                elevation: 6,
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                child: Padding(
                  padding: EdgeInsets.only(
                      left: AppSpacing.lg,
                      right: AppSpacing.xs,
                      top: AppSpacing.xs,
                      bottom: AppSpacing.xs),
                  child: Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding:
                              EdgeInsets.symmetric(vertical: AppSpacing.md),
                          child: Text(
                            widget.message,
                            style: AppTextStyles.body
                                .copyWith(color: AppColors.white),
                          ),
                        ),
                      ),
                      if (widget.actionLabel != null)
                        TextButton(
                          onPressed: () {
                            widget.onAction?.call();
                            _hide();
                          },
                          child: Text(
                            widget.actionLabel!,
                            style: AppTextStyles.link
                                .copyWith(color: AppColors.logoLime),
                          ),
                        )
                      else
                        SizedBox(width: AppSpacing.md),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
