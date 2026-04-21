import 'package:ctrader_example_app/services/abstract_local_storage.dart';
import 'package:hive/hive.dart';

class BaseLocalStorage<T> implements AbstractLocalStorage<T> {
  final String boxName;
  late Box<T> _box;

  BaseLocalStorage({required this.boxName});

  @override
  Future<void> init() async {
    _box = await Hive.openBox<T>(boxName);
  }

  @override
  Future<void> save(String key, T value) async => _box.put(key, value);

  @override
  Future<void> saveAll(Map<String, T> items) async => _box.putAll(items);

  @override
  T? get(String key) => _box.get(key);

  @override
  List<T> getAll() => _box.values.toList();

  @override
  Future<void> delete(String key) async => _box.delete(key);

  @override
  Future<void> deleteAll() async => _box.clear();

  @override
  Future<void> update(String key, T value) async {
    if (_box.containsKey(key)) await _box.put(key, value);
  }

  @override
  bool exists(String key) => _box.containsKey(key);

  @override
  int get length => _box.length;

  @override
  Stream<BoxEvent> get stream => _box.watch();
}
