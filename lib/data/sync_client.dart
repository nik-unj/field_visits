import '../models/visit.dart';

/// Accepts a visit when [online] is true. Throws [SyncException] when it is not.
///
/// The delay is only so the list can show "Syncing" for a moment.
class StubSyncClient implements SyncClient {
  @override
  bool online;

  StubSyncClient({this.online = true});

  @override
  Future<void> upload(Visit visit) async {
    if (visit.id.isEmpty) {
      throw SyncException('Visit is missing an id');
    }
    if (!online) {
      throw SyncException('No signal');
    }

    await Future<void>.delayed(const Duration(milliseconds: 500));

    if (!online) {
      throw SyncException('No signal');
    }
  }
}

/// The upload the app calls. [StubSyncClient] stands in for the real API.
abstract class SyncClient {
  bool get online;
  set online(bool value);

  Future<void> upload(Visit visit);
}

class SyncException implements Exception {
  final String message;

  SyncException(this.message);

  @override
  String toString() => message;
}
