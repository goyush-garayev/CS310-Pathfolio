import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/settings_store.dart';
import '../../services/gemini_service.dart';
import '../../services/weather_service.dart';
import '../../data/trip_store.dart';
import '../../models/activity.dart';
import '../../models/trip.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_routes.dart';
import '../../utils/app_spacing.dart';
import '../../utils/app_text_styles.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/cards.dart';
import '../../widgets/common.dart';
import '../../widgets/pill_chip.dart';
import '../../widgets/pill_nav_bar.dart';
import '../../widgets/app_toast.dart';
import '../../l10n/strings.dart';
import '../../utils/validators.dart';
import 'trip_args.dart';

/// Day-by-day plan of a trip. Activities are Cards and can be removed.
class ItineraryScreen extends StatefulWidget {
  final String? tripId;
  const ItineraryScreen({super.key, this.tripId});

  @override
  State<ItineraryScreen> createState() => _ItineraryScreenState();
}

class _ItineraryScreenState extends State<ItineraryScreen> {
  int _day = 0;
  bool _regenerating = false;
  String? _translatingTo; // language code being translated right now
  final Set<String> _failed = {}; // don't retry forever after an error

  /// If the trip isn't in the app language yet, Gemini translates it once.
  /// The result is saved in Firestore, so it is only done one time.
  Future<void> _translateIfNeeded(Trip trip) async {
    final code = L10n.code;
    if (_translatingTo != null || _failed.contains('${trip.id}-$code')) return;
    if (!trip.needsTranslation(code)) return;
    setState(() => _translatingTo = code);
    final store = context.read<TripStore>();
    try {
      final result =
          await context.read<GeminiService>().translateTrip(trip, code);
      await store.applyTranslation(
          trip.id, code, result.city, result.activities);
    } catch (_) {
      _failed.add('${trip.id}-$code');
      showToast(t('Could not translate this trip. Showing the original text.'));
    }
    if (mounted) setState(() => _translatingTo = null);
  }

  TripStore get _store => context.read<TripStore>();

  void _removeActivity(Trip trip, int dayIndex, Activity a) {
    final index =
        trip.days[dayIndex].activities.indexWhere((x) => x.id == a.id);
    final store = _store; // keep it, the Undo button may be pressed later
    store.removeActivity(trip.id, dayIndex, a.id);
    showToast(t('{name} removed', {'name': a.displayName}),
        actionLabel: t('Undo'),
        onAction: () => store.insertActivity(trip.id, dayIndex, index, a));
  }

