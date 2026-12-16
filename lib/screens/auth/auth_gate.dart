import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
import '../main/main_shell.dart';
import 'welcome_screen.dart';

/// First route of the app.
/// Logged in (or guest) -> Home. Not logged in -> Welcome.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  // Made ONCE. If it was made in build(), every rebuild (for example after
  // changing the theme) would restart it and throw the user back to Home.
  // Comes from AuthService (data access stays in services, not in widgets).
  late final Stream<bool> _authStream;

  @override
  void initState() {
    super.initState();
    _authStream = context.read<AuthService>().signedInChanges;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: _authStream,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: AppColors.brandDark,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.accent),
            ),
          );
        }
        // Same widget and key every time, so MainShell keeps the open tab
        return snap.data != true
            ? WelcomeScreen(key: ValueKey('welcome'))
            : MainShell(key: ValueKey('main'));
      },
    );
  }
}
