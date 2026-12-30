import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/sample_data.dart';
import '../../data/trip_store.dart';
import '../../models/activity.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_spacing.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/currency.dart';
import '../../utils/validators.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/cards.dart';
import '../../widgets/common.dart';
import '../../widgets/pill_chip.dart';
import '../../widgets/app_toast.dart';
import '../../l10n/strings.dart';
import 'trip_args.dart';

/// FORM: add a new activity to a day.
/// - 5 fields with inline validation errors
/// - confirmation dialog after a valid submit
class AddActivityScreen extends StatefulWidget {
  final ActivityArgs args;
  const AddActivityScreen({super.key, required this.args});

  @override
  State<AddActivityScreen> createState() => _AddActivityScreenState();
}

class _AddActivityScreenState extends State<AddActivityScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _place = TextEditingController();
  final _time = TextEditingController();
  final _cost = TextEditingController();
  final _duration = TextEditingController(text: '1');
  String _category = 'Food';

  @override
  void dispose() {
    _name.dispose();
    _place.dispose();
    _time.dispose();
    _cost.dispose();
    _duration.dispose();
    super.dispose();
  }

  /// Opens a clock to choose the time. Some phone keyboards have no ":" key,
  /// so typing 14:30 was not possible there.
  Future<void> _pickTime() async {
    FocusScope.of(context).unfocus();
    final old = _time.text.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: old.length == 2
          ? TimeOfDay(hour: int.parse(old[0]), minute: int.parse(old[1]))
          : const TimeOfDay(hour: 12, minute: 0),
      // Always 24 hours, like the rest of the app
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    final h = picked.hour.toString().padLeft(2, '0');
    final m = picked.minute.toString().padLeft(2, '0');
    _time.text = '$h:$m';
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    // Shows the inline errors if something is wrong
    if (!_formKey.currentState!.validate()) return;

    final activity = Activity(
      id: 'u${DateTime.now().microsecondsSinceEpoch}',
      name: _name.text.trim(),
      category: _category,
      time: _time.text.trim(),
      durationHours: double.parse(_duration.text.trim()),
      // typed in the chosen currency, saved in USD
      cost: Currency.toUsd(double.parse(_cost.text.trim())),
      lang: L10n.code, // the user typed it in the app language
      description: _place.text.trim().isEmpty
          ? ''
          : t('Location: {place}', {'place': _place.text.trim()}),
    );

    // Confirmation dialog after valid submission
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('Add this activity?'), style: AppTextStyles.h2),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _summary(t('Name'), activity.name),
            _summary(t('Category'), t(activity.category)),
            _summary(t('Time'), activity.time),
            _summary(t('Duration'), activity.durationLabel),
            _summary(t('Cost'), money(activity.cost)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t('Edit')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t('Add')),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    // Saves to Firestore through the TripStore (Provider)
    await context
        .read<TripStore>()
        .addActivity(widget.args.tripId, widget.args.dayIndex, activity);
    if (!mounted) return;
    showToast(t('{name} added to Day {n}',
        {'name': activity.name, 'n': widget.args.dayIndex + 1}));
    Navigator.pop(context);
  }

  Widget _summary(String k, String v) => Padding(
        padding: EdgeInsets.symmetric(vertical: 2),
        child: Text.rich(TextSpan(children: [
          TextSpan(text: '$k: ', style: AppTextStyles.bodyMuted),
          TextSpan(text: v, style: AppTextStyles.sectionTitle),
        ])),
      );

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
                TopNav(),
                Gap(AppSpacing.md),
                ScreenHeader(
                  title: t('Add activity'),
                  subtitle: t('Day {n} of your trip', {'n': widget.args.dayIndex + 1}),
                ),
                Gap(AppSpacing.lg),
                AppTextField(
                  label: t('Activity name'),
                  hint: t('e.g. Basilica Cistern'),
                  controller: _name,
                  validator: Validators.name,
                  textInputAction: TextInputAction.next,
                ),
                Gap(AppSpacing.lg),
                AppTextField(
                  label: t('Place / address (optional)'),
                  hint: t('e.g. Sultanahmet, Fatih'),
                  controller: _place,
                  textInputAction: TextInputAction.next,
                ),
                Gap(AppSpacing.lg),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: t('Start time'),
                        hint: '14:30',
                        controller: _time,
                        validator: Validators.time,
                        readOnly: true,
                        onTap: _pickTime,
                      ),
                    ),
                    Gap.h(AppSpacing.md),
                    Expanded(
                      child: AppTextField(
                        label: '${t('Cost')} (${Currency.code})',
                        hint: '20',
                        controller: _cost,
                        validator: Validators.cost,
                        keyboardType: TextInputType.numberWithOptions(
                            decimal: true),
                        textInputAction: TextInputAction.next,
                      ),
                    ),
                  ],
                ),
                Gap(AppSpacing.lg),
                AppTextField(
                  label: t('Duration (hours)'),
                  hint: '1.5',
                  controller: _duration,
                  validator: Validators.duration,
                  keyboardType:
                      TextInputType.numberWithOptions(decimal: true),
                ),
                Gap(AppSpacing.lg),
                ChipGroup(
                  title: t('Category'),
                  options: SampleData.activityCategories,
                  selected: {_category},
                  onToggle: (c) => setState(() => _category = c),
                ),
                Gap(AppSpacing.xl),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: PrimaryButton(label: t('Save activity'), onPressed: _submit),
      ),
    );
  }
}
