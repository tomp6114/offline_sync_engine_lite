import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';
import 'package:offline_sync_engine_lite/offline_sync_engine_lite.dart';

// --- Mocks ---
class MockLocalDataSource extends Mock implements LocalDataSource<String> {}
class MockRemoteDataSource extends Mock implements RemoteDataSource<String> {}
class MockMutationQueue extends Mock implements MutationQueueService {}
class MockConflictStrategy extends Mock implements ConflictResolutionStrategy<String> {}
class MockConnectivity extends Mock implements Connectivity {}

class FakeSyncMutation extends Fake implements SyncMutation<String> {}

void main() {
  setUpAll(() {
    registerFallbackValue(FakeSyncMutation());
    registerFallbackValue(MutationType.create);
  });

  group('SyncEngine', () {
    late SyncEngine<String> engine;
    late MockLocalDataSource mockLocal;
    late MockRemoteDataSource mockRemote;
    late MockMutationQueue mockQueue;
    late MockConnectivity mockConnectivity;

    setUp(() {
      mockLocal = MockLocalDataSource();
      mockRemote = MockRemoteDataSource();
      mockQueue = MockMutationQueue();
      mockConnectivity = MockConnectivity();

      // Default connectivity mock to always return online for most tests
      when(() => mockConnectivity.checkConnectivity())
          .thenAnswer((_) async => [ConnectivityResult.wifi]);
      
      // Keep a stable empty stream so listen() succeeds
      when(() => mockConnectivity.onConnectivityChanged)
          .thenAnswer((_) => const Stream.empty());

      // Default queue clear setup
      when(() => mockQueue.getAll()).thenAnswer((_) async => []);

      engine = SyncEngine<String>(
        localDataSource: mockLocal,
        remoteDataSource: mockRemote,
        queueService: mockQueue,
        connectivity: mockConnectivity,
        maxRetries: 3,
      );
    });

    tearDown(() {
      engine.dispose();
    });

    test('enqueueMutation saves to queue and triggers sync if online', () async {
      when(() => mockQueue.enqueue(any())).thenAnswer((_) async => {});
      // Simulate empty queue upon trigger sync
      when(() => mockQueue.peek()).thenAnswer((_) async => null);

      final mutation = SyncMutation<String>(
        mutationId: '1',
        type: MutationType.create,
        entityId: 'e1',
        payload: 'test1',
        timestamp: DateTime.now(),
      );

      await engine.enqueueMutation(mutation);

      verify(() => mockQueue.enqueue(mutation)).called(1);
      verify(() => mockQueue.peek()).called(1); // Means sync() fired
    });

    test('sync loop correctly processes create mutations', () async {
      final mutation = SyncMutation<String>(
        mutationId: 'c1',
        type: MutationType.create,
        entityId: 'e1',
        payload: 'test_creation',
        timestamp: DateTime.now(),
      );

      // 1. Return mutation on first peek
      // 2. Return null on second peek to break the loop
      when(() => mockQueue.peek()).thenAnswer((_) async => mutation);
      
      // Fake successful create
      when(() => mockRemote.create(any())).thenAnswer((_) async => 'test_creation');
      // Fake successful removal from queue
      when(() => mockQueue.remove(any())).thenAnswer((_) async => {});

      // We only want the mockQueue.peek() to dispense the mutation once to prevent infinite loops in test
      int peekCount = 0;
      when(() => mockQueue.peek()).thenAnswer((_) async {
        if (peekCount == 0) {
          peekCount++;
          return mutation;
        }
        return null;
      });

      await engine.sync();

      verify(() => mockRemote.create('test_creation')).called(1);
      verify(() => mockQueue.remove('c1')).called(1);
    });

    test('sync loop stops retrying after max failures', () async {
      final mutation = SyncMutation<String>(
        mutationId: 'u1',
        type: MutationType.update,
        entityId: 'e1',
        payload: 'test_update',
        timestamp: DateTime.now(),
      );

      // Force remote update to throw errors
      when(() => mockRemote.update(any(), any())).thenThrow(Exception('Network Timeout'));
      when(() => mockQueue.remove(any())).thenAnswer((_) async => {});

      int peekCount = 0;
      when(() => mockQueue.peek()).thenAnswer((_) async {
        if (peekCount < 3) {
          peekCount++;
          return mutation; // Dispense mutation for the 3 attempts
        }
        return null; // Return null after max retries to let loop finish gracefully
      });

      // Call sync 3 times manually to simulate the retries since the loop breaks on error in actual code
      await engine.sync();
      await engine.sync(); 
      await engine.sync();

      verify(() => mockRemote.update('e1', 'test_update')).called(3);
      verify(() => mockQueue.remove('u1')).called(1); // Should only remove once reaching maxRetries
    });
  });
}
