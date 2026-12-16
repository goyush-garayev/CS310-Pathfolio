import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_routes.dart';
import '../../utils/app_spacing.dart';
import '../../utils/app_text_styles.dart';
import '../../widgets/app_toast.dart';
import '../../l10n/strings.dart';
import '../../widgets/app_buttons.dart';

/// "—— or ——" line between the form and the social buttons.
class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Divider(color: AppColors.border)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(t('or'), style: AppTextStyles.label),
        ),
        Expanded(child: Divider(color: AppColors.border)),
      ],
    );
  }
}

/// Google login (works) and Apple login (coming soon).
class SocialButtons extends StatefulWidget {
  const SocialButtons({super.key});

  @override
  State<SocialButtons> createState() => _SocialButtonsState();
}

class _SocialButtonsState extends State<SocialButtons> {
  bool _loading = false;

  Future<void> _google() async {
    setState(() => _loading = true);
    final error = await context.read<AuthService>().signInWithGoogle();
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      showToast(error);
      return;
    }
    // Back to the first route: AuthGate now shows Home
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.welcome, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SecondaryButton(
          label: _loading ? t('Opening Google...') : t('Continue with Google'),
          icon: Icons.g_mobiledata,
          onPressed: _loading ? null : _google,
        ),
        SizedBox(height: AppSpacing.md),
        SecondaryButton(
          label: t('Continue with Apple'),
          icon: Icons.apple,
          onPressed: () => showToast(t('Apple login is coming soon')),
        ),
      ],
    );
  }
}
