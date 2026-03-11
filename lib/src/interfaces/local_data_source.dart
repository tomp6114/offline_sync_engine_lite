import 'package:meta/meta.dart';

/// An abstract base class defining the contract for local data storage operations.
///
/// This data source acts as the single source of truth for the local application state,
/// holding both synchronized items and optimistic offline changes.
abstract class LocalDataSource<T> {
  /// Retrieves all local items of type [T].
  ///
  /// This should return all items currently stored locally, including those
  /// with pending mutations.
  Future<List<T>> getAll();

  /// Retrieves a specific item by its unique identifier.
  ///
  /// Returns `null` if the item does not exist locally.
  Future<T?> getById(String id);

  /// Saves or updates a single item in the local storage.
  ///
  /// Used for optimistic updates when the device is offline, or maintaining
  /// synchronization with the remote backend.
  ///
  /// Returns the saved item, which may include locally generated metadata (e.g., local ID).
  Future<T> save(T item);

  /// Removes an item from the local storage by its unique identifier.
  Future<void> delete(String id);

  /// Clears all local data. Useful for user logout or data reset.
  @visibleForTesting
  Future<void> clear();
}
