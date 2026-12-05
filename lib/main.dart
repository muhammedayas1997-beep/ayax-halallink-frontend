import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/language_selection_screen.dart';
import 'screens/login_screen.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/report_screen.dart';
import 'screens/wallet_screen.dart';
import 'screens/payout_guide_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final savedLangCode = (prefs.getString('selected_language') ?? 'en').trim();
  final safeLangCode = savedLangCode.isEmpty ? 'en' : savedLangCode;

  runApp(HalalMateApp(initialLocale: Locale(safeLangCode)));
}

class HalalMateApp extends StatefulWidget {
  final Locale initialLocale;
  const HalalMateApp({super.key, required this.initialLocale});

  static void setLocale(BuildContext context, Locale newLocale) {
    final _HalalMateAppState? state =
        context.findAncestorStateOfType<_HalalMateAppState>();
    state?.setLocale(newLocale);
  }

  @override
  State<HalalMateApp> createState() => _HalalMateAppState();
}

class _HalalMateAppState extends State<HalalMateApp> {
  late Locale _locale;

  @override
  void initState() {
    super.initState();
    _locale = widget.initialLocale;
  }

  void setLocale(Locale locale) {
    if (_locale == locale) return;
    setState(() {
      _locale = locale;
    });
    SharedPreferences.getInstance().then((prefs) {
      if (!mounted) return;
      prefs.setString('selected_language', locale.languageCode);
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HalalMate',
      debugShowCheckedModeBanner: false,
      locale: _locale,
      // Automatically handles Left-to-Right (LTR) and Right-to-Left (RTL)
      supportedLocales: const [
        Locale('en'),
        Locale('ha'),
        Locale('ar'),
        Locale('fr'),
        Locale('es'),
        Locale('ur'),
        Locale('id'),
        Locale('ms'),
        Locale('tr'),
        Locale('bn'),
        Locale('hi'),
        Locale('fa'),
        Locale('sw'),
        Locale('ru'),
        Locale('de'),
        Locale('pt'),
        Locale('zh'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0E6B50), // Emerald Halal Green
          primary: const Color(0xFF0E6B50),
          secondary: const Color(0xFFD4AF37), // Gold Accent
        ),
        useMaterial3: true,
      ),
      home: const LanguageSelectionScreen(),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/admin_dashboard': (context) => const AdminDashboardScreen(),
        '/onboarding': (context) => const OnboardingScreen(),
        '/settings': (context) => const SettingsScreen(),
        '/report': (context) => const ReportScreen(),
        '/wallet': (context) => const WalletScreen(),
        '/payout_guide': (context) => const PayoutGuideScreen(),
      },
    );
  }
}