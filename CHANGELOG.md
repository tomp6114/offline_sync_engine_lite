## 0.0.1

* Initial release containing the core `SyncEngine` orchestration loop.
* Implemented `LocalDataSource<T>` and `RemoteDataSource<T>` contracts.
* Implemented generic `SyncMutation<T>` and `MutationQueueService`.
* Included `InMemoryMutationQueue` for testing and volatile caches.
* Added standard `ConflictResolutionStrategy` models for ServerWins and ClientWins.
* Integrated `connectivity_plus` to automatically push background syncs on restoration.
