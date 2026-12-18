import 'dart:async';

import '../models/visit.dart';
import 'sync_client.dart';
import 'visit_store.dart';

/// Saves each visit on the phone before trying to upload it.
///
/// [logVisit] returns once the visit is on disk. If the upload fails, the
/// visit stays pending and keeps the error, so it can be retried.
///
/// Saves run one at a time, so two uploads cannot write over each other.
/// The upload itself is outside that queue: a slow request does not block
/// the next visit from being logged.
class VisitRepository {
  final VisitStore _store;
  final SyncClient _sync;
  final _saveQueue = _SaveQueue();

  /// Ids with an upload in flight, so the same visit is not sent twice.
  final _uploadingIds = <String>{};

  /// Saved visits, newest first.
  List<Visit> _visits;

  /// Fired when a visit is saved or its upload result changes.
  ///
  /// Refresh the UI from this. Do not call back into the repository —
  /// the listener would re-enter a save that is still open.
  void Function()? onVisitsChanged;

  VisitRepository({required VisitStore store, required SyncClient syncClient})
    : _store = store,
      _sync = syncClient,
      _visits = store.loadAll();

  /// Saved visits. Callers get a copy they cannot edit.
  List<Visit> get visits => List.unmodifiable(_visits);

  /// Whether [id] is in the middle of an upload.
  bool isUploading(String id) => _uploadingIds.contains(id);

  /// Stores the visit on the phone, then starts its upload without waiting.
  ///
  /// The visit returned here is still pending. [onVisitsChanged] runs again
  /// when the upload finishes. Throws if [shopName] is blank.
  Future<Visit> logVisit({
    required String shopName,
    required VisitOutcome outcome,
    required String note,
  }) async {
    final name = shopName.trim();
    if (name.isEmpty) {
      throw ArgumentError('Shop name is required');
    }

    final visit = Visit(
      id: createVisitId(),
      shopName: name,
      outcome: outcome,
      note: note.trim(),
      createdAt: DateTime.now(),
      syncStatus: SyncStatus.pending,
    );

    await _saveQueue.inOrder(() async {
      _insertOrReplace(visit);
      await _store.saveAll(_visits);
    });
    onVisitsChanged?.call();

    // The form can close now. The upload reports through [onVisitsChanged].
    unawaited(uploadVisit(visit.id));
    return visit;
  }

  /// Uploads every visit that is still pending, oldest first.
  ///
  /// The ids are taken before the first upload, so a visit logged during
  /// this pass waits for the next retry. One failure does not skip the rest.
  Future<void> uploadPendingVisits() async {
    final ids = await _saveQueue.inOrder(() async {
      final pending = <Visit>[
        for (final visit in _visits)
          if (!visit.isSynced && !_uploadingIds.contains(visit.id)) visit,
      ];
      pending.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return [for (final visit in pending) visit.id];
    });

    for (final id in ids) {
      await uploadVisit(id);
    }
  }

  /// Uploads [id] and saves either synced, or the error, on the phone.
  ///
  /// Does nothing when the visit is already synced, or when an upload for
  /// it is already running.
  Future<Visit> uploadVisit(String id) async {
    final visit = await _saveQueue.inOrder(() async {
      final current = _visitById(id);
      if (current.isSynced || _uploadingIds.contains(id)) {
        return null;
      }
      _uploadingIds.add(id);
      return current;
    });

    if (visit == null) {
      return _visitById(id);
    }

    // The row can show "Syncing" while the request is out.
    onVisitsChanged?.call();

    String? error;
    var uploaded = false;
    try {
      await _sync.upload(visit);
      uploaded = true;
    } on SyncException catch (caught) {
      error = caught.message;
    } catch (_) {
      // Anything other than "no signal" still has to leave a message
      // on the row, and must not leave the visit stuck as syncing.
      error = 'Could not sync';
    }

    final saved = await _saveQueue.inOrder(() async {
      _uploadingIds.remove(id);

      final current = _visitById(id);
      // Another attempt may have marked it synced while this one ran.
      if (current.isSynced) {
        return current;
      }

      final next = uploaded
          ? current.copyWith(syncStatus: SyncStatus.synced, clearError: true)
          : current.copyWith(
              syncAttempts: current.syncAttempts + 1,
              lastSyncError: error,
            );
      _insertOrReplace(next);
      await _store.saveAll(_visits);
      return next;
    });
    onVisitsChanged?.call();
    return saved;
  }

  /// Adds a new visit at the front. Replaces an existing one where it sits.
  void _insertOrReplace(Visit visit) {
    final next = [..._visits];
    final index = next.indexWhere((item) => item.id == visit.id);
    if (index == -1) {
      next.insert(0, visit);
    } else {
      next[index] = visit;
    }
    _visits = next;
  }

  Visit _visitById(String id) {
    return _visits.firstWhere((visit) => visit.id == id);
  }
}

/// Runs async work one action at a time.
///
/// A thrown action goes back to the caller that queued it. Actions
/// already waiting behind it still run.
class _SaveQueue {
  Future<void> _lastSave = Future<void>.value();

  /// Runs [action] after every save already queued, and before the next one.
  Future<T> inOrder<T>(Future<T> Function() action) {
    final result = Completer<T>();

    // The error is completed on [result], not on [_lastSave], so one
    // failure cannot cancel the saves chained after it.
    _lastSave = _lastSave.then((_) async {
      try {
        result.complete(await action());
      } catch (error, stackTrace) {
        result.completeError(error, stackTrace);
      }
    });

    return result.future;
  }
}
