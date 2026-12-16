import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/plan_draft.dart';
import '../../data/settings_store.dart';
import '../../data/trip_store.dart';
import '../../services/gemini_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_routes.dart';
import '../../utils/app_spacing.dart';
import '../../utils/app_text_styles.dart';
import '../../widgets/app_buttons.dart';
import '../../l10n/strings.dart';
import '../../widgets/common.dart';

/// Loading screen while Gemini makes the plan.
/// When the plan is ready it is saved to Firestore and the Itinerary opens.
class GeneratingScreen extends StatefulWidget {
  const GeneratingScreen({super.key});

  @override
  State<GeneratingScreen> createState() => _GeneratingScreenState();
}

class _GeneratingScreenState extends State<GeneratingScreen> {
  static const _steps = [
    'Reading your preferences',
    'Finding places',
    'Building your days',
    'Estimating costs',
  ];

  // Shown one by one while waiting, so the wait feels shorter
  static const _facts = [
    'Istanbul sits on two continents: Europe and Asia.',
    'Hagia Sophia was built in the year 537.',
    'The Grand Bazaar has around 4,000 shops.',
    'Istanbul was called Byzantium, and later Constantinople.',
    'The Galata Tower was finished in 1348.',
    'The Bosphorus is about 30 km long and joins the Black Sea to the Sea of Marmara.',
    'Tip: Get an Istanbulkart. It works on the metro, trams, buses and ferries.',
    'Tip: Ferries are one of the cheapest ways to see the city from the water.',
    'Tip: In mosques, cover shoulders and knees. Women also cover their hair.',
    'Turkish tea is served in small tulip-shaped glasses.',
  ];
  int _fact = 0;
  Timer? _factTimer;

  int _done = 0;
  Timer? _timer;
  String? _error;
  bool _cancelled = false;
  String _city = 'Istanbul';

  @override
  void initState() {
    super.initState();
    _fact = DateTime.now().second % _facts.length; // start at a random fact
    _factTimer = Timer.periodic(Duration(seconds: 4), (_) {
      if (mounted) setState(() => _fact = (_fact + 1) % _facts.length);
    });
    _start();
  }

  Future<void> _start() async {
    setState(() {
      _error = null;
      _done = 0;
    });

    // Steps move slowly while we wait. The last step waits for Gemini.
    _timer?.cancel();
    // First steps move every 2.5 s. The last step stays "in progress"
    // (spinner) until Gemini answers.
    _timer = Timer.periodic(Duration(milliseconds: 2500), (timer) {
      if (!mounted) return;
      if (_done < _steps.length - 1) setState(() => _done++);
    });

    final request = context.read<PlanDraft>().request;
    _city = request?.destination.split(',').first.trim() ?? 'Istanbul';
    final store = context.read<TripStore>();
    final gemini = context.read<GeminiService>();
    final language = context.read<SettingsStore>().language;

    if (request == null) {
      setState(() => _error = t('Trip details are missing. Go back and fill them in.'));
      _timer?.cancel();
      return;
    }

    try {
      final trip =
          await gemini.generateTrip(request,
              tripId: store.newTripId(), language: language);
      if (!mounted || _cancelled) return;
      _timer?.cancel();
      // Plan is ready: tick the remaining steps one by one (quickly)
      while (_done < _steps.length) {
        setState(() => _done++);
        await Future.delayed(Duration(milliseconds: 250));
        if (!mounted || _cancelled) return;
      }
      await store.addTrip(trip); // saves to Firestore
      if (!mounted || _cancelled) return;
      Navigator.pushReplacementNamed(context, AppRoutes.itinerary,
          arguments: trip.id);
    } catch (e) {
      if (!mounted || _cancelled) return;
      _timer?.cancel();
      setState(() =>
          _error = e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  void dispose() {
    _cancelled = true;
    _timer?.cancel();
    _factTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      body: SafeArea(
        child: ResponsiveBody(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(AppSpacing.screenH),
              child: _error != null ? _errorView() : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 120,
                    height: 120,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CircularProgressIndicator(
                          value: _done >= _steps.length ? 1.0 : null, // spins while waiting
                          strokeWidth: 8,
                          color: AppColors.accent,
                          backgroundColor: AppColors.primarySoft,
                        ),
                        Center(
                          child: Icon(Icons.near_me_outlined,
                              size: 40, color: AppColors.primary),
                        ),
                      ],
                    ),
                  ),
                  Gap(AppSpacing.xxl),
                  Text(t('Building your {city} trip', {'city': t(_city)}),
                      style: AppTextStyles.h2, textAlign: TextAlign.center),
                  Gap(AppSpacing.sm),
                  Text(
                    t('Gemini is choosing places, arranging days and estimating costs. This takes a few seconds.'),
                    style: AppTextStyles.bodyMuted,
                    textAlign: TextAlign.center,
                  ),
                  Gap(AppSpacing.xxl),
                  for (var i = 0; i < _steps.length; i++)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          // done = green check, current = spinner, later = circle
                          SizedBox(
                            width: 22,
                            height: 22,
                            child: AnimatedSwitcher(
                              duration: Duration(milliseconds: 200),
                              child: i < _done
                                  ? Icon(Icons.check_circle,
                                      key: ValueKey('done$i'),
                                      color: AppColors.success,
                                      size: 22)
                                  : i == _done
                                      ? Padding(
                                          key: ValueKey('now$i'),
                                          padding: EdgeInsets.all(3),
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2.5,
                                              color: AppColors.success),
                                        )
                                      : Icon(Icons.radio_button_unchecked,
                                          key: ValueKey('wait$i'),
                                          color: AppColors.border,
                                          size: 22),
                            ),
                          ),
                          Gap.h(AppSpacing.md),
                          Expanded(
                            child: Text(
                              t(_steps[i]),
                              style: AppTextStyles.body.copyWith(
                                color: i <= _done
                                    ? AppColors.text
                                    : AppColors.textMuted,
                                fontWeight: i == _done
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Gap(AppSpacing.lg),
                  // "Did you know?" box with a new fact every 4 seconds
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.lightbulb_outline,
                                size: 18, color: AppColors.text),
                            Gap.h(AppSpacing.sm),
                            Text(t('Did you know?'),
                                style: AppTextStyles.sectionTitle),
                          ],
                        ),
                        Gap(AppSpacing.sm),
                        AnimatedSwitcher(
                          duration: Duration(milliseconds: 400),
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: SlideTransition(
                              position: Tween(
                                      begin: Offset(0, 0.15), end: Offset.zero)
                                  .animate(anim),
                              child: child,
                            ),
                          ),
                          child: SizedBox(
                            key: ValueKey(_fact),
                            width: double.infinity,
                            height: 64, // same height for every fact, no jumping
                            child: Text(t(_facts[_fact]),
                                style: AppTextStyles.body),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Gap(AppSpacing.md),
                  Text(t('Needs internet'), style: AppTextStyles.small),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: SecondaryButton(
          label: t('Cancel'),
          onPressed: () {
            _cancelled = true;
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  Widget _errorView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.cloud_off_outlined, size: 56, color: AppColors.error),
        Gap(AppSpacing.lg),
        Text(t('Could not make the plan'),
            style: AppTextStyles.h2, textAlign: TextAlign.center),
        Gap(AppSpacing.sm),
        Text(_error!,
            style: AppTextStyles.bodyMuted, textAlign: TextAlign.center),
        Gap(AppSpacing.xl),
        PrimaryButton(label: t('Try again'), onPressed: _start),
      ],
    );
  }
}
