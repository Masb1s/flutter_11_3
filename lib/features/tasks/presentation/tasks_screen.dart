import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../shared/models/task.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../auth/domain/auth_provider.dart';
import '../domain/task_provider.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(_bootstrapTasks);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _bootstrapTasks() async {
    final auth = context.read<AuthProvider>();
    final taskProvider = context.read<TaskProvider>();
    if (auth.userId != null) {
      await taskProvider.setUser(auth.userId!);
    }
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Вийти?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Скасувати'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Вийти'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await context.read<TaskProvider>().clear();
    if (!mounted) return;
    await context.read<AuthProvider>().logout();
  }

  Future<void> _showAddDialog() async {
    final ctrl = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Нова задача'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Назва',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Скасувати'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Додати'),
          ),
        ],
      ),
    );
    if (title == null || title.isEmpty || !mounted) return;
    try {
      await context.read<TaskProvider>().add(title);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Помилка: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _editTask(Task task) async {
    final ctrl = TextEditingController(text: task.title);
    final newTitle = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Редагувати задачу'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Назва',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Скасувати'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Зберегти'),
          ),
        ],
      ),
    );
    if (newTitle == null || newTitle.isEmpty || !mounted) return;
    try {
      await context.read<TaskProvider>().updateTitle(task, newTitle);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Помилка: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deleteTask(Task task) async {
    try {
      await context.read<TaskProvider>().delete(task.id!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Видалено')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Помилка: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(auth.user?.fullName.isNotEmpty == true
            ? auth.user!.fullName
            : 'Задачі'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Оновити',
            onPressed: provider.loading ? null : () => provider.refresh(),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Вийти',
            onPressed: _logout,
          ),
        ],
      ),
      body: Column(
        children: [
          if (!provider.online) OfflineBanner(
            lastSync: provider.lastSync,
            onRetry: () => provider.refresh(),
          ),
          if (provider.totalCount > 0)
            LinearProgressIndicator(
              value: provider.completionRate,
              minHeight: 3,
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: InputDecoration(
                      hintText: 'Пошук...',
                      prefixIcon: const Icon(Icons.search),
                      border: const OutlineInputBorder(),
                      isDense: true,
                      suffixIcon: provider.search.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchCtrl.clear();
                                provider.setSearch('');
                              },
                            )
                          : null,
                    ),
                    onChanged: provider.setSearch,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Chip(
                  label: Text(
                    'Всього: ${provider.totalCount}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: 6),
                Chip(
                  label: Text(
                    'Активних: ${provider.activeCount}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: 6),
                Chip(
                  label: Text(
                    'Виконано: ${provider.completedCount}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _filterChip(
                    provider, TaskFilter.all, 'Всі'),
                const SizedBox(width: 6),
                _filterChip(
                    provider, TaskFilter.active, 'Активні'),
                const SizedBox(width: 6),
                _filterChip(
                    provider, TaskFilter.completed, 'Виконані'),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: _buildBody(provider)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDialog,
        icon: const Icon(Icons.add),
        label: const Text('Задача'),
      ),
    );
  }

  Widget _filterChip(TaskProvider provider, TaskFilter filter, String label) {
    return FilterChip(
      label: Text(label),
      selected: provider.filter == filter,
      onSelected: (_) => provider.setFilter(filter),
    );
  }

  Widget _buildBody(TaskProvider provider) {
    if (provider.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && provider.allTasks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                provider.error!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => provider.refresh(),
                icon: const Icon(Icons.refresh),
                label: const Text('Спробувати ще раз'),
              ),
            ],
          ),
        ),
      );
    }
    final tasks = provider.filteredTasks;
    if (tasks.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => provider.refresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.4,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      provider.search.isNotEmpty
                          ? Icons.search_off
                          : Icons.inbox_outlined,
                      size: 64,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      provider.search.isNotEmpty
                          ? 'Нічого не знайдено'
                          : 'Задач ще немає',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () => provider.refresh(),
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 80),
        itemCount: tasks.length,
        itemBuilder: (_, i) {
          final task = tasks[i];
          return Dismissible(
            key: ValueKey('task_${task.id}'),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 20),
              color: Colors.red,
              child: const Icon(Icons.delete, color: Colors.white),
            ),
            confirmDismiss: (_) async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Видалити задачу?'),
                  content: Text('"${task.title}" буде видалено.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Скасувати'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Видалити'),
                    ),
                  ],
                ),
              );
              return ok == true;
            },
            onDismissed: (_) => _deleteTask(task),
            child: Card(
              margin: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 4),
              child: ListTile(
                leading: Checkbox(
                  value: task.completed,
                  onChanged: (_) => provider.toggle(task),
                ),
                title: Text(
                  task.title,
                  style: TextStyle(
                    decoration: task.completed
                        ? TextDecoration.lineThrough
                        : null,
                    color: task.completed ? Colors.grey : null,
                  ),
                ),
                subtitle: (task.id ?? 0) < 0
                    ? const Text(
                        'Не синхронізовано (офлайн)',
                        style: TextStyle(
                            fontSize: 11, color: Colors.orange),
                      )
                    : null,
                trailing: IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _editTask(task),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}