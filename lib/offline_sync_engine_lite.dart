/// A robust offline-first synchronization engine for Dart and Flutter.
///
/// Queues local mutations (create, update, delete) when offline and
/// automatically synchronizes them in the background when connectivity
/// is restored.
library offline_sync_engine_lite;

export 'src/interfaces/local_data_source.dart';
export 'src/interfaces/remote_data_source.dart';
export 'src/interfaces/mutation_queue_service.dart';
export 'src/interfaces/conflict_resolution_strategy.dart';
export 'src/models/sync_mutation.dart';
export 'src/models/sync_status.dart';

// Services
export 'src/services/in_memory_mutation_queue.dart';
export 'src/services/sqflite_mutation_queue.dart';
export 'src/sync_engine.dart';
