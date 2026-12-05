import '../data/reports_repository.dart';
import '../models/app_notification.dart';
import '../models/comment.dart';
import '../models/new_report.dart';
import '../models/report.dart';
import '../models/report_detail.dart';
import 'services.dart';

/// Repository « transparent » : chaque appel est transmis à `Services.reports`.
///
/// Les écrans l'utilisent par défaut (constructeur `const`), et c'est
/// `Services.reports` (défini dans `main()`) qui décide si on utilise les
/// données de démonstration ou Firestore.
class ReportsRepositoryProxy implements ReportsRepository {
  const ReportsRepositoryProxy();

  ReportsRepository get _r => Services.reports;

  @override
  Future<List<Report>> fetchMyReports() => _r.fetchMyReports();

  @override
  Future<List<Report>> fetchMapReports() => _r.fetchMapReports();

  @override
  Future<String> submitReport(NewReport report) => _r.submitReport(report);

  @override
  Future<ReportDetail> fetchReportDetail(Report report) => _r.fetchReportDetail(report);

  @override
  Future<CommentThread> fetchComments(Report report) => _r.fetchComments(report);

  @override
  Future<Comment> addComment(Report report, String text) => _r.addComment(report, text);

  @override
  Future<void> setSupport(Report report, {required bool supported}) =>
      _r.setSupport(report, supported: supported);

  @override
  Future<void> setCommentLike(String commentId, {required bool liked}) =>
      _r.setCommentLike(commentId, liked: liked);

  @override
  Future<List<AppNotification>> fetchNotifications() => _r.fetchNotifications();

  @override
  Future<void> markNotificationsRead({String? id}) => _r.markNotificationsRead(id: id);

  @override
  Future<void> deleteNotification(String id) => _r.deleteNotification(id);

  @override
  Future<void> deleteReport(Report report) => _r.deleteReport(report);

  @override
  Future<void> updateReportDescription(Report report, String description) =>
      _r.updateReportDescription(report, description);

  @override
  Future<void> rateResolution(Report report, int stars, String? comment) =>
      _r.rateResolution(report, stars, comment);

  @override
  Future<void> reportAbuse(Report report, String reason) => _r.reportAbuse(report, reason);
}
