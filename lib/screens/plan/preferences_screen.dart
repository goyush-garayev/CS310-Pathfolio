import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/plan_draft.dart';
import '../../data/sample_data.dart';
import '../../utils/app_routes.dart';
import '../../utils/app_spacing.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/common.dart';
import '../../l10n/strings.dart';
import '../../widgets/pill_chip.dart';

/// Step 1 of planning: pick what you like from chip groups.
class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({super.key});

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  // A few chips start selected, like in the design
  final Set<String> _selected = {
    'History',
    'Art & museums',
    'Local cuisine',
    'Street food',
    'Markets',
    'Old town',
    'Viewpoints',
  };

  @override
  void initState() {
    super.initState();
    // If the user planned before, start with their last choices
    final saved = context.read<PlanDraft>().preferences;
    if (saved.isNotEmpty) {
      _selected
        ..clear()
        ..addAll(saved);
    }
  }

  void _toggle(String item) {
    setState(() {
      _selected.contains(item) ? _selected.remove(item) : _selected.add(item);
    });
  }

  @override
  Widget build(BuildContext context) {
    const groups = SampleData.preferenceGroups;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ResponsiveBody(
          child: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              TopNav(step: t('Step 1 of 2')),
              Gap(AppSpacing.md),
              ScreenHeader(
                title: t('What do you enjoy?'),
                subtitle:
                    t('Pick as many as you like. We use these to build your plan.'),
              ),
              Gap(AppSpacing.lg),
              for (final entry in groups.entries) ...[
                ChipGroup(
                  title: entry.key,
                  options: entry.value,
                  selected: _selected,
                  onToggle: _toggle,
                ),
                Gap(AppSpacing.lg),
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: PrimaryButton(
          label: _selected.isEmpty
              ? t('Pick at least one')
              : t('Continue ({n} selected)', {'n': _selected.length}),
          onPressed: _selected.isEmpty
              ? null
              : () {
                  context.read<PlanDraft>().setPreferences(_selected);
                  Navigator.pushNamed(context, AppRoutes.tripDetails);
                },
        ),
      ),
    );
  }
}