  /// Asks Gemini for a new plan for this day.
  Future<void> _regenerateDay(Trip trip, int dayIndex) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('Regenerate Day {n}?', {'n': dayIndex + 1})),
        content: Text(
            t('All activities of this day will be replaced with new ones.')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t('Cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t('Regenerate'))),
        ],
      ),
    );
    if (yes != true || !mounted) return;

    final store = _store;
    setState(() => _regenerating = true);
    try {
      final acts =
          await context.read<GeminiService>().regenerateDay(trip, dayIndex,
              language: context.read<SettingsStore>().language);
      await store.replaceDay(trip.id, dayIndex, acts);
      showToast(t('Day {n} has a new plan', {'n': dayIndex + 1}));
    } catch (e) {
      showToast(e.toString().replaceFirst('Exception: ', ''));
    }
    if (mounted) setState(() => _regenerating = false);
  }

  /// Dialog to give the trip a new name (saved in Firestore).
  Future<void> _renameTrip(Trip trip) async {
    final controller = TextEditingController(text: trip.displayTitle);
    final formKey = GlobalKey<FormState>();
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('Rename trip')),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            validator: Validators.tripName,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            decoration: InputDecoration(hintText: t('Trip name')),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(t('Cancel'))),
          TextButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                Navigator.pop(ctx, controller.text);
              },
              child: Text(t('Save'))),
        ],
      ),
    );
    if (newName == null || newName.trim().isEmpty || !mounted) return;
    // Don't wait for Firestore: without internet it answers much later
    context.read<TripStore>().renameTrip(trip.id, newName);
    showToast(t('Trip renamed'));
  }

  void _onNavTap(int i) {
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.main, (_) => false,
        arguments: i);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: Builder(
          builder: (context) {
            // Provider: rebuilds when this trip changes in Firestore
            final store = context.watch<TripStore>();
            final trip = widget.tripId == null
                ? store.currentTrip
                : store.findTrip(widget.tripId!);
            // Still loading trips from Firestore
            if (trip == null && store.loading) {
              return Center(child: CircularProgressIndicator());
            }
            // Loading failed
            if (trip == null && store.error != null) {
              return Center(
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.cloud_off_outlined,
                          size: 48, color: AppColors.error),
                      Gap(AppSpacing.md),
                      Text(t('Could not load this trip.'),
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodyMuted),
                    ],
                  ),
                ),
              );
            }
            if (trip == null || trip.days.isEmpty) {
              return Center(
                child: Text(t('This trip was removed.'),
                    style: AppTextStyles.bodyMuted),
              );
            }
            final dayIndex = _day.clamp(0, trip.days.length - 1);
            // Start translating after this frame (not during build)
            if (trip.needsTranslation(L10n.code) && _translatingTo == null) {
              WidgetsBinding.instance
                  .addPostFrameCallback((_) => _translateIfNeeded(trip));
            }
            final day = trip.days[dayIndex];

            return ResponsiveBody(
              child: ListView(
                padding: EdgeInsets.fromLTRB(AppSpacing.screenH,
                    AppSpacing.sm, AppSpacing.screenH, 110),
                children: [
                  if (Navigator.canPop(context)) TopNav(),
                  // Header
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(trip.displayTitle,
                                style: AppTextStyles.h1,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                            Text(
                              '${tDate(trip.dateRange)} · ${t('{n} days', {'n': trip.dayCount})} · ${t('{pace} pace', {'pace': t(trip.pace)})}',
                              style: AppTextStyles.bodyMuted,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: t('Rename trip'),
                        icon: Icon(Icons.edit_outlined,
                            color: AppColors.textMuted),
                        onPressed: () => _renameTrip(trip),
                      ),
                      PillChip(label: t('Saved'), selected: true),
                    ],
                  ),
                  Gap(AppSpacing.md),
                  // Weather strip
                  _WeatherStrip(key: ValueKey(trip.id), trip: trip),
                  if (_translatingTo != null)
                    Padding(
                      padding: EdgeInsets.only(bottom: AppSpacing.md),
                      child: Row(
                        children: [
                          SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2)),
                          Gap.h(AppSpacing.sm),
                          Text(t('Translating this trip...'),
                              style: AppTextStyles.bodyMuted),
                        ],
                      ),
                    ),
                  // Day tabs
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (var i = 0; i < trip.days.length; i++)
                        PillChip(
                          label: t('Day {n}', {'n': i + 1}),
                          selected: i == dayIndex,
                          onTap: () => setState(() => _day = i),
                        ),
                    ],
                  ),
                  Gap(AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: Text('${t('Day {n}', {'n': dayIndex + 1})} · ${tDate(day.label)}',
                            style: AppTextStyles.h3,
                            overflow: TextOverflow.ellipsis),
                      ),
                      _regenerating
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child:
                                  CircularProgressIndicator(strokeWidth: 2))
                          : GestureDetector(
                              onTap: () => _regenerateDay(trip, dayIndex),
                              child: Text(t('Regenerate day'),
                                  style: AppTextStyles.link),
                            ),
                    ],
                  ),
                  Gap(AppSpacing.md),
                  if (day.activities.isEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                      child: Text(t('No activities for this day yet.'),
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodyMuted),
                    ),
                  // Activity cards (list of model objects)
                  for (final a in day.activities) ...[
                    ActivityCard(
                      key: ValueKey(a.id),
                      activity: a,
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.activityDetails,
                        arguments: ActivityArgs(
                            tripId: trip.id,
                            dayIndex: dayIndex,
                            activityId: a.id),
                      ),
                      onRemove: () => _removeActivity(trip, dayIndex, a),
                    ),
                    Gap(AppSpacing.md),
                  ],
                  // Totals
                  Container(
                    padding: EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _Total(
                              label: t('Day {n} total', {'n': dayIndex + 1}),
                              value: money(day.total)),
                        ),
                        Expanded(
                          child: _Total(
                            label: t('Trip total (estimate)'),
                            value: money(trip.totalCost),
                            end: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Gap(AppSpacing.md),
                  SecondaryButton(
                    label: t('Add activity'),
                    icon: Icons.add,
                    onPressed: () => Navigator.pushNamed(
                      context,
                      AppRoutes.addActivity,
                      arguments:
                          ActivityArgs(tripId: trip.id, dayIndex: dayIndex),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: PillNavBar(currentIndex: 1, onTap: _onNavTap),
    );
  }
}

/// Row of weather boxes. Uses saved weather, or loads the real forecast.
class _WeatherStrip extends StatefulWidget {
  final Trip trip;
  const _WeatherStrip({super.key, required this.trip});

  @override
  State<_WeatherStrip> createState() => _WeatherStripState();
}

class _WeatherStripState extends State<_WeatherStrip> {
  late final Future<List<DayWeather>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.trip.weather.isNotEmpty
        ? Future.value(widget.trip.weather)
        : context.read<WeatherService>().forTrip(widget.trip);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<DayWeather>>(
      future: _future,
      builder: (context, snap) {
        final list = snap.data ?? <DayWeather>[];
        if (list.isEmpty) return SizedBox.shrink();
        return Padding(
          padding: EdgeInsets.only(bottom: AppSpacing.md),
          child: SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: list.length,
              separatorBuilder: (_, __) => Gap.h(AppSpacing.sm),
              itemBuilder: (_, i) =>
                  SizedBox(width: 96, child: _WeatherBox(w: list[i])),
            ),
          ),
        );
      },
    );
  }
}

class _WeatherBox extends StatelessWidget {
  final DayWeather w;
  const _WeatherBox({required this.w});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
          vertical: AppSpacing.sm, horizontal: AppSpacing.xs),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      // No shrinking: long words (e.g. Russian) wrap to a 2nd line instead
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(t(w.day), style: AppTextStyles.small),
          Text('${w.tempC}°', style: AppTextStyles.h3),
          Text(
            t(w.condition),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.small.copyWith(fontSize: 11.5, height: 1.15),
          ),
        ],
      ),
    );
  }
}

class _Total extends StatelessWidget {
  final String label;
  final String value;
  final bool end;
  const _Total({required this.label, required this.value, this.end = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.small, overflow: TextOverflow.ellipsis),
        Text(value, style: AppTextStyles.h2),
      ],
    );
  }
}
