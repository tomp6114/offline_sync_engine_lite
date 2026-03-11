import 'dart:async';
import 'package:flutter/material.dart';
import 'package:offline_sync_engine_lite/offline_sync_engine_lite.dart';

void main() {
  runApp(const MyApp());
}

// 1. Define Dummy Entities
class Todo {
  final String id;
  final String title;
  Todo({required this.id, required this.title});
}

// 2. Implement Data Sources
class DummyLocalSource implements LocalDataSource<Todo> {
  final Map<String, Todo> _memory = {};

  @override
  Future<List<Todo>> getAll() async => _memory.values.toList();

  @override
  Future<Todo?> getById(String id) async => _memory[id];

  @override
  Future<Todo> save(Todo item) async {
    _memory[item.id] = item;
    return item;
  }

  @override
  Future<void> delete(String id) async => _memory.remove(id);

  @override
  Future<void> clear() async => _memory.clear();
}

class DummyRemoteSource implements RemoteDataSource<Todo> {
  @override
  Future<List<Todo>> fetchAll({DateTime? updatedSince}) async => [];

  @override
  Future<Todo> create(Todo item) async {
    await Future.delayed(const Duration(seconds: 1)); // Simulate network
    return item;
  }

  @override
  Future<Todo> update(String id, Todo item) async {
    await Future.delayed(const Duration(seconds: 1));
    return item;
  }

  @override
  Future<void> delete(String id) async {
    await Future.delayed(const Duration(seconds: 1));
  }
}

// 3. UI App
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Offline Sync Engine Example',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const SyncEngineExamplePage(),
    );
  }
}

class SyncEngineExamplePage extends StatefulWidget {
  const SyncEngineExamplePage({super.key});

  @override
  State<SyncEngineExamplePage> createState() => _SyncEngineExamplePageState();
}

class _SyncEngineExamplePageState extends State<SyncEngineExamplePage> {
  late final SyncEngine<Todo> _engine;
  int _counter = 0;

  @override
  void initState() {
    super.initState();
    // 4. Initialize Engine
    _engine = SyncEngine<Todo>(
      localDataSource: DummyLocalSource(),
      remoteDataSource: DummyRemoteSource(),
      queueService: InMemoryMutationQueue(),
      conflictStrategy: ClientWinsStrategy<Todo>(),
      maxRetries: 3,
    );
  }

  @override
  void dispose() {
    _engine.dispose();
    super.dispose();
  }

  void _addTodo() async {
    final newTodo = Todo(id: 'todo_$_counter', title: 'Task $_counter');
    _counter++;

    final mutation = SyncMutation<Todo>(
      mutationId: DateTime.now().millisecondsSinceEpoch.toString(),
      type: MutationType.create,
      entityId: newTodo.id,
      payload: newTodo,
      timestamp: DateTime.now(),
    );

    // Save locally and queue for background network sync!
    await _engine.enqueueMutation(mutation);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Offline Sync Engine')),
      body: Center(
        child: StreamBuilder<SyncStatus>(
          stream: _engine.statusStream,
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const CircularProgressIndicator();

            final status = snapshot.data!;
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  status.isOnline ? Icons.wifi : Icons.wifi_off,
                  size: 64,
                  color: status.isOnline ? Colors.green : Colors.red,
                ),
                const SizedBox(height: 16),
                Text('State: ${status.state.name}',
                    style: Theme.of(context).textTheme.headlineSmall),
                Text('Pending Syncs: ${status.pendingMutations}'),
                if (status.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Text(
                      'Error: ${status.errorMessage}',
                      style: const TextStyle(color: Colors.red),
                    ),
                  )
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addTodo,
        child: const Icon(Icons.add),
      ),
    );
  }
}
