import '../data/admin_repository.dart';
import '../data/auth_repository.dart';
import '../data/insights_repository.dart';
import '../data/profile_repository.dart';
import '../data/reports_repository.dart';
import 'connectivity_service.dart';

/// Point d'accès unique aux données de l'application.
///
/// Pour brancher Firebase, remplacez les valeurs dans `main()` AVANT `runApp` :
/// ```dart
/// Services.auth = FirebaseAuthRepository();
/// Services.reports = FirestoreReportsRepository();
/// ```
/// Les écrans n'ont rien d'autre à changer.
abstract final class Services {
  static AuthRepository auth = MockAuthRepository();
  static ReportsRepository reports = const MockReportsRepository();
  static InsightsRepository insights = const MockInsightsRepository();
  static AdminRepository admin = MockAdminRepository();
  static ProfileRepository profile = const MockProfileRepository();
  static ConnectivityService connectivity = ConnectivityService();
}
