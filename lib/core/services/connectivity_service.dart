import 'package:flutter/foundation.dart';

import '../data/reports_repository.dart';
import '../models/new_report.dart';

/// Signalement enregistré hors ligne, en attente d'envoi.
class QueuedReport {
  const QueuedReport({required this.report, required this.queuedAt});

  final NewReport report;
  final DateTime queuedAt;
}

/// État du réseau + file d'attente des signalements créés hors ligne.
///
/// Démonstration : `online` est piloté à la main (appui long sur « Version »
/// dans « À propos »). Plus tard : brancher `connectivity_plus` sur [online] et
/// écrire la file dans Firestore (persistance hors ligne) ou dans un stockage local.
class ConnectivityService {
  ConnectivityService();

  final ValueNotifier<bool> online = ValueNotifier<bool>(true);
  final ValueNotifier<List<QueuedReport>> queue = ValueNotifier<List<QueuedReport>>(const []);

  /// true pendant l'envoi automatique de la file d'attente.
  final ValueNotifier<bool> flushing = ValueNotifier<bool>(false);

  void setOnline(bool value) => online.value = value;

  /// Envoie les signalements en attente (retourne le nombre envoyés). S'arrête
  /// à la première erreur : les restants gardent leur place dans la file.
  Future<int> flush(ReportsRepository repository) async {
    if (flushing.value || queue.value.isEmpty || !online.value) return 0;
    flushing.value = true;
    var sent = 0;
    try {
      for (final item in List<QueuedReport>.of(queue.value)) {
        await repository.submitReport(item.report);
        remove(item);
        sent++;
      }
    } catch (_) {
      // Réseau coupé de nouveau : on réessaiera plus tard.
    } finally {
      flushing.value = false;
    }
    return sent;
  }

  void enqueue(NewReport report) {
    queue.value = [...queue.value, QueuedReport(report: report, queuedAt: DateTime.now())];
  }

  void remove(QueuedReport item) {
    queue.value = queue.value.where((q) => q != item).toList();
  }

  void clear() => queue.value = const [];
}
