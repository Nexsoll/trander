
import 'package:hive/hive.dart';

abstract class AbstractLocalStorage<T> {
  Future<void> init();
  Future<void> save(String key, T value);
  Future<void> saveAll(Map<String, T> items);
  T? get(String key);
  List<T> getAll();
  Future<void> delete(String key);
  Future<void> deleteAll();
  Future<void> update(String key, T value);
  bool exists(String key);
  int get length;
  Stream<BoxEvent> get stream;
}