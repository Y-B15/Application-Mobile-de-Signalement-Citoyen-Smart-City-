import 'package:cityalert/core/i18n/text.dart';
import 'package:flutter/material.dart' hide Text;
import 'features/home/home_shell.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'features/auth/screens/forgot_password_page.dart';
import 'features/auth/screens/login_page.dart';
import 'features/auth/screens/register_page.dart';
import 'features/auth/screens/reset_sent_page.dart';
import 'features/map/map_page.dart';
import 'features/my_area/my_area_page.dart';
import 'features/onboarding/onboarding_page.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_text.dart';
import 'features/badges/badges_page.dart';
import 'features/stats/stats_page.dart';
import 'features/categories/categories_page.dart';
import 'features/urgent/urgent_report_page.dart';
import 'core/services/navigation.dart';
import 'features/auth/screens/verify_email_page.dart';
import 'features/errors/error_pages.dart';
import 'features/legal/legal_page.dart';
import 'features/offline/queue_page.dart';
import 'features/onboarding/permissions_page.dart';
import 'features/splash/splash_page.dart';
import 'shared/widgets/offline_banner.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'core/data/firebase_auth_repository.dart';
import 'core/services/services.dart';
import 'core/data/firestore_reports_repository.dart';
import 'core/data/firebase_profile_repository.dart';
import 'core/data/firestore_insights_repository.dart';
import 'core/state/notifications_watcher.dart';
import 'core/state/reports_watcher.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'features/admin/admin_gate.dart';
import 'features/admin/admin_shell.dart';
import 'core/state/locale_store.dart';


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialize Firebase FIRST
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await FirebaseAppCheck.instance.activate(
    providerAndroid: kDebugMode ? const AndroidDebugProvider() : const AndroidPlayIntegrityProvider(),
  );
  Services.auth = FirebaseAuthRepository();
  Services.reports = FirestoreReportsRepository();
  Services.profile = FirebaseProfileRepository();
  startProfileSync(Services.profile);
  NotificationsWatcher.start();
  ReportsWatcher.start();
  Services.insights = FirestoreInsightsRepository();
  await loadSavedLocale();


  runApp(const CityAlertApp());
}

/// Racine de l'application CityAlert.
class CityAlertApp extends StatelessWidget {
  const CityAlertApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: localeNotifier,
      builder: (context, lang, _) => ValueListenableBuilder<ThemeMode>(
        valueListenable: themeModeNotifier,
        builder: (context, mode, _) => MaterialApp(
          title: 'CityAlert',
          debugShowCheckedModeBanner: false,
          navigatorKey: appNavigatorKey,
          locale: Locale(lang),
          supportedLocales: const [Locale('fr'), Locale('en'), Locale('ar')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: mode,
          initialRoute: '/',
          // Bannière « Hors ligne » au-dessus de tous les écrans.
          builder: (context, child) => Stack(
            children: [
              Positioned.fill(child: child ?? const SizedBox.shrink()),
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(12, 8, 12, 0),
                    child: OfflineBanner(),
                  ),
                ),
              ),
            ],
          ),
          onUnknownRoute: (settings) =>
              MaterialPageRoute<void>(builder: (_) => const NotFoundPage()),
          routes: {
            '/': (context) => const SplashPage(),
            '/onboarding': (context) => OnboardingPage(
                  onFinished: () => Navigator.pushReplacementNamed(context, '/login'),
                ),
            '/login': (context) => const LoginPage(),
            '/register': (context) => const RegisterPage(),
            '/forgot-password': (context) => const ForgotPasswordPage(),
            '/auth/reset-sent': (context) => const ResetSentPage(),
            '/verify-email': (context) => const VerifyEmailPage(),
            '/permissions': (context) => const PermissionsPage(),
            '/home': (context) => const HomeShell(),
            '/map': (context) => const MapPage(),
            '/my-area': (context) => const MyAreaPage(),
            '/report': (context) => const ReportPage(),
            '/report-detail': (context) => const ReportDetailPage(),
            '/badges': (context) => const BadgesPage(),
            '/stats': (context) => const StatsPage(),
            '/categories': (context) => const CategoriesPage(),
            '/urgent': (context) => const UrgentReportPage(),
            '/dashboard': (context) => const AdminGate(child: AdminShell()),
            '/admin/reports': (context) => const AdminGate(child: AdminShell()),
            '/admin/teams': (context) => const AdminGate(child: AdminShell()),
            '/terms': (context) => LegalPage.terms(),
            '/privacy': (context) => LegalPage.privacy(),
            '/offline': (context) => const NoConnectionPage(),
            '/queue': (context) => const QueuePage(),
          },
        ),
      ),
    );
  }
}

/// Page d'accueil après onboarding : contient la navigation principale.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const MapPage(),
      const MyAreaPage(),
    ];

    return IndexedStack(
      index: _currentIndex,
      children: [
        for (final p in pages)
          if (p is MapPage)
            p
          else
            p,
      ],
    ).build(context);
  }
}

/// Écran pour créer un nouveau signalement.
class ReportPage extends StatelessWidget {
  const ReportPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close_rounded, color: c.text),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Nouveau signalement', style: AppText.title(c.text)),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_a_photo_rounded, size: 80, color: c.caption),
            const SizedBox(height: 16),
            Text('Nouveau signalement', style: AppText.title(c.text)),
            const SizedBox(height: 8),
            Text('Ajoutez une photo et une description', style: AppText.body(c.caption)),
          ],
        ),
      ),
    );
  }
}

/// Écran de détail et suivi d'un signalement.
class ReportDetailPage extends StatelessWidget {
  const ReportDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: c.text),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Suivi du signalement', style: AppText.title(c.text)),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history_rounded, size: 80, color: c.caption),
            const SizedBox(height: 16),
            Text('Suivi du signalement', style: AppText.title(c.text)),
            const SizedBox(height: 8),
            Text('Vos commentaires et historique', style: AppText.body(c.caption)),
          ],
        ),
      ),
    );
  }
}
