import 'package:test/test.dart';
import 'package:offline_sync_engine_lite/offline_sync_engine_lite.dart';

void main() {
  group('InMemoryMutationQueue', () {
    late InMemoryMutationQueue queue;

    setUp(() {
      queue = InMemoryMutationQueue();
    });

    test('enqueue adds mutations in correct order', () async {
      final mutation1 = SyncMutation<String>(
        mutationId: '1',
        type: MutationType.create,
        entityId: 'e1',
        payload: 'payload1',
        timestamp: DateTime.now(),
      );

      final mutation2 = SyncMutation<String>(
        mutationId: '2',
        type: MutationType.update,
        entityId: 'e2',
        payload: 'payload2',
        timestamp: DateTime.now(),
      );

      await queue.enqueue(mutation1);
      await queue.enqueue(mutation2);

      final allMutations = await queue.getAll();
      
      expect(allMutations.length, 2);
      expect(allMutations[0].mutationId, '1');
      expect(allMutations[1].mutationId, '2');
    });

    test('peek returns first added mutation without removing it', () async {
      final mutation = SyncMutation<String>(
        mutationId: '1',
        type: MutationType.create,
        entityId: 'e1',
        timestamp: DateTime.now(),
      );

      await queue.enqueue(mutation);

      final peeked1 = await queue.peek();
      final peeked2 = await queue.peek();

      expect(peeked1?.mutationId, '1');
      expect(peeked2?.mutationId, '1'); // Ensure it wasn't removed
    });

    test('remove deletes specific mutation by ID', () async {
      final mutation = SyncMutation<String>(
        mutationId: 'def-456',
        type: MutationType.delete,
        entityId: 'e1',
        timestamp: DateTime.now(),
      );

      await queue.enqueue(mutation);
      expect((await queue.getAll()).length, 1);

      await queue.remove('def-456');
      expect((await queue.getAll()).length, 0);
    });

    test('clear removes all mutations', () async {
      await queue.enqueue(SyncMutation<String>(
        mutationId: '1',
        type: MutationType.create,
        entityId: 'e1',
        timestamp: DateTime.now(),
      ));
      await queue.enqueue(SyncMutation<String>(
        mutationId: '2',
        type: MutationType.update,
        entityId: 'e2',
        timestamp: DateTime.now(),
      ));

      expect((await queue.getAll()).length, 2);
      
      await queue.clear();
      expect((await queue.getAll()).length, 0);
    });

    test('peek returns null when queue is empty', () async {
      final result = await queue.peek();
      expect(result, isNull);
    });
  });
}
