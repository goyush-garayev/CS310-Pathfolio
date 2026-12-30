import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/settings_store.dart';
import '../../data/trip_store.dart';
import '../../widgets/app_toast.dart';
import '../../services/auth_service.dart';
import '../../utils/currency.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_routes.dart';
import '../../utils/app_spacing.dart';
import '../../utils/app_text_styles.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/common.dart';
import '../../l10n/strings.dart';
import '../../widgets/segmented_selector.dart';

/// Account tab: profile, currency, language, theme, log out.
/// Settings are UI only in Step 2 (they are not saved yet).
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  String _date(DateTime d) =>
      '${d.day} ${t(_months[d.month - 1])}, ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  /// Text for the "About costs" box.
  String _costsText(String currency) {
    final updated = Currency.updatedAt;
    var text = t('All prices are estimates. ');
    if (updated == null) {
      text += t('Exchange rates are approximate (no internet yet).');
    } else {
      text += t('Exchange rates update once a day. Last update: {date}.',
          {'date': _date(updated)});
    }
    if (currency != 'USD') {
      text += '\n${Currency.rateText(currency)}';
    }
    return text;
  }

  /// Asks first, then deletes all of the user's trips.
  Future<void> _confirmDeleteAll() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('Delete all trips?')),
        content: Text(
            t('All your saved trips will be deleted. This cannot be undone.')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t('Cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t('Delete'),
                  style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    final message = await context.read<TripStore>().deleteAllTrips();
    showToast(message ?? t('All trips deleted'));
  }

  Future<void> _confirmLogOut() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('Log out?'), style: AppTextStyles.h2),
        content: Text(
            context.read<AuthService>().isGuest
                ? t('You are a guest. Your trips will be lost. Sign up first to keep them.')
                : t('You can log in again any time.'),
            style: AppTextStyles.body),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t('Cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t('Log out'),
                  style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    final auth = context.read<AuthService>();
    // The next login starts on Explore, not on Account
    await context.read<SettingsStore>().setLastTab(0);
    await auth.logOut();
    if (!mounted) return;
    // Back to the Log in screen. All other screens are removed, so the
    // user can't go back to protected screens.
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.logIn, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final settings = context.watch<SettingsStore>();

    return SafeArea(
      bottom: false,
      child: ResponsiveBody(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              AppSpacing.screenH, AppSpacing.sm, AppSpacing.screenH, 110),
          children: [
            ScreenHeader(title: t('Account')),
            Gap(AppSpacing.lg),
            // Profile card
            SurfaceCard(
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.primary,
                    child: Text(auth.initials,
                        style: TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            color: AppColors.logoLime,
                            fontWeight: FontWeight.w700,
                            fontSize: 18)),
                  ),
                  Gap.h(AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(auth.displayName,
                            style: AppTextStyles.h3,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        Text(auth.email,
                            style: AppTextStyles.bodyMuted,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  if (auth.isGuest)
                    TextButton(
                      onPressed: () =>
                          Navigator.pushNamed(context, AppRoutes.signUp),
                      child: Text(t('Sign up'), style: AppTextStyles.link),
                    ),
                ],
              ),
            ),
            Gap(AppSpacing.xl),
            // Currency
            Text(t('Currency'), style: AppTextStyles.label),
            Gap(AppSpacing.sm - 2),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final c in Currency.codes)
                  ChoiceChip(
                    label: Text(Currency.label(c)),
                    selected: settings.currency == c,
                    showCheckmark: false,
                    selectedColor: AppColors.primarySoft,
                    backgroundColor: AppColors.surface,
                    labelStyle: AppTextStyles.chip,
                    shape: StadiumBorder(
                      side: BorderSide(
                          color: settings.currency == c
                              ? AppColors.text
                              : AppColors.border),
                    ),
                    onSelected: (_) => settings.setCurrency(c),
                  ),
              ],
            ),
            Gap(AppSpacing.lg),
            SegmentedSelector(
              label: t('Language'),
              options: SettingsStore.languages,
              value: settings.language,
              onChanged: settings.setLanguage,
            ),
            Gap(AppSpacing.lg),
            SegmentedSelector(
              label: t('Theme'),
              options: ['Light', 'Dark', 'System'],
              value: settings.theme,
              onChanged: settings.setTheme,
            ),
            Gap(AppSpacing.xl),
            InfoBox(
              title: t('About costs'),
              text: _costsText(settings.currency),
            ),
            // Attribution (required by the free rates service)
            Padding(
              padding: EdgeInsets.only(top: AppSpacing.xs),
              child: GestureDetector(
                onTap: () => launchUrl(
                    Uri.parse('https://www.exchangerate-api.com'),
                    mode: LaunchMode.externalApplication),
                child: Text(t('Rates by ExchangeRate-API'),
                    style: AppTextStyles.small
                        .copyWith(decoration: TextDecoration.underline)),
              ),
            ),
            Gap(AppSpacing.xl),
            SecondaryButton(
              label: t('Delete all my trips'),
              icon: Icons.delete_sweep_outlined,
              onPressed: _confirmDeleteAll,
            ),
            Gap(AppSpacing.md),
            SecondaryButton(
              label: auth.isGuest ? t('Leave guest mode') : t('Log out'),
              icon: Icons.logout,
              foreground: AppColors.error,
              borderColor: AppColors.error,
              onPressed: _confirmLogOut,
            ),
            Gap(AppSpacing.lg),
            Center(
              child: Text('PathFolio v1.0 · CS310 Group 16',
                  style: AppTextStyles.small),
            ),
          ],
        ),
      ),
    );
  }
}
