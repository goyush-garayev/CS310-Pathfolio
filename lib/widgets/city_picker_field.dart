import 'package:flutter/material.dart';
import '../data/sample_data.dart';
import '../l10n/strings.dart';
import '../models/city.dart';
import '../utils/app_colors.dart';
import '../utils/app_spacing.dart';
import '../utils/app_text_styles.dart';
import 'common.dart';

/// Form field for choosing a city (Trip details -> Destination).
/// When tapped, the available cities show under it (only Istanbul for now).
/// Typing filters the list. The chosen city is sent with [onChanged].
class CityPickerField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final City? selected;
  final ValueChanged<City?> onChanged;

  const CityPickerField({
    super.key,
    required this.label,
    required this.controller,
    required this.selected,
    required this.onChanged,
  });

  /// Text shown in the field for a city, in the app language.
  static String textFor(City c) => '${t(c.name)}, ${t(c.country)}';

  @override
  State<CityPickerField> createState() => _CityPickerFieldState();
}

class _CityPickerFieldState extends State<CityPickerField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
    widget.controller.addListener(_onText);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onText);
    _focus.dispose();
    super.dispose();
  }

  void _onText() {
    // If the user changes the text, the old choice is no longer valid
    final c = widget.selected;
    if (c != null && widget.controller.text != CityPickerField.textFor(c)) {
      widget.onChanged(null);
    }
    setState(() {});
  }

  List<City> get _matches {
    final q = widget.controller.text.trim().toLowerCase();
    if (widget.selected != null) return SampleData.availableCities;
    return SampleData.availableCities
        .where((c) =>
            q.isEmpty ||
            c.name.toLowerCase().contains(q) ||
            t(c.name).toLowerCase().contains(q) ||
            c.country.toLowerCase().contains(q) ||
            t(c.country).toLowerCase().contains(q))
        .toList();
  }

  void _pick(City c) {
    widget.controller.text = CityPickerField.textFor(c);
    widget.onChanged(c);
    _focus.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final open = _focus.hasFocus;
    final matches = _matches;

    return TextFieldTapRegion(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.label, style: AppTextStyles.label),
          Gap(AppSpacing.sm - 2),
          TextFormField(
            controller: widget.controller,
            focusNode: _focus,
            style: AppTextStyles.body,
            onTapOutside: (_) => _focus.unfocus(),
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (_) {
              if (widget.controller.text.trim().isEmpty) {
                return t('{field} is required', {'field': widget.label});
              }
              if (widget.selected == null) {
                return t('Only Istanbul is available for now');
              }
              return null;
            },
            decoration: InputDecoration(
              hintText: t('Tap to choose a city'),
              prefixIcon: Icon(Icons.place_outlined, color: AppColors.textMuted),
              suffixIcon: Icon(
                  open ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                  color: AppColors.textMuted),
            ),
          ),
          // List of available cities under the field
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            child: !open
                ? SizedBox(width: double.infinity)
                : Padding(
                    padding: EdgeInsets.only(top: AppSpacing.sm),
                    child: SurfaceCard(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: EdgeInsets.fromLTRB(AppSpacing.lg,
                                AppSpacing.xs, AppSpacing.lg, AppSpacing.xs),
                            child: Text(t('Available cities'),
                                style: AppTextStyles.small),
                          ),
                          for (final c in matches)
                            ListTile(
                              leading:
                                  IconTile(icon: Icons.place_outlined, size: 36),
                              title: Text(t(c.name), style: AppTextStyles.h3),
                              subtitle: Text(t(c.country),
                                  style: AppTextStyles.bodyMuted),
                              trailing: widget.selected == c
                                  ? Icon(Icons.check_circle,
                                      color: AppColors.success)
                                  : null,
                              onTap: () => _pick(c),
                            ),
                          if (matches.isEmpty)
                            Padding(
                              padding: EdgeInsets.all(AppSpacing.lg),
                              child: Text(
                                '${t('"{city}" is not available yet.', {'city': widget.controller.text.trim()})} '
                                '${t('For now you can plan trips to Istanbul.')}',
                                style: AppTextStyles.bodyMuted,
                              ),
                            ),
                          Padding(
                            padding: EdgeInsets.fromLTRB(AppSpacing.lg,
                                AppSpacing.xs, AppSpacing.lg, AppSpacing.sm),
                            child: Text(t('More cities are coming soon.'),
                                style: AppTextStyles.small),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
