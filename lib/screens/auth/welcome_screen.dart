import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_routes.dart';
import '../../utils/app_spacing.dart';
import '../../utils/app_text_styles.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_toast.dart';
import '../../l10n/strings.dart';
import '../../widgets/common.dart';

/// First screen: logo, slogan, Sign up / Log in / Continue as guest.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _loading = false;

  /// Logs in anonymously. AuthGate then opens Home by itself.
  Future<void> _guest() async {
    setState(() => _loading = true);
    final error = await context.read<AuthService>().continueAsGuest();
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      showToast(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light, // white clock/battery on green
      child: Scaffold(
      backgroundColor: AppColors.brandDark,
      body: Stack(
        children: [
          // Decorative circles from the design
          Positioned(
            top: -size.width * 0.25,
            right: -size.width * 0.25,
            child: _circle(size.width * 0.85, AppColors.accent),
          ),
          Positioned(
            bottom: -size.width * 0.15,
            left: -size.width * 0.25,
            child: _circle(size.width * 0.6, const Color(0xFFD2F76B)),
          ),
          SafeArea(
            child: ResponsiveBody(
              child: LayoutBuilder(
                builder: (context, c) => SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.xxl),
                  child: ConstrainedBox(
                    // At least screen height, so buttons stay at the bottom
                    constraints: BoxConstraints(minHeight: c.maxHeight),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Spacer(flex: 3),
                          BrandLogo(iconHeight: 48),
                          Gap(AppSpacing.lg),
                          Text(
                            t('Your trip, built\naround you'),
                            style: AppTextStyles.display
                                .copyWith(color: AppColors.white),
                          ),
                          Gap(AppSpacing.md),
                          Text(
                            t('Tell us what you love. We build the itinerary.'),
                            style: AppTextStyles.body.copyWith(
                                color: AppColors.white, fontSize: 16),
                          ),
                          Spacer(flex: 4),
                          Gap(AppSpacing.xxl),
                          PrimaryButton(
                            label: t('Sign up'),
                            onPressed: () => Navigator.pushNamed(
                                context, AppRoutes.signUp),
                          ),
                          Gap(AppSpacing.md),
                          SecondaryButton(
                            label: t('Log in'),
                            foreground: AppColors.white,
                            borderColor: AppColors.white,
                            onPressed: () =>
                                Navigator.pushNamed(context, AppRoutes.logIn),
                          ),
                          Gap(AppSpacing.sm),
                          Center(
                            child: TextButton(
                              onPressed: _loading ? null : _guest,
                              child: Text(
                                _loading ? t('Please wait...') : t('Continue as guest'),
                                style: AppTextStyles.link.copyWith(
                                  color: AppColors.white,
                                  decoration: TextDecoration.underline,
                                  decorationColor: AppColors.white,
                                ),
                              ),
                            ),
                          ),
                          Gap(AppSpacing.md),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
    );
  }

  Widget _circle(double d, Color color) => Container(
        width: d,
        height: d,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}
