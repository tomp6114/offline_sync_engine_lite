/// Represents the current operational state of the [SyncEngine].
enum SyncState {
  /// The engine is completely idle and not processing mutations.
  idle,

  /// The engine is currently pushing local mutations to the remote server.
  syncing,

  /// The engine encountered an unrecoverable error during the last sync.
  error,
}

/// A data class representing the comprehensive status of the [SyncEngine].
class SyncStatus {
  /// Whether the device is currently connected to the internet.
  final bool isOnline;

  /// The current processing state of the sync queue.
  final SyncState state;

  /// The total number of pending mutations currently in the queue.
  final int pendingMutations;

  /// Optional error message if the [state] is [SyncState.error].
  final String? errorMessage;

  /// Creates a new [SyncStatus] instance.
  const SyncStatus({
    required this.isOnline,
    required this.state,
    required this.pendingMutations,
    this.errorMessage,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SyncStatus &&
          runtimeType == other.runtimeType &&
          isOnline == other.isOnline &&
          state == other.state &&
          pendingMutations == other.pendingMutations &&
          errorMessage == other.errorMessage;

  @override
  int get hashCode =>
      isOnline.hashCode ^
      state.hashCode ^
      pendingMutations.hashCode ^
      errorMessage.hashCode;

  @override
  String toString() {
    return 'SyncStatus{isOnline: $isOnline, state: $state, pendingMutations: $pendingMutations, errorMessage: $errorMessage}';
  }
}
