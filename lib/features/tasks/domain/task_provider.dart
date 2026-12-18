import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../core/error/app_exception.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/cache_service.dart';
import '../../../shared/models/task.dart';

class TaskProvider extends ChangeNotifier {
  final DioClient _client;
  final CacheService _cache;

  List<Task> _tasks = [];
  int _userId = 0;
  bool _loading = false;
  bool _online = true;
  String? _error;
  DateTime? _lastSync;
  TaskFilter _filter = TaskFilter.all;
  String _search = '';

  TaskProvider(this._client, this._cache);

  List<Task> get allTasks => _tasks;
  bool get loading => _loading;
  bool get online => _online;
  String? get error => _error;
  DateTime? get lastSync => _lastSync;
  TaskFilter get filter => _filter;
  String get search => _search;
  int get userId => _userId;

  int get totalCount => _tasks.length;
  int get completedCount => _tasks.where((t) => t.completed).length;
  int get activeCount => _tasks.where((t) => !t.completed).length;

  double get completionRate =>
      totalCount == 0 ? 0 : completedCount / totalCount;

  List<Task> get filteredTasks {
    var list = _tasks;
    switch (_filter) {
      case TaskFilter.active:
        list = list.where((t) => !t.completed).toList();
        break;
      case TaskFilter.completed:
        list = list.where((t) => t.completed).toList();
        break;
      case TaskFilter.all:
        break;
    }
    if (_search.trim().isNotEmpty) {
      final q = _search.toLowerCase();
      list = list.where((t) => t.title.toLowerCase().contains(q)).toList();
    }
    return list;
  }

  Future<void> setUser(int userId) async {
    if (_userId == userId && _tasks.isNotEmpty) return;
    _userId = userId;
    _tasks = [];
    await load();
  }

  Future<void> clear() async {
    _tasks = [];
    _userId = 0;
    _error = null;
    _lastSync = null;
    notifyListeners();
  }

  Future<void> load() async {
    if (_userId == 0) return;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _online = await _checkOnline();
      final cacheKey = 'tasks_user_$_userId';

      if (_online) {
        final tasks = await _fetchFromServer(_userId);
        _tasks = tasks;
        await _cache.cache(
          cacheKey,
          tasks.map((t) => t.toJson()).toList(),
        );
        _lastSync = DateTime.now();
      } else {
        final cached = _cache.getCached(cacheKey);
        if (cached == null) {
          throw AppException('Немає з\'єднання та кешованих даних');
        }
        final list = (cached.data as List)
            .map((e) => Task.fromJson(e as Map<String, dynamic>))
            .toList();
        _tasks = list;
        _lastSync = cached.cachedAt;
      }
    } catch (e) {
      _error = _extractError(e);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    await load();
  }

  Future<void> add(String title) async {
    try {
      _online = await _checkOnline();
      Task newTask;

      if (_online) {
        final res = await _client.dio.post(
          '${ApiEndpoints.tasksBaseUrl}${ApiEndpoints.todos}',
          data: {
            'userId': _userId,
            'title': title,
            'completed': false,
          },
        );
        newTask = Task.fromJson(res.data as Map<String, dynamic>);
      } else {
        final tempId = -DateTime.now().millisecondsSinceEpoch;
        newTask = Task(
          id: tempId,
          userId: _userId,
          title: title,
        );
      }

      _tasks = [..._tasks, newTask];
      await _persist();
      notifyListeners();
    } catch (e) {
      _error = _extractError(e);
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateTitle(Task task, String newTitle) async {
    await _updateTask(task.copyWith(title: newTitle));
  }

  Future<void> toggle(Task task) async {
    await _updateTask(task.copyWith(completed: !task.completed));
  }

  Future<void> _updateTask(Task updated) async {
    try {
      _online = await _checkOnline();
      if (_online && (updated.id ?? 0) > 0) {
        await _client.dio.put(
          '${ApiEndpoints.tasksBaseUrl}${ApiEndpoints.todos}/${updated.id}',
          data: updated.toJson(),
        );
      }
      _tasks = _tasks.map((t) => t.id == updated.id ? updated : t).toList();
      await _persist();
      notifyListeners();
    } catch (e) {
      _error = _extractError(e);
      notifyListeners();
      rethrow;
    }
  }

  Future<void> delete(int id) async {
    try {
      _online = await _checkOnline();
      if (_online && id > 0) {
        await _client.dio.delete(
          '${ApiEndpoints.tasksBaseUrl}${ApiEndpoints.todos}/$id',
        );
      }
      _tasks = _tasks.where((t) => t.id != id).toList();
      await _persist();
      notifyListeners();
    } catch (e) {
      _error = _extractError(e);
      notifyListeners();
      rethrow;
    }
  }

  void setFilter(TaskFilter filter) {
    _filter = filter;
    notifyListeners();
  }

  void setSearch(String query) {
    _search = query;
    notifyListeners();
  }

  Future<List<Task>> _fetchFromServer(int userId) async {
    final res = await _client.dio.get(
      '${ApiEndpoints.tasksBaseUrl}${ApiEndpoints.todos}',
      queryParameters: {'userId': userId},
    );
    final data = res.data as List;
    return data
        .map((e) => Task.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _persist() async {
    if (_userId == 0) return;
    await _cache.cache(
      'tasks_user_$_userId',
      _tasks.map((t) => t.toJson()).toList(),
    );
    _lastSync = DateTime.now();
  }

  Future<bool> _checkOnline() async {
  try {
    final result = await Connectivity().checkConnectivity();
    return result != ConnectivityResult.none;
  } catch (_) {
    return false;
  }
}

  String _extractError(Object e) {
    if (e is AppException) return e.message;
    if (e is DioException) {
      final err = e.error;
      if (err is AppException) return err.message;
      return e.message ?? 'Помилка мережі';
    }
    return 'Помилка: $e';
  }
}