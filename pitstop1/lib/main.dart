import 'pit_preferences.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'core.dart';
import 'auth.dart';
import 'screens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await pitPrefs.load();
  runApp(const PitStopApp());
}

class PitStopApp extends StatelessWidget {
  const PitStopApp({super.key});

  @override
  Widget build(BuildContext c) => ListenableBuilder(listenable:pitPrefs,builder:(_,__)=>MaterialApp(
    localizationsDelegates:GlobalMaterialLocalizations.delegates,
    supportedLocales:const [Locale('en'),Locale('ur')],
    locale:Locale(pitPrefs.urdu?'ur':'en'),
    darkTheme:pitDark(),
    themeMode:pitPrefs.dark?ThemeMode.dark:ThemeMode.light,
    debugShowCheckedModeBanner: false,
    title: 'PitStop',
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: navy,
        primary: navy,
        secondary: teal,
      ),
      scaffoldBackgroundColor: bg,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
    ),
    initialRoute: '/',
    routes: {
      '/': (_) => const SplashScr(),
      '/onboarding': (_) => const OnboardingScr(),
      '/signup': (_) => const SignUpScr(),
      '/login': (_) => const LoginScr(),
      '/forgot': (_) => const ForgotScr(),
      '/shell': (_) => const Shell(),
      '/garage': (_) => const GarageScr(),
      '/addvehicle': (_) => const AddVehicleScr(),
      '/edit': (_) => const AddVehicleScr(edit: true),
      '/overview': (_) => const OverviewScr(),
      '/docs': (_) => const DocsScr(),
      '/reminders': (_) => const RemindersScr(),
      '/addreminder': (_) => const AddReminderScr(),
      '/history': (_) => const ServiceHistoryScr(),
      '/addservice': (_) => const AddServiceScr(),
      '/servicedetail': (_) => const ServiceDetailScr(),
      '/warning': (_) => const ScannerScr(bill: false),
      '/warningresult': (_) => const WarningResultScr(),
      '/bill': (_) => const ScannerScr(bill: true),
      '/billresult': (_) => const BillResultScr(),
      '/chat': (_) => const ChatScr(),
      '/scans': (_) => const ScanHistoryScr(),
      '/map': (_) => const MapScr(),
      '/mechanics': (_) => const MechListScr(),
      '/workshop': (_) => const WorkshopScr(),
      '/book': (_) => const BookScr(),
      '/bookings': (_) => const BookingsScr(),
      '/review': (_) => const ReviewScr(),
      '/expenses': (_) => const ExpensesScr(),
      '/addexpense': (_) => const AddExpenseScr(),
      '/reports': (_) => const ReportsScr(),
      '/resale': (_) => const ResaleScr(),
      '/profile': (_) => const ProfileScr(),
      '/notifications': (_) => const NotifScr(),
      '/premium': (_) => const PremiumScr(),
      '/settings': (_) => const SettingsScr(),
    },
  ));
}
