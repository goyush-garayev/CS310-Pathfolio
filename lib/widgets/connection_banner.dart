import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/strings.dart';
import '../services/connectivity_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_spacing.dart';
import '../utils/app_text_styles.dart';

/// Small pill at the top of every screen:
/// - offline: dark red "You're offline" (stays until the internet is back)
/// - back online: green "Back online" for 2.5 seconds, then slides away
class ConnectionBanner extends StatefulWidget {
  final Widget child;
  const ConnectionBanner({super.key, required this.child});

  @override
  State<ConnectionBanner> createState() => _ConnectionBannerState();
}

class _ConnectionBannerState extends State<ConnectionBanner> {
  bool? _lastOnline;
  bool _showBackOnline = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onChange(bool online) {
    if (_lastOnline == false && online) {
      // Connection came back: show green message for a moment
      _showBackOnline = true;
      _timer?.cancel();
      _timer = Timer(const Duration(milliseconds: 2500), () {
        if (mounted) setState(() => _showBackOnline = false);
      });
    }
    if (!online) {
      _timer?.cancel();
      _showBackOnline = false;
    }
    _lastOnline = online;
  }

  @override
  Widget build(BuildContext context) {
    final online = context.watch<ConnectivityService>().isOnline;
    if (online != _lastOnline) _onChange(online);

    final visible = !online || _showBackOnline;
    final color = online ? AppColors.success : const Color(0xFFB3261E);
    final icon = online ? Icons.wifi : Icons.wifi_off;
    final text = online
        ? t('Back online')
        : t("You're offline. Saved trips still work.");

    return Stack(
      children: [
        widget.child,
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: IgnorePointer(
              child: AnimatedSlide(
                offset: visible ? Offset.zero : const Offset(0, -1.6),
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                child: AnimatedOpacity(
                  opacity: visible ? 1 : 0,
                  duration: const Duration(milliseconds: 300),
                  child: Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: EdgeInsets.only(top: AppSpacing.xs),
                      padding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.md, vertical: 6),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                        boxShadow: [
                          BoxShadow(
                              color: AppColors.shadow,
                              blurRadius: 10,
                              offset: Offset(0, 3)),
                        ],
                      ),
                      child: Material(
                        type: MaterialType.transparency,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(icon, size: 16, color: AppColors.white),
                            SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                text,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.small.copyWith(
                                    color: AppColors.white,
                                    fontWeight: FontWeight.w600),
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
      ],
    );
  }
}
