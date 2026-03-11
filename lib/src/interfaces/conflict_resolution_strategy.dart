/// Defines the possible outcomes dynamically handled during conflict resolution.
enum ResolutionAction {
  /// The client's local mutation should overwrite the server's state.
  applyClient,

  /// The server's state should overwrite the client's local state.
  applyServer,

  /// Ignore both; potentially prompt the user for manual intervention.
  manualMerge,
}

/// An abstract contract defining how conflicts between local and remote
/// data should be resolved during synchronization.
abstract class ConflictResolutionStrategy<T> {
  /// Determines the [ResolutionAction] to take when a conflict occurs.
  ///
  /// [localItem] is the item generated offline.
  /// [serverItem] is the current corresponding item on the remote server.
  ResolutionAction resolve(T localItem, T serverItem);
}

/// A standard strategy where the client's offline changes always override
/// the server's changes upon synchronization.
class ClientWinsStrategy<T> implements ConflictResolutionStrategy<T> {
  @override
  ResolutionAction resolve(T localItem, T serverItem) =>
      ResolutionAction.applyClient;
}

/// A standard strategy where the server's data is considered the ultimate
/// source of truth, discarding the client's local changes.
class ServerWinsStrategy<T> implements ConflictResolutionStrategy<T> {
  @override
  ResolutionAction resolve(T localItem, T serverItem) =>
      ResolutionAction.applyServer;
}
