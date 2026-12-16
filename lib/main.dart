import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'data/plan_draft.dart';
import 'data/settings_store.dart';
import 'data/trip_store.dart';
import 'firebase_options.dart';
import 'l10n/strings.dart';
import 'screens/auth/auth_gate.dart';
import 'screens/auth/log_in_screen.dart';
import 'screens/auth/sign_up_screen.dart';
import 'screens/auth/welcome_screen.dart';
import 'screens/main/main_shell.dart';
import 'screens/plan/generating_screen.dart';
import 'screens/plan/preferences_screen.dart';
import 'screens/plan/trip_details_screen.dart';
import 'screens/trip/activity_details_screen.dart';
import 'screens/trip/add_activity_screen.dart';
import 'screens/trip/itinerary_screen.dart';
import 'screens/trip/trip_args.dart';
import 'services/auth_service.dart';
import 'services/connectivity_service.dart';
import 'services/gemini_service.dart';
import 'services/weather_service.dart';
import 'utils/app_colors.dart';
import 'utils/app_routes.dart';
import 'utils/app_theme.dart';
import 'widgets/app_toast.dart';
import 'widgets/connection_banner.dart';
import 'widgets/theme_fade.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final settings = await SettingsStore.load(); // currency, language, theme
  settings.refreshRates(); // today's exchange rates (runs in background)

  runApp(
    // Provider: these objects are shared by all screens
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => TripStore()),
        ChangeNotifierProvider(create: (_) => PlanDraft()),
        Provider(create: (_) => GeminiService()),
        Provider(create: (_) => WeatherService()),
        ChangeNotifierProvider(create: (_) => ConnectivityService()),
      ],
      child: PathFolioApp(),
    ),
  );
}

class PathFolioApp extends StatelessWidget {
  const PathFolioApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Rebuild with the new colors when the theme changes
    context.watch<SettingsStore>();
    return MaterialApp(
      title: 'PathFolio',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.current,
      initialRoute: AppRoutes.welcome,
      onGenerateRoute: _onGenerateRoute,
      navigatorKey: appNavigatorKey, // used by showToast
      // App language (Account -> Language). Also translates the date picker.
      locale: Locale(L10n.code),
      supportedLocales: [Locale('en'), Locale('tr'), Locale('ru')],
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // Smooth fade when switching light / dark
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        // Phone status bar (clock, battery): light icons in dark mode
        value: AppColors.isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: ThemeFade(
          // Offline / back online pill at the top of every screen
          child: ConnectionBanner(child: child ?? SizedBox()),
        ),
      ),
    );
  }

  /// All navigation goes through here. Screens that need data get it as arguments.
  static Route<dynamic> _onGenerateRoute(RouteSettings settings) {
    final args = settings.arguments;

    Widget page;
    switch (settings.name) {
      case AppRoutes.welcome:
        // Shows Home if the user is logged in, otherwise Welcome
        page = const AuthGate();
        break;
      case AppRoutes.signUp:
        page = const SignUpScreen();
        break;
      case AppRoutes.logIn:
        page = const LogInScreen();
        break;
      case AppRoutes.main:
        page = MainShell(initialIndex: args is int ? args : 0);
        break;
      case AppRoutes.preferences:
        page = const PreferencesScreen();
        break;
      case AppRoutes.tripDetails:
        page = const TripDetailsScreen();
        break;
      case AppRoutes.generating:
        page = const GeneratingScreen();
        break;
      case AppRoutes.itinerary:
        page = ItineraryScreen(tripId: args is String ? args : null);
        break;
      case AppRoutes.activityDetails:
        page = ActivityDetailsScreen(args: args as ActivityArgs);
        break;
      case AppRoutes.addActivity:
        page = AddActivityScreen(args: args as ActivityArgs);
        break;
      default:
        page = const WelcomeScreen();
    }

    return MaterialPageRoute(builder: (_) => page, settings: settings);
  }
}
