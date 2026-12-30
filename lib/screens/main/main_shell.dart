import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/settings_store.dart';
import '../../widgets/pill_nav_bar.dart';
import 'account_screen.dart';
import 'home_screen.dart';
import 'saved_trips_screen.dart';

/// Holds the 3 tabs (Explore, Trips, Account) with the pill nav bar.
class MainShell extends StatefulWidget {
  /// Tab to open. null = the tab that was open last time.
  final int? initialIndex;
  const MainShell({super.key, this.initialIndex});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _index;

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsStore>();
    _index = widget.initialIndex ?? settings.lastTab;
    settings.setLastTab(_index);
  }

  void _goTo(int i) {
    setState(() => _index = i);
    context.read<SettingsStore>().setLastTab(i); // remember it
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onOpenTrips: () => _goTo(1)),
      SavedTripsScreen(),
      AccountScreen(),
    ];

    return Scaffold(
      extendBody: true, // content goes under the floating bar
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: PillNavBar(currentIndex: _index, onTap: _goTo),
    );
  }
}
