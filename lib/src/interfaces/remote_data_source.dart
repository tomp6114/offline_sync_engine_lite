/// An abstract base class defining the contract for remote data synchronization.
///
/// This data source serves as the interface to your remote REST/GraphQL API.
/// It is only contacted when connectivity is available and the [SyncEngine]
/// determines a synchronization is necessary.
abstract class RemoteDataSource<T> {
  /// Fetches all items from the remote source.
  ///
  /// Optionally accepts an [updatedSince] timestamp to only retrieve
  /// changes since the last successful sync.
  Future<List<T>> fetchAll({DateTime? updatedSince});

  /// Pushes a newly created item to the remote backend.
  ///
  /// Returns the newly created item as acknowledged by the server,
  /// potentially containing server-generated fields.
  Future<T> create(T item);

  /// Pushes an update for an existing item to the remote backend.
  ///
  /// Returns the updated item as acknowledged by the server.
  Future<T> update(String id, T item);

  /// Deletes an item from the remote backend.
  Future<void> delete(String id);
}
