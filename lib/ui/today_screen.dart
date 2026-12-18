import 'package:flutter/material.dart';

import '../models/visit.dart';
import 'log_visit_screen.dart';
import 'visits_controller.dart';

String _formatTime(DateTime date) {
  final local = date.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final period = local.hour >= 12 ? 'pm' : 'am';
  return '$hour:$minute $period';
}

String _formatToday(DateTime date) {
  const weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${weekdays[date.weekday - 1]} ${date.day} ${months[date.month - 1]}';
}

String _olderUnsynced(int count) {
  if (count == 1) {
    return '1 earlier visit is still on this phone and will sync with the others.';
  }
  return '$count earlier visits are still on this phone and will sync with the others.';
}

String _summary(List<Visit> visits) {
  final count = visits.length;
  if (count == 0) return 'Nothing logged yet';

  final visitsLabel = count == 1 ? '1 visit' : '$count visits';
  final waiting = visits.where((visit) => !visit.isSynced).length;
  if (waiting == 0) return '$visitsLabel · all synced';

  final pending = waiting == 1 ? '1 not synced' : '$waiting not synced';
  return '$visitsLabel · $pending';
}

class TodayScreen extends StatelessWidget {
  final VisitsController controller;

  const TodayScreen({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final visits = controller.todayVisits;
        final scheme = Theme.of(context).colorScheme;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Today'),
            actions: [
              _SignalSwitch(controller: controller),
              const SizedBox(width: 4),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LogVisitScreen(controller: controller),
                ),
              );
            },
            icon: const Icon(Icons.add),
            label: const Text('Log visit'),
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!controller.hasSignal) const _OfflineBanner(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _formatToday(DateTime.now()),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _summary(visits),
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    if (controller.olderUnsyncedCount > 0) ...[
                      const SizedBox(height: 8),
                      Text(
                        _olderUnsynced(controller.olderUnsyncedCount),
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: controller.uploadPendingVisits,
                  child: visits.isEmpty
                      ? const _EmptyToday()
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                          itemCount: visits.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final visit = visits[index];
                            return _VisitCard(
                              visit: visit,
                              syncing: controller.isUploading(visit.id),
                              onRetry: () {
                                controller.uploadVisit(visit.id);
                              },
                            );
                          },
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _EmptyToday extends StatelessWidget {
  const _EmptyToday();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.45,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.storefront_outlined,
                    size: 48,
                    color: scheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No visits yet today',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Log a shop while you are there. It is saved on this phone even with no signal.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Text(
          'No signal. Visits stay on this phone and sync when signal is back.',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: scheme.onErrorContainer),
        ),
      ),
    );
  }
}

class _SignalSwitch extends StatelessWidget {
  final VisitsController controller;

  const _SignalSwitch({required this.controller});

  @override
  Widget build(BuildContext context) {
    final on = controller.hasSignal;
    final scheme = Theme.of(context).colorScheme;

    return Tooltip(
      message: 'Turn off to simulate no network',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            on ? Icons.wifi : Icons.wifi_off,
            size: 18,
            color: on ? scheme.onSurface : scheme.error,
          ),
          const SizedBox(width: 6),
          Text(
            on ? 'Signal' : 'Offline',
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: on ? scheme.onSurface : scheme.error),
          ),
          Switch.adaptive(
            value: on,
            onChanged: (value) {
              controller.setSignal(value);
            },
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;

  final Color color;
  final bool syncing;
  const _StatusPill({
    required this.label,
    required this.color,
    required this.syncing,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (syncing) ...[
              SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(strokeWidth: 2, color: color),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: color, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _VisitCard extends StatelessWidget {
  final Visit visit;

  final bool syncing;
  final VoidCallback onRetry;
  const _VisitCard({
    required this.visit,
    required this.syncing,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final statusColor = _statusColor(scheme);
    final showRetry = !visit.isSynced && !syncing;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    visit.shopName,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 8),
                _StatusPill(
                  label: _statusLabel(),
                  color: statusColor,
                  syncing: syncing,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${visit.outcome.label} · ${_formatTime(visit.createdAt)}',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            if (visit.note.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(visit.note, style: Theme.of(context).textTheme.bodyMedium),
            ],
            if (showRetry && visit.lastSyncError != null) ...[
              const SizedBox(height: 6),
              Text(
                visit.syncAttempts == 1
                    ? visit.lastSyncError!
                    : '${visit.lastSyncError} · tried ${visit.syncAttempts} times',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: scheme.error),
              ),
            ],
            if (showRetry)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: onRetry,
                  child: const Text('Retry'),
                ),
              )
            else
              const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  Color _statusColor(ColorScheme scheme) {
    if (visit.isSynced) return scheme.primary;
    if (syncing || visit.lastSyncError == null) return scheme.tertiary;
    return scheme.error;
  }

  String _statusLabel() {
    if (visit.isSynced) return 'Synced';
    if (syncing) return 'Syncing';
    if (visit.lastSyncError != null) return 'Not synced';
    return 'Waiting';
  }
}
