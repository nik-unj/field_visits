import 'dart:math';

String createVisitId() {
  final time = DateTime.now().microsecondsSinceEpoch.toRadixString(16);
  final salt = Random().nextInt(1 << 32).toRadixString(16);
  return '$time-$salt';
}

/// [pending] is on the phone and not confirmed by sync yet.
/// [synced] means the stub accepted it.
enum SyncStatus { pending, synced }

class Visit {
  final String id;
  final String shopName;
  final VisitOutcome outcome;
  final String note;
  final DateTime createdAt;
  final SyncStatus syncStatus;
  final int syncAttempts;
  final String? lastSyncError;
  const Visit({
    required this.id,
    required this.shopName,
    required this.outcome,
    required this.note,
    required this.createdAt,
    required this.syncStatus,
    this.syncAttempts = 0,
    this.lastSyncError,
  });

  factory Visit.fromJson(Map<String, dynamic> json) {
    return Visit(
      id: json['id'] as String,
      shopName: json['shopName'] as String,
      outcome: VisitOutcome.values.byName(json['outcome'] as String),
      note: json['note'] as String? ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
      syncStatus: SyncStatus.values.byName(json['syncStatus'] as String),
      syncAttempts: (json['syncAttempts'] as num?)?.toInt() ?? 0,
      lastSyncError: json['lastSyncError'] as String?,
    );
  }

  bool get isSynced => syncStatus == SyncStatus.synced;

  Visit copyWith({
    SyncStatus? syncStatus,
    int? syncAttempts,
    String? lastSyncError,
    bool clearError = false,
  }) {
    return Visit(
      id: id,
      shopName: shopName,
      outcome: outcome,
      note: note,
      createdAt: createdAt,
      syncStatus: syncStatus ?? this.syncStatus,
      syncAttempts: syncAttempts ?? this.syncAttempts,
      lastSyncError: clearError ? null : (lastSyncError ?? this.lastSyncError),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'shopName': shopName,
      'outcome': outcome.name,
      'note': note,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'syncStatus': syncStatus.name,
      'syncAttempts': syncAttempts,
      'lastSyncError': lastSyncError,
    };
  }
}

/// What happened at the shop. Stored by [name], shown with [label].
enum VisitOutcome {
  orderPlaced('Order placed'),
  noAnswer('No answer'),
  closed('Closed'),
  followUp('Follow-up');

  final String label;

  const VisitOutcome(this.label);
}
