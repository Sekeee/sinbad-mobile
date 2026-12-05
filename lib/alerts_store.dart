import 'package:flutter/foundation.dart';

import 'api/alert.dart';
import 'api/sinbad_api.dart';

/// A trip's alerts, shared by the Alerts tab and the bell on the Trip tab so their counts agree.
class AlertsStore extends ChangeNotifier {
  AlertsStore({required this.api, required this.tripId});

  final SinbadApi api;
  final String tripId;

  List<TripAlert>? alerts;
  Object? error;
  bool loading = false;

  int get unread => alerts?.where((a) => a.unread).length ?? 0;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      alerts = await api.alerts(tripId);
    } catch (e) {
      error = e;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Shows the alert as seen at once; the server learns in the background. If it can't be told,
  /// the next load shows it unread again.
  Future<void> markSeen(TripAlert alert) async {
    if (!alert.unread) return;
    alerts = [for (final a in alerts!) a.id == alert.id ? a.asSeen() : a];
    notifyListeners();
    try {
      await api.markAlertSeen(tripId, alert.id);
    } catch (_) {
      // Not worth interrupting anyone for; see above.
    }
  }
}
