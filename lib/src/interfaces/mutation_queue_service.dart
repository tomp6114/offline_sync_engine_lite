import 'package:offline_sync_engine_lite/src/models/sync_mutation.dart';

/// An abstract base class defining how offline mutations are queued and managed locally.
///
/// Implementations of this service could use SQLite, SharedPreferences, Isar, Hive,
/// or simply memory (for testing/volatile data). This service ensures mutations are
/// strictly ordered and reliably stored until synchronization is successful.
abstract class MutationQueueService {
  /// Adds a new [SyncMutation] to the end of the queue.
  ///
  /// This operation must be durable in production implementations to survive
  /// app restarts.
  Future<void> enqueue(SyncMutation<dynamic> mutation);

  /// Retrieves the next mutation to be processed without removing it from the queue.
  ///
  /// Returns `null` if the queue is empty.
  Future<SyncMutation<dynamic>?> peek();

  /// Removes a mutation from the queue by its unique [mutationId].
  ///
  /// Call this only after a mutation has been successfully synchronized
  /// with the remote server.
  Future<void> remove(String mutationId);

  /// Retrieves all currently queued mutations.
  ///
  /// Useful for UI display or bulk processing. This should return
  /// mutations sequentially in the exact order they were enqueued.
  Future<List<SyncMutation<dynamic>>> getAll();

  /// Clears all mutations from the queue.
  ///
  /// Use cautiously; typically utilized upon user logout, cache clear
  /// operations, or destructive conflict resolution.
  Future<void> clear();
}
