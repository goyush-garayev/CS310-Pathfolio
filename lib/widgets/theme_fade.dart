import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/settings_store.dart';

/// Makes the light/dark switch smooth.
/// When the theme changes, a layer in the OLD background color is put
/// on top of the app and fades away, so the new colors fade in.
class ThemeFade extends StatefulWidget {
  final Widget child;
  const ThemeFade({super.key, required this.child});

  @override
  State<ThemeFade> createState() => _ThemeFadeState();
}

class _ThemeFadeState extends State<ThemeFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
    value: 0,
  );
  bool? _lastDark;
  Color _cover = Colors.transparent;

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.watch<SettingsStore>().isDark;
    if (_lastDark != null && dark != _lastDark) {
      // Old background color (white or dark green-black)
      _cover = _lastDark! ? const Color(0xFF0E1813) : const Color(0xFFFFFFFF);
      _fade.reverse(from: 1.0); // fully covered -> fades out
    }
    _lastDark = dark;

    return Stack(
      children: [
        widget.child,
        // Doesn't block taps while fading
        IgnorePointer(
          child: FadeTransition(
            opacity: _fade,
            child: ColoredBox(color: _cover, child: const SizedBox.expand()),
          ),
        ),
      ],
    );
  }
}
