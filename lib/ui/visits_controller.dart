import 'package:flutter/foundation.dart';

import '../data/sync_client.dart';
import '../data/visit_repository.dart';
import '../data/visit_store.dart';
import '../models/visit.dart';

/// What the two screens read. The repository does the saving and the sync.
class VisitsController extends ChangeNotifier {
  final VisitRepository repository;

  final SyncClient syncClient;
  final VisitStore store;
  VisitsController({
    required this.repository,
    required this.syncClient,
    required this.store,
  }) {
    repository.onVisitsChanged = notifyListeners;
  }

  bool get hasSignal => syncClient.online;

  /// Pending visits from before today. They still retry; they are just not on this list.
  int get olderUnsyncedCount {
    return repository.visits
        .where((visit) => !visit.isSynced && !_isToday(visit.createdAt))
        .length;
  }

  List<Visit> get todayVisits {
    final items = repository.visits
        .where((visit) => _isToday(visit.createdAt))
        .toList();
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  bool isUploading(String id) => repository.isUploading(id);

  Future<Visit> logVisit({
    required String shopName,
    required VisitOutcome outcome,
    required String note,
  }) {
    return repository.logVisit(
      shopName: shopName,
      outcome: outcome,
      note: note,
    );
  }

  Future<void> uploadPendingVisits() => repository.uploadPendingVisits();

  Future<void> uploadVisit(String id) => repository.uploadVisit(id);

  Future<void> setSignal(bool online) async {
    syncClient.online = online;
    notifyListeners();
    await store.setSignal(online);
    if (online) {
      await uploadPendingVisits();
    }
  }

  bool _isToday(DateTime time) {
    final local = time.toLocal();
    final now = DateTime.now();
    return local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;
  }
}
