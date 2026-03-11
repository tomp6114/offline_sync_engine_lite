import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:offline_sync_engine_lite/src/interfaces/local_data_source.dart';
import 'package:offline_sync_engine_lite/src/interfaces/mutation_queue_service.dart';
import 'package:offline_sync_engine_lite/src/interfaces/remote_data_source.dart';
import 'package:offline_sync_engine_lite/src/interfaces/conflict_resolution_strategy.dart';
import 'package:offline_sync_engine_lite/src/models/sync_mutation.dart';
import 'package:offline_sync_engine_lite/src/models/sync_status.dart';

/// The core engine responsible for orchestrating background synchronization.
///
/// It acts as a middleman between the [LocalDataSource] and [RemoteDataSource],
/// tracking local mutations and pushing them to the remote server once connectivity
/// is restored. 
class SyncEngine<T> {
  final LocalDataSource<T> _localDataSource;
  final RemoteDataSource<T> _remoteDataSource;

  /// Exposes the underlying local storage to the application.
  LocalDataSource<T> get localDataSource => _localDataSource;

  /// Exposes the underlying remote API connection to the application.
  RemoteDataSource<T> get remoteDataSource => _remoteDataSource;
  final MutationQueueService _queueService;
  final ConflictResolutionStrategy<T> conflictStrategy;
  final Connectivity _connectivity;

  /// The maximum number of consecutive sync attempts before a mutation 
  /// is marked as permanently failed or discarded.
  final int maxRetries;

  bool _isSyncing = false;
  bool _isOnline = false;
  int _consecutiveFailures = 0;

  final StreamController<SyncStatus> _statusController = StreamController<SyncStatus>.broadcast();
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  /// Initializes the [SyncEngine] with required components.
  SyncEngine({
    required LocalDataSource<T> localDataSource,
    required RemoteDataSource<T> remoteDataSource,
    required MutationQueueService queueService,
    ConflictResolutionStrategy<T>? conflictStrategy,
    Connectivity? connectivity,
    this.maxRetries = 3,
  })  : _localDataSource = localDataSource,
        _remoteDataSource = remoteDataSource,
        _queueService = queueService,
        conflictStrategy = conflictStrategy ?? ClientWinsStrategy<T>(),
        _connectivity = connectivity ?? Connectivity() {
    _initConnectivity();
  }

  /// A stream emitting real-time updates on the synchronization status.
  Stream<SyncStatus> get statusStream => _statusController.stream;

  Future<void> _initConnectivity() async {
    final results = await _connectivity.checkConnectivity();
    _updateOnlineStatus(results);

    _connectivitySubscription = _connectivity.onConnectivityChanged.listen((results) {
      final wasOffline = !_isOnline;
      _updateOnlineStatus(results);

      // Automatically trigger sync when connectivity is restored
      if (wasOffline && _isOnline) {
        sync();
      }
    });

    _emitStatus();
  }

  void _updateOnlineStatus(List<ConnectivityResult> results) {
    _isOnline = !results.contains(ConnectivityResult.none);
  }

  /// Emits the current state to the public stream.
  Future<void> _emitStatus({SyncState? stateOverride, String? errorMessage}) async {
    if (_statusController.isClosed) return;
    
    final pendingMutations = (await _queueService.getAll()).length;
    final currentState = stateOverride ?? (_isSyncing ? SyncState.syncing : SyncState.idle);

    if (!_statusController.isClosed) {
      _statusController.add(
        SyncStatus(
          isOnline: _isOnline,
          state: currentState,
          pendingMutations: pendingMutations,
          errorMessage: errorMessage,
        ),
      );
    }
  }

  /// Enqueues a local mutation to be synchronized later.
  Future<void> enqueueMutation(SyncMutation<T> mutation) async {
    await _queueService.enqueue(mutation);
    _emitStatus();
    
    if (_isOnline) {
      sync();
    }
  }

  /// Triggers a synchronization cycle.
  Future<void> sync() async {
    if (_isSyncing || !_isOnline) return;
    
    _isSyncing = true;
    _emitStatus();

    try {
      while (true) {
        if (!_isOnline) break; // Pause if connectivity drops mid-sync

        final mutation = await _queueService.peek();
        if (mutation == null) break; // Queue is empty, syncing complete

        final currentMutation = mutation as SyncMutation<T>;

        try {
          await _processMutation(currentMutation);
          
          await _queueService.remove(currentMutation.mutationId);
          _consecutiveFailures = 0;
          await _emitStatus(); // Update after each success to show declining pending count
        } catch (e) {
          _consecutiveFailures++;
          
          if (_consecutiveFailures >= maxRetries) {
            await _queueService.remove(currentMutation.mutationId);
            _consecutiveFailures = 0;
            await _emitStatus(stateOverride: SyncState.error, errorMessage: "Max retries reached: $e");
          } else {
            break; // Break the loop and retry later
          }
        }
      }
    } finally {
      _isSyncing = false;
      await _emitStatus();
    }
  }

  Future<void> _processMutation(SyncMutation<T> mutation) async {
    switch (mutation.type) {
      case MutationType.create:
        if (mutation.payload != null) {
          await _remoteDataSource.create(mutation.payload as T);
        }
        break;
      case MutationType.update:
        if (mutation.payload != null) {
          await _remoteDataSource.update(mutation.entityId, mutation.payload as T);
        }
        break;
      case MutationType.delete:
        await _remoteDataSource.delete(mutation.entityId);
        break;
    }
  }

  /// Disposes of any resources, streams, or listeners held by the engine.
  void dispose() {
    _connectivitySubscription?.cancel();
    _statusController.close();
  }
}
