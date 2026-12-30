import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/plan_draft.dart';
import '../../data/trip_store.dart';
import '../../models/trip.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_routes.dart';
import '../../utils/app_spacing.dart';
import '../../utils/app_text_styles.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/cards.dart';
import '../trip/itinerary_screen.dart';
import '../../widgets/app_toast.dart';
import '../../l10n/strings.dart';
import '../../widgets/common.dart';

/// Trips tab: list of saved trips as Cards. Each card can be removed.
class SavedTripsScreen extends StatelessWidget {
  const SavedTripsScreen({super.key});

  void _remove(BuildContext context, Trip trip) {
    final store = context.read<TripStore>();
    final index = store.trips.indexOf(trip);
    store.removeTrip(trip);
    showToast(t('{city} trip removed', {'city': trip.displayCity}),
        actionLabel: t('Undo'), onAction: () => store.insertTrip(index, trip));
  }

  @override
  Widget build(BuildContext context) {
    // Provider: rebuilds when trips change in Firestore
    final store = context.watch<TripStore>();

    return SafeArea(
      bottom: false,
      child: Builder(
        builder: (context) {
          final trips = store.trips;
          if (store.loading) {
            return Center(child: CircularProgressIndicator());
          }
          // Loading failed: show a message and a Try again button
          if (store.error != null && trips.isEmpty) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cloud_off_outlined,
                        size: 48, color: AppColors.error),
                    Gap(AppSpacing.md),
                    Text(t('Could not load trips.'),
                        style: AppTextStyles.h3, textAlign: TextAlign.center),
                    Gap(AppSpacing.xs),
                    Text(t('Check your internet connection.'),
                        style: AppTextStyles.bodyMuted,
                        textAlign: TextAlign.center),
                    Gap(AppSpacing.lg),
                    SizedBox(
                      width: 220,
                      child: PrimaryButton(
                          label: t('Try again'), onPressed: store.retry),
                    ),
                  ],
                ),
              ),
            );
          }
          return ResponsiveBody(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                  AppSpacing.screenH, AppSpacing.sm, AppSpacing.screenH, 110),
              children: [
                ScreenHeader(
                  title: t('Saved trips'),
                  subtitle: trips.isEmpty
                      ? t('No trips yet')
                      : t('{n} trips saved to your account', {'n': trips.length}),
                ),
                Gap(AppSpacing.lg),
                // A change could not be saved in Firestore
                if (store.saveError != null)
                  Padding(
                    padding: EdgeInsets.only(bottom: AppSpacing.md),
                    child: Text(store.saveError!,
                        style: AppTextStyles.body
                            .copyWith(color: AppColors.error)),
                  ),
                if (trips.isEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.xxxl),
                    child: Column(
                      children: [
                        Icon(Icons.luggage_outlined,
                            size: 48, color: AppColors.textMuted),
                        Gap(AppSpacing.sm),
                        Text(t('Plan a trip and it will show up here.'),
                            style: AppTextStyles.bodyMuted,
                            textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                for (final trip in trips) ...[
                  // Swipe left OR tap the trash icon to remove
                  Dismissible(
                    key: ValueKey(trip.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: EdgeInsets.only(right: AppSpacing.xl),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusMd),
                      ),
                      child: Icon(Icons.delete_outline,
                          color: AppColors.white),
                    ),
                    onDismissed: (_) => _remove(context, trip),
                    // Tapping the card "grows" it into the trip screen
                    child: OpenContainer(
                      transitionDuration: Duration(milliseconds: 450),
                      closedElevation: 0,
                      openElevation: 0,
                      closedColor: Colors.transparent,
                      openColor: AppColors.background,
                      middleColor: AppColors.background,
                      closedShape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusMd)),
                      openBuilder: (_, __) => ItineraryScreen(tripId: trip.id),
                      closedBuilder: (_, open) => TripCard(
                        trip: trip,
                        onTap: open,
                        onRemove: () => _remove(context, trip),
                      ),
                    ),
                  ),
                  Gap(AppSpacing.md),
                ],
                Gap(AppSpacing.sm),
                PrimaryButton(
                  label: t('Plan a new trip'),
                  icon: Icons.add,
                  onPressed: () {
                    context.read<PlanDraft>().startNew();
                    Navigator.pushNamed(context, AppRoutes.preferences);
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
