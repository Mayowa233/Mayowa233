import 'dart:collection';

/// Everything on sale, by its id. Something that was taken off is still found by its id, because someone may be
/// looking at it, but it isn't counted or shown among the rest.
class Shelf<T extends Object> extends MapBase<String, T> {
  final _now = <String, T>{}, _before = <String, T>{};

  void fill(Map<String, T> fresh) {
    _before.addAll(_now);
    _now
      ..clear()
      ..addAll(fresh);
  }

  @override
  T? operator [](Object? key) => _now[key] ?? _before[key];
  @override
  bool containsKey(Object? key) => _now.containsKey(key);
  @override
  Iterable<String> get keys => _now.keys;
  @override
  Iterable<T> get values => _now.values;
  @override
  int get length => _now.length;

  @override
  void operator []=(String key, T value) => _now[key] = value;
  @override
  T? remove(Object? key) => _now.remove(key);
  @override
  void clear() {
    _now.clear();
    _before.clear();
  }
}
