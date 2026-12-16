import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/trip_store.dart';
import '../../models/activity.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_spacing.dart';
import '../../utils/app_text_styles.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/cards.dart';
import '../../widgets/common.dart';
import '../../widgets/pill_chip.dart';
import '../../widgets/app_toast.dart';
import '../../l10n/strings.dart';
import 'trip_args.dart';

/// Details of one activity: cost, description, tip, maps, reorder, remove.
class ActivityDetailsScreen extends StatelessWidget {
  final ActivityArgs args;
  const ActivityDetailsScreen({super.key, required this.args});

  @override
  Widget build(BuildContext context) {
    // Provider: rebuilds when the trip changes in Firestore
    final store = context.watch<TripStore>();

    return Scaffold(
      body: SafeArea(
        child: Builder(
          builder: (context) {
            final trip = store.findTrip(args.tripId);
            final day = (trip != null && args.dayIndex < trip.days.length)
                ? trip.days[args.dayIndex]
                : null;
            Activity? a;
            for (final x in day?.activities ?? <Activity>[]) {
              if (x.id == args.activityId) a = x;
            }
            if (trip == null || day == null || a == null) {
              return Center(
                  child: Text(t('Activity not found'),
                      style: AppTextStyles.bodyMuted));
            }
            final activity = a;
            final pos = day.activities.indexOf(activity);

            return ResponsiveBody(
              child: ListView(
                padding: AppSpacing.screenPadding,
                children: [
                  TopNav(),
                  Gap(AppSpacing.md),
                  Row(
                    children: [
                      PillChip(label: activity.displayCategory, selected: true),
                      Gap.h(AppSpacing.sm),
                      Expanded(
                        child: Text(
                          '${activity.time} · ${activity.durationLabel}',
                          style: AppTextStyles.bodyMuted,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  Gap(AppSpacing.md),
                  Text(activity.displayName, style: AppTextStyles.h1),
                  Gap(AppSpacing.md),
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg, vertical: AppSpacing.md),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.border),
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusSm),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                            child: Text(t('Estimated cost'),
                                style: AppTextStyles.bodyMuted)),
                        Text(money(activity.cost), style: AppTextStyles.h2),
                      ],
                    ),
                  ),
                  Gap(AppSpacing.lg),
                  Text(
                    activity.displayDescription.isEmpty
                        ? t('No description yet.')
                        : activity.displayDescription,
                    style: AppTextStyles.body,
                  ),
                  if (activity.displayTip.isNotEmpty) ...[
                    Gap(AppSpacing.lg),
                    InfoBox(title: t('Tip'), text: activity.displayTip),
                  ],
                  Gap(AppSpacing.lg),
                  PrimaryButton(
                    label: t('Open in Google Maps'),
                    icon: Icons.map_outlined,
                    onPressed: () async {
                      // Opens Google Maps (app or website) at this place
                      final query = Uri.encodeComponent(
                          '${activity.name}, ${trip.city}');
                      final url = Uri.parse(
                          'https://www.google.com/maps/search/?api=1&query=$query');
                      final ok = await launchUrl(url,
                          mode: LaunchMode.externalApplication);
                      if (!ok) {
                        showToast(t('Could not open Google Maps'));
                      }
                    },
                  ),
                  Gap(AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: SecondaryButton(
                          label: t('Move up'),
                          icon: Icons.arrow_upward,
                          onPressed: pos > 0
                              ? () => store.moveActivity(
                                  trip.id, args.dayIndex, activity.id, -1)
                              : null,
                        ),
                      ),
                      Gap.h(AppSpacing.md),
                      Expanded(
                        child: SecondaryButton(
                          label: t('Move down'),
                          icon: Icons.arrow_downward,
                          onPressed: pos < day.activities.length - 1
                              ? () => store.moveActivity(
                                  trip.id, args.dayIndex, activity.id, 1)
                              : null,
                        ),
                      ),
                    ],
                  ),
                  Gap(AppSpacing.md),
                  SecondaryButton(
                    label: t('Remove from day'),
                    icon: Icons.delete_outline,
                    foreground: AppColors.error,
                    borderColor: AppColors.error,
                    onPressed: () async {
                      final yes = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text(t('Remove {name}?', {'name': activity.displayName})),
                          content: Text(
                              t('It will be removed from this day.')),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: Text(t('Cancel'))),
                            TextButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: Text(t('Remove'),
                                    style:
                                        TextStyle(color: AppColors.error))),
                          ],
                        ),
                      );
                      if (yes == true && context.mounted) {
                        Navigator.pop(context);
                        store.removeActivity(
                            trip.id, args.dayIndex, activity.id);
                      }
                    },
                  ),
                  Gap(AppSpacing.xl),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
