import 'package:flutter/material.dart';

import '../alerts_store.dart';
import '../api/alert.dart';
import '../api/sinbad_api.dart';
import '../format.dart';
import '../theme/sb.dart';

/// Alerts (T7, hifi `Alerts`): what changed on the trip, newest first. Unread ones are tinted sky;
/// opening one marks it seen for the office.
class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key, required this.store});

  final AlertsStore store;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: Sb.gutter),
          alignment: Alignment.centerLeft,
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Sb.line)),
          ),
          child: const Text('Alerts', style: Sb.title),
        ),
        Expanded(
          child: ListenableBuilder(
            listenable: store,
            builder: (context, _) {
              final alerts = store.alerts;
              if (alerts == null) {
                if (store.error != null) {
                  final error = store.error;
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(Sb.space6),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            error is ApiException
                                ? error.message
                                : "Couldn't reach Sinbad. Check your connection.",
                            textAlign: TextAlign.center,
                            style: Sb.muted,
                          ),
                          TextButton(
                            onPressed: store.load,
                            child: const Text('Try again'),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return const Center(child: CircularProgressIndicator());
              }
              if (alerts.isEmpty) {
                return Center(child: Text('No alerts yet.', style: Sb.muted));
              }
              return RefreshIndicator(
                onRefresh: store.load,
                child: ListView(
                  children: [
                    for (final alert in alerts)
                      _AlertTile(
                        alert: alert,
                        now: DateTime.now(),
                        onTap: () => store.markSeen(alert),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _AlertTile extends StatelessWidget {
  const _AlertTile({
    required this.alert,
    required this.now,
    required this.onTap,
  });

  final TripAlert alert;
  final DateTime now;
  final VoidCallback onTap;

  static const _icons = {
    'schedule_change': Icons.calendar_today_outlined,
    'cancellation': Icons.event_busy_outlined,
    'announcement': Icons.campaign_outlined,
    'info': Icons.info_outline,
  };

  @override
  Widget build(BuildContext context) {
    final unread = alert.unread;
    return GestureDetector(
      key: Key('alert-${alert.id}'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        color: unread ? Sb.sky50 : null,
        padding: const EdgeInsets.symmetric(
          horizontal: Sb.gutter,
          vertical: Sb.space3,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: unread ? Sb.surface : Sb.surface2,
                shape: BoxShape.circle,
              ),
              child: Icon(
                _icons[alert.kind] ?? Icons.info_outline,
                size: 20,
                color: unread ? Sb.sky600 : Sb.ink2,
              ),
            ),
            const SizedBox(width: Sb.space3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(alert.title, style: Sb.bold),
                  const SizedBox(height: 2),
                  Text(alert.body, style: Sb.small),
                  const SizedBox(height: 2),
                  Text(
                    formatAgo(alert.createdAt, now),
                    style: Sb.caption.copyWith(color: Sb.ink3),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
