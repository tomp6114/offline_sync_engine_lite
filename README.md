# Offline Sync Engine 🚀

A robust, generic, and offline-first synchronization middleman for Flutter and Dart applications. Built with Clean Architecture principles, this package sits between your local database (SQLite, Hive, Isar) and your remote backend (REST, GraphQL), ensuring data is seamlessly synchronized in the background.

## Features ✨

*   **Offline-First Architecture**: Changes are saved locally first and pushed remotely in the background.
*   **Generic Type Safety**: Full `T` generic support across all core interfaces.
*   **Automatic Connectivity Handling**: Triggers background syncs the moment internet connection is restored (via `connectivity_plus`).
*   **Conflict Resolution Strategy**: Decide if the *Client* or *Server* wins during conflicting mutation states.
*   **Customizable Queues**: Bring your own local storage or use the provided `InMemoryMutationQueue` for quick prototyping.
*   **Real-time Status Stream**: Listen to `SyncStatus` to update UI components when syncing or offline.

## Architecture

*   **`LocalDataSource<T>`**: The contract for local storage (the single source of truth for the UI).
*   **`RemoteDataSource<T>`**: The contract for the remote API.
*   **`MutationQueueService`**: The durable queue managing offline changes until they are acknowledged by the server.
*   **`SyncEngine<T>`**: The orchestrator linking all data sources together using dependency injection.

## Getting Started

Add the package to your `pubspec.yaml`:

```yaml
dependencies:
  offline_sync_engine_lite: ^0.0.1
```

## Basic Usage

### 1. Implement the Data Sources

You must provide concrete implementations for the remote and local data sources for your specific entity (e.g., `User`).

```dart
class UserLocalSource implements LocalDataSource<User> {
  // Implement SQLite/Hive logic...
}

class UserRemoteSource implements RemoteDataSource<User> {
  // Implement REST API logic...
}
```

### 2. Implement a Durable Queue (Optional but Recommended)

For production, implement `MutationQueueService` using secure permanent storage so offline changes aren't lost if the app restarts. For testing, `InMemoryMutationQueue` is provided.

### 3. Initialize the Engine

```dart
final engine = SyncEngine<User>(
  localDataSource: UserLocalSource(),
  remoteDataSource: UserRemoteSource(),
  queueService: InMemoryMutationQueue(), // Replace with durable queue in prod
  conflictStrategy: ClientWinsStrategy<User>(), // or ServerWinsStrategy
  maxRetries: 3, 
);
```

### 4. Listen to Sync Status (UI Integration)

```dart
engine.statusStream.listen((status) {
  print('Is Online: ${status.isOnline}');
  print('Current State: ${status.state}'); // SyncState.idle, syncing, error
  print('Pending Offline Mutations: ${status.pendingMutations}');
});
```

### 5. Enqueue Mutations (Offline Mode)

When the user modifies data locally, enqueue a mutation. The engine will automatically attempt to sync it if online, or hold it if offline.

```dart
final mutation = SyncMutation<User>(
  mutationId: 'unique-uuid-123',
  type: MutationType.create,
  entityId: newUser.id,
  payload: newUser,
  timestamp: DateTime.now(),
);

await engine.enqueueMutation(mutation);
```

## Advanced Concurrency 

The engine utilizes robust asynchronous task handling (`Futures`) within Dart's main isolate Event Loop to handle I/O (network requests, database reads) concurrently without blocking the main rendering thread. 

For incredibly dense CPU-bound transformations (e.g., encrypting large files locally before sync), consider wrapping the source operations in `compute`.

## Testing

This package requires over 60% test coverage per contribution guidelines. All core engine logic is structured for high testability via Mockito or Mocktail.

## License
MIT
