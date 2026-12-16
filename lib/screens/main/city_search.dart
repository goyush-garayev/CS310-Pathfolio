import 'package:flutter/material.dart';
import '../../data/sample_data.dart';
import '../../models/city.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_spacing.dart';
import '../../utils/app_text_styles.dart';
import '../../l10n/strings.dart';
import '../../widgets/common.dart';

/// Search bar on Home.
/// When tapped, a small list of available cities opens under it
/// (only Istanbul in the first version). Typing filters the list.
class CitySearch extends StatefulWidget {
  final ValueChanged<City> onPick;
  const CitySearch({super.key, required this.onPick});

  @override
  State<CitySearch> createState() => _CitySearchState();
}

class _CitySearchState extends State<CitySearch> {
  final _text = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {})); // open / close the list
    _text.addListener(() => setState(() {})); // filter while typing
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  List<City> get _matches {
    final q = _text.text.trim().toLowerCase();
    return SampleData.availableCities
        .where((c) =>
            q.isEmpty ||
            c.name.toLowerCase().contains(q) ||
            c.country.toLowerCase().contains(q))
        .toList();
  }

  void _pick(City city) {
    _text.clear();
    _focus.unfocus();
    widget.onPick(city);
  }

  @override
  Widget build(BuildContext context) {
    final open = _focus.hasFocus;
    final matches = _matches;

    // TextFieldTapRegion: taps on the list don't count as "outside",
    // so the list doesn't close before the tap on a city works.
    return TextFieldTapRegion(
      child: Column(
        children: [
          Stack(
            alignment: Alignment.centerLeft,
            children: [
              TextField(
                controller: _text,
                focusNode: _focus,
                style: AppTextStyles.body,
                textInputAction: TextInputAction.search,
                onTapOutside: (_) => _focus.unfocus(),
                onSubmitted: (_) {
                  if (matches.isNotEmpty) _pick(matches.first);
                },
                decoration: InputDecoration(
                  // Our own placeholder below (no hintText), so the
                  // text is never drawn twice
                  prefixIcon: Icon(Icons.search, color: AppColors.text),
                  suffixIcon: _text.text.isEmpty
                      ? null
                      : IconButton(
                          icon: Icon(Icons.close, color: AppColors.textMuted),
                          onPressed: _text.clear,
                        ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                    borderSide: BorderSide(color: AppColors.text, width: 1.2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                    borderSide: BorderSide(color: AppColors.primary, width: 2),
                  ),
                ),
              ),
              if (_text.text.isEmpty)
                IgnorePointer(
                  child: Padding(
                    padding: EdgeInsets.only(left: 48),
                    child: Text(
                      open ? t('Where are you going?') : t('Cities, interests, trip ideas...'),
                      style: AppTextStyles.bodyMuted.copyWith(fontSize: 15),
                    ),
                  ),
                ),
            ],
          ),
          // The small list under the search bar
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
                              leading: IconTile(
                                  icon: Icons.place_outlined, size: 36),
                              title: Text(t(c.name), style: AppTextStyles.h3),
                              subtitle:
                                  Text(t(c.country), style: AppTextStyles.bodyMuted),
                              trailing: Icon(Icons.arrow_forward,
                                  color: AppColors.textMuted),
                              onTap: () => _pick(c),
                            ),
                          if (matches.isEmpty)
                            Padding(
                              padding: EdgeInsets.all(AppSpacing.lg),
                              child: Text(
                                '${t('"{city}" is not available yet.', {'city': _text.text.trim()})} '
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
