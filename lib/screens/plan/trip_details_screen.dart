import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/plan_draft.dart';
import '../../data/sample_data.dart';
import '../../models/city.dart';
import '../../models/plan_request.dart';
import '../../utils/currency.dart';
import '../../utils/app_routes.dart';
import '../../utils/app_spacing.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/validators.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/city_picker_field.dart';
import '../../widgets/common.dart';
import '../../widgets/pill_chip.dart';
import '../../widgets/app_toast.dart';
import '../../l10n/strings.dart';
import '../../widgets/segmented_selector.dart';

/// Step 2 of planning: destination, dates, pace, budget, filters, landmarks.
class TripDetailsScreen extends StatefulWidget {
  const TripDetailsScreen({super.key});

  @override
  State<TripDetailsScreen> createState() => _TripDetailsScreenState();
}

class _TripDetailsScreenState extends State<TripDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _destination = TextEditingController();
  City? _city; // chosen destination
  final _start = TextEditingController();
  final _end = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;

  String _pace = 'Balanced';
  String _budget = 'Mid-range';
  double _maxPrice = 40;
  double _maxDistance = 5;
  final Set<String> _landmarks = {};
  final _landmarkInput = TextEditingController();

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  String _fmt(DateTime d) => '${d.day} ${t(_months[d.month - 1])} ${d.year}';

  @override
  void initState() {
    super.initState();
    // City from Home search / city card, if there is one
    final suggested = context.read<PlanDraft>().suggestedDestination;
    for (final c in SampleData.availableCities) {
      if (c.fullName == suggested) {
        _city = c;
        _destination.text = CityPickerField.textFor(c);
      }
    }
  }

  @override
  void dispose() {
    _destination.dispose();
    _start.dispose();
    _end.dispose();
    _landmarkInput.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final first = isStart ? now : (_startDate ?? now);
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(first.year, first.month, first.day),
      lastDate: DateTime(now.year + 2),
      initialDate: isStart ? (_startDate ?? now) : (_endDate ?? first),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
        _start.text = _fmt(picked);
        if (_endDate != null && _endDate!.isBefore(picked)) {
          _endDate = null;
          _end.clear();
        }
      } else {
        _endDate = picked;
        _end.text = _fmt(picked);
      }
    });
  }

  void _addLandmark() {
    final text = _landmarkInput.text.trim();
    if (text.isEmpty) return;
    setState(() => _landmarks.add(text));
    _landmarkInput.clear();
  }

  void _generate() {
    if (!_formKey.currentState!.validate()) return;
    final days = _endDate!.difference(_startDate!).inDays + 1;
    if (days > 10) {
      showToast(t('Trips can be at most 10 days for now.'));
      return;
    }
    final draft = context.read<PlanDraft>();
    draft.setRequest(PlanRequest(
      preferences: draft.preferences,
      destination: _city!.fullName, // English, e.g. "Istanbul, Türkiye"
      startDate: _startDate!,
      endDate: _endDate!,
      pace: _pace,
      budget: _budget,
      maxPricePerActivity: _maxPrice,
      maxDistanceKm: _maxDistance,
      landmarks: {..._landmarks},
    ));
    Navigator.pushNamed(context, AppRoutes.generating);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ResponsiveBody(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: AppSpacing.screenPadding,
              children: [
                TopNav(step: t('Step 2 of 2')),
                Gap(AppSpacing.md),
                ScreenHeader(title: t('Trip details')),
                Gap(AppSpacing.lg),
                // Tap -> list of available cities (only Istanbul for now)
                CityPickerField(
                  label: t('Destination'),
                  controller: _destination,
                  selected: _city,
                  onChanged: (c) => setState(() => _city = c),
                ),
                Gap(AppSpacing.lg),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: t('Start'),
                        hint: t('Pick date'),
                        controller: _start,
                        readOnly: true,
                        onTap: () => _pickDate(isStart: true),
                        validator: (v) => Validators.required(v, t('Start')),
                      ),
                    ),
                    Gap.h(AppSpacing.md),
                    Expanded(
                      child: AppTextField(
                        label: t('End'),
                        hint: t('Pick date'),
                        controller: _end,
                        readOnly: true,
                        onTap: () => _pickDate(isStart: false),
                        validator: (v) => Validators.required(v, t('End')),
                      ),
                    ),
                  ],
                ),
                Gap(AppSpacing.lg),
                SegmentedSelector(
                  label: t('Pace'),
                  options: ['Relaxed', 'Balanced', 'Packed'],
                  value: _pace,
                  onChanged: (v) => setState(() => _pace = v),
                ),
                Gap(AppSpacing.lg),
                SegmentedSelector(
                  label: '${t('Budget range')} · ${Currency.code}',
                  options: ['Budget', 'Mid-range', 'Luxury'],
                  value: _budget,
                  onChanged: (v) => setState(() => _budget = v),
                ),
                Gap(AppSpacing.lg),
                _SliderRow(
                  label: t('Max price per activity'),
                  valueLabel: Currency.format(_maxPrice.roundToDouble()),
                  value: _maxPrice,
                  min: 0,
                  max: 100,
                  onChanged: (v) => setState(() => _maxPrice = v),
                ),
                _SliderRow(
                  label: t('Max distance between stops'),
                  valueLabel: t('{n} km', {'n': _maxDistance.round()}),
                  value: _maxDistance,
                  min: 1,
                  max: 20,
                  onChanged: (v) => setState(() => _maxDistance = v),
                ),
                Gap(AppSpacing.sm),
                // Landmarks: type a name and press +. Tap a chip to remove it.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: t('Landmarks to include (optional)'),
                        hint: t('e.g. Galata Tower'),
                        controller: _landmarkInput,
                        textInputAction: TextInputAction.done,
                      ),
                    ),
                    Gap.h(AppSpacing.sm),
                    IconButton.filled(
                      onPressed: _addLandmark,
                      icon: Icon(Icons.add),
                    ),
                  ],
                ),
                if (_landmarks.isNotEmpty) ...[
                  Gap(AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final l in _landmarks)
                        PillChip(
                          label: '$l  ✕',
                          selected: true,
                          onTap: () => setState(() => _landmarks.remove(l)),
                        ),
                    ],
                  ),
                ],
                Gap(AppSpacing.xl),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: PrimaryButton(label: t('Generate plan'), onPressed: _generate),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  const _SliderRow({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label,
                  style: AppTextStyles.chip,
                  overflow: TextOverflow.ellipsis),
            ),
            Text(valueLabel, style: AppTextStyles.sectionTitle),
          ],
        ),
        Slider(value: value, min: min, max: max, onChanged: onChanged),
      ],
    );
  }
}
