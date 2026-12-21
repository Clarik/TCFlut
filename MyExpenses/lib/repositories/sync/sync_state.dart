import 'dart:math' as math;

/// Why automatic sync stopped until the user does something.
enum SyncPause {
  none,

  /// The Sheet was changed by another device.
  conflict,

  /// The script refused the secret key.
  badKey,
}

/// Where this device is with the Google Sheet. Saved on the device and
/// shared by all browser tabs.
class SyncState {
  const SyncState({
    this.connectionId,
    this.revision,
    this.changes = 0,
    this.synced = 0,
    this.sentId,
    this.sentChanges = 0,
    this.pause = SyncPause.none,
    this.lastOkAt,
  });

  factory SyncState.fromJson(Map<String, dynamic> json) => SyncState(
    connectionId: json['connection_id'] as String?,
    revision: json['revision'] as int?,
    changes: json['changes'] as int? ?? 0,
    synced: json['synced'] as int? ?? 0,
    sentId: json['sent_id'] as String?,
    sentChanges: json['sent_changes'] as int? ?? 0,
    pause: SyncPause.values.asNameMap()[json['pause']] ?? SyncPause.none,
    lastOkAt: DateTime.tryParse(json['last_ok_at'] as String? ?? ''),
  );

  /// Made new for every connection. A reply that belongs to an older one,
  /// for example from before "Reset sample data", is ignored.
  final String? connectionId;

  /// The Sheet's revision this device last sent or loaded. Null: this
  /// device is not connected, and nothing is sent by itself.
  final int? revision;

  /// How many changes were made here, and how many of them the Sheet has.
  final int changes;
  final int synced;

  /// The last push whose reply did not arrive (yet), and how many changes
  /// it had.
  final String? sentId;
  final int sentChanges;

  final SyncPause pause;

  /// When the Sheet and this device were last the same, in UTC.
  final DateTime? lastOkAt;

  bool get connected => revision != null;
  int get waiting => math.max(0, changes - synced);

  Map<String, dynamic> toJson() => {
    'connection_id': connectionId,
    'revision': revision,
    'changes': changes,
    'synced': synced,
    'sent_id': sentId,
    'sent_changes': sentChanges,
    'pause': pause.name,
    'last_ok_at': lastOkAt?.toUtc().toIso8601String(),
  };

  SyncState withChange() => _copy(changes: changes + 1);

  SyncState withPause(SyncPause pause) => _copy(pause: pause);

  /// A push with [id] is on its way, with everything changed until now.
  SyncState sending(String id, String connectionId) => SyncState(
    connectionId: connectionId,
    revision: revision,
    changes: changes,
    synced: synced,
    sentId: id,
    sentChanges: changes,
    pause: pause,
    lastOkAt: lastOkAt,
  );

  /// The Sheet has the first [changes] changes, at [revision].
  SyncState confirmed({
    required int revision,
    required int changes,
    required DateTime at,
    String? id,
  }) => SyncState(
    connectionId: connectionId,
    revision: revision,
    changes: this.changes,
    synced: math.max(synced, changes),
    // Another tab may have sent a newer push. Keep that one.
    sentId: id == null || id == sentId ? null : sentId,
    sentChanges: id == null || id == sentId ? 0 : sentChanges,
    lastOkAt: at,
  );

  SyncState _copy({int? changes, SyncPause? pause}) => SyncState(
    connectionId: connectionId,
    revision: revision,
    changes: changes ?? this.changes,
    synced: synced,
    sentId: sentId,
    sentChanges: sentChanges,
    pause: pause ?? this.pause,
    lastOkAt: lastOkAt,
  );
}
