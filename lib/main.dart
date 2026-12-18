import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'core/network/dio_client.dart';
import 'core/storage/cache_service.dart';
import 'features/auth/domain/auth_provider.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/tasks/domain/task_provider.dart';
import 'features/tasks/presentation/tasks_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();
  final cache = CacheService();
  await cache.init();

  final dioClient = DioClient();
  final auth = AuthProvider(dioClient);
  await auth.bootstrap();

  final tasks = TaskProvider(dioClient, cache);

  runApp(TaskManagerApp(auth: auth, tasks: tasks));
}

class TaskManagerApp extends StatelessWidget {
  final AuthProvider auth;
  final TaskProvider tasks;

  const TaskManagerApp({
    super.key,
    required this.auth,
    required this.tasks,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider.value(value: tasks),
      ],
      child: MaterialApp(
        title: 'Task Manager',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
          useMaterial3: true,
        ),
        home: const _AuthGate(),
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    switch (auth.status) {
      case AuthStatus.unknown:
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      case AuthStatus.authenticated:
        return const TasksScreen();
      case AuthStatus.unauthenticated:
        return const LoginScreen();
    }
  }
}