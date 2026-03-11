import 'dart:collection';

import 'package:offline_sync_engine_lite/src/interfaces/mutation_queue_service.dart';
import 'package:offline_sync_engine_lite/src/models/sync_mutation.dart';

/// A simple, non-persistent, in-memory implementation of [MutationQueueService].
///
/// This implementation uses a Dart [Queue] internally. It is highly efficient
/// but **will lose all queued mutations** if the app is closed or killed.
///
/// Intended primarily for unit testing or use cases where volatile state is acceptable.
class InMemoryMutationQueue implements MutationQueueService {
  final Queue<SyncMutation<dynamic>> _queue = Queue<SyncMutation<dynamic>>();

  @override
  Future<void> enqueue(SyncMutation<dynamic> mutation) async {
    _queue.addLast(mutation);
  }

  @override
  Future<SyncMutation<dynamic>?> peek() async {
    if (_queue.isEmpty) {
      return null;
    }
    return _queue.first;
  }

  @override
  Future<void> remove(String mutationId) async {
    _queue.removeWhere((item) => item.mutationId == mutationId);
  }

  @override
  Future<List<SyncMutation<dynamic>>> getAll() async {
    return _queue.toList();
  }

  @override
  Future<void> clear() async {
    _queue.clear();
  }
}
