// 2. تصحيح خدمة التخزين المحلي
import 'package:ctrader_example_app/services/base_local_storage.dart';
import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'abstract_local_storage.dart';

class LocalStorageService<T> implements AbstractLocalStorage<T> {
  static final Map<Type, LocalStorageService> _instances = {};
  static bool _initialized = false;

  final BaseLocalStorage<T> _storage;

  LocalStorageService._(this._storage);

  factory LocalStorageService({required String boxName}) {
    return LocalStorageService<T>._(BaseLocalStorage<T>(boxName: boxName));
  }

  static Future<void> initializeStorage() async {
    if (!_initialized) {
      await Hive.initFlutter();
      _initialized = true;
    }
  }

  static LocalStorageService<T> getInstance<T>({required String boxName}) {
    if (!_instances.containsKey(T)) {
      _instances[T] =
          LocalStorageService<T>._(BaseLocalStorage<T>(boxName: boxName));
    }
    return _instances[T] as LocalStorageService<T>;
  }

  @override
  Future<void> init() => _storage.init();

  @override
  Future<void> save(String key, T value) => _storage.save(key, value);

  @override
  Future<void> saveAll(Map<String, T> items) => _storage.saveAll(items);

  @override
  T? get(String key) => _storage.get(key);

  @override
  List<T> getAll() => _storage.getAll();

  @override
  Future<void> delete(String key) => _storage.delete(key);

  @override
  Future<void> deleteAll() => _storage.deleteAll();

  @override
  Future<void> update(String key, T value) => _storage.update(key, value);

  @override
  bool exists(String key) => _storage.exists(key);

  @override
  int get length => _storage.length;

  @override
  Stream<BoxEvent> get stream => _storage.stream;
}
