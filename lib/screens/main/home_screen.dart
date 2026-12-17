import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/plan_draft.dart';
import '../../data/sample_data.dart';
import '../../data/trip_store.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_routes.dart';
import '../../utils/app_spacing.dart';
import '../../utils/app_text_styles.dart';
import '../../widgets/cards.dart';
import '../../widgets/common.dart';
import '../../widgets/app_toast.dart';
import '../../l10n/strings.dart';
import 'city_search.dart';
import '../trip/itinerary_screen.dart';

/// Explore tab: search, current plan, start new plan, city ideas.
class HomeScreen extends StatelessWidget {
  final VoidCallback onOpenTrips;
  const HomeScreen({super.key, required this.onOpenTrips});

  @override
  Widget build(BuildContext context) {
    // Provider: rebuilds when trips change in Firestore
    final store = context.watch<TripStore>();
    final current = store.currentTrip;

    void startPlan([String? destination]) {
      context.read<PlanDraft>().startNew(destination: destination);
      Navigator.pushNamed(context, AppRoutes.preferences);
    }

    return SafeArea(
      bottom: false,
      child: Builder(
        builder: (context) {
          return ResponsiveBody(
            child: ListView(
              // extra bottom space so the floating nav bar doesn't cover content
              padding: EdgeInsets.fromLTRB(
                  AppSpacing.screenH, AppSpacing.sm, AppSpacing.screenH, 110),
              children: [
                // Header
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        alignment: Alignment.centerLeft,
                        fit: BoxFit.scaleDown,
                        child: Text(t('Where to?'), style: AppTextStyles.display),
                      ),
                    ),
                    Gap.h(AppSpacing.sm),
                    OutlinedButton.icon(
                      onPressed: onOpenTrips,
                      icon: Icon(Icons.bookmark_border,
                          size: 18, color: AppColors.text),
                      label: Text(t('{n} trips', {'n': store.trips.length}),
                          style: AppTextStyles.chip),
                      style: OutlinedButton.styleFrom(
                        shape: StadiumBorder(),
                        side: BorderSide(color: AppColors.border),
                      ),
                    ),
                  ],
                ),
                Gap(AppSpacing.lg),
                // Search
                // Search: shows the available cities when tapped
                CitySearch(onPick: (city) => startPlan(city.fullName)),
                Gap(AppSpacing.lg),
                // Trips are loading: thin bar
                if (store.loading)
                  Padding(
                    padding: EdgeInsets.only(bottom: AppSpacing.md),
                    child: LinearProgressIndicator(),
                  ),
                // Loading failed: message + Try again
                if (store.error != null)
                  Container(
                    margin: EdgeInsets.only(bottom: AppSpacing.md),
                    padding: EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.error),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.cloud_off_outlined, color: AppColors.error),
                        Gap.h(AppSpacing.sm),
                        Expanded(
                          child: Text(t('Could not load trips.'),
                              style: AppTextStyles.body),
                        ),
                        TextButton(
                          onPressed: store.retry,
                          child: Text(t('Try again'),
                              style: AppTextStyles.link),
                        ),
                      ],
                    ),
                  ),
                // Plan card
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.near_me_outlined,
                              size: 20, color: AppColors.text),
                          Gap.h(AppSpacing.sm),
                          Text('PathFolio', style: AppTextStyles.sectionTitle),
                        ],
                      ),
                      Gap(AppSpacing.md),
                      if (current != null) ...[
                        // Row "grows" into the trip screen when tapped
                        OpenContainer(
                          transitionDuration: Duration(milliseconds: 450),
                          closedElevation: 0,
                          openElevation: 0,
                          closedColor: Colors.transparent,
                          openColor: AppColors.background,
                          middleColor: AppColors.background,
                          closedShape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusSm)),
                          openBuilder: (_, __) =>
                              ItineraryScreen(tripId: current.id),
                          closedBuilder: (_, open) => _PlanRow(
                            icon: Icons.near_me_outlined,
                            tileColor: AppColors.accent,
                            title:
                                '${current.displayTitle} · ${tDate(current.dateRange)}',
                            subtitle: t('Continue your itinerary'),
                            onTap: open,
                          ),
                        ),
                        Divider(
                            height: AppSpacing.xl, color: AppColors.border),
                      ],
                      _PlanRow(
                        icon: Icons.add,
                        tileColor: AppColors.primarySoft,
                        title: t('Start a new plan'),
                        subtitle: t('Takes under a minute'),
                        onTap: () => startPlan(),
                      ),
                    ],
                  ),
                ),
                Gap(AppSpacing.lg),
                // Banner
                Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg, vertical: AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  ),
                  child: Text(
                    t('Saved trips work offline on your phone'),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.sectionTitle,
                  ),
                ),
                Gap(AppSpacing.xl),
                // Section title
                Row(
                  children: [
                    IconTile(icon: Icons.place_outlined),
                    Gap.h(AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t('Start somewhere new'),
                              style: AppTextStyles.bodyMuted),
                          Text(t('Discover cities'), style: AppTextStyles.h2),
                        ],
                      ),
                    ),
                  ],
                ),
                Gap(AppSpacing.md),
                // City cards (network images), scroll sideways
                SizedBox(
                  height: 150,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: SampleData.cities.length,
                    separatorBuilder: (_, __) => Gap.h(AppSpacing.md),
                    itemBuilder: (context, i) => CityCard(
                      city: SampleData.cities[i],
                      dark: i.isEven,
                      onTap: () {
                        final city = SampleData.cities[i];
                        if (city.available) {
                          startPlan(city.fullName);
                        } else {
                          showToast('${t('{city} is coming soon.', {'city': t(city.name)})} '
                              '${t('For now you can plan trips to Istanbul.')}');
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PlanRow extends StatelessWidget {
  final IconData icon;
  final Color tileColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _PlanRow({
    required this.icon,
    required this.tileColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: Row(
        children: [
          IconTile(
            icon: icon,
            background: tileColor,
            size: 52,
            // dark icon on the bright green tile, in both themes
            iconColor: tileColor == AppColors.accent ? AppColors.onAccent : null,
          ),
          Gap.h(AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: AppTextStyles.sectionTitle.copyWith(fontSize: 15),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                Text(subtitle, style: AppTextStyles.bodyMuted),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: AppColors.textMuted),
        ],
      ),
    );
  }
}
