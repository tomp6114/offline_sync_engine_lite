/// Defines the type of database mutation that occurred while offline.
enum MutationType {
  /// A completely new record was created.
  create,

  /// An existing record was modified.
  update,

  /// An existing record was deleted.
  delete,
}

/// Represents a local mutation (Create, Update, Delete) that has been queued.
///
/// Holds the payload of type [T], which is the entity being mutated, along
/// with metadata necessary for the [SyncEngine] to process it once connectivity
/// is restored.
class SyncMutation<T> {
  /// A unique identifier for this specific mutation event.
  final String mutationId;

  /// The type of mutation (create, update, or delete).
  final MutationType type;

  /// The data payload associated with the mutation.
  ///
  /// Note: This is typically ignored or `null` for [MutationType.delete],
  /// but contains the entity state for creation and updates.
  final T? payload;

  /// The unique identifier of the entity being mutated.
  ///
  /// Required so the [RemoteDataSource] knows which item to update or delete.
  final String entityId;

  /// The exact time the mutation was requested locally.
  final DateTime timestamp;

  /// Creates a new [SyncMutation].
  const SyncMutation({
    required this.mutationId,
    required this.type,
    required this.entityId,
    required this.timestamp,
    this.payload,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SyncMutation<T> &&
          runtimeType == other.runtimeType &&
          mutationId == other.mutationId &&
          type == other.type &&
          entityId == other.entityId &&
          timestamp == other.timestamp &&
          payload == other.payload;

  @override
  int get hashCode =>
      mutationId.hashCode ^
      type.hashCode ^
      entityId.hashCode ^
      timestamp.hashCode ^
      payload.hashCode;

  @override
  String toString() {
    return 'SyncMutation{mutationId: $mutationId, type: $type, entityId: $entityId, timestamp: $timestamp}';
  }
}
