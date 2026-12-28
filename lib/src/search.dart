/// Name lookup and ranked search, as specified by the API contract.
library;

import 'exceptions.dart';
import 'models.dart';
import 'normalize.dart';
import 'store.dart';

/// Whether [record] lies inside the region or district [ancestorId].
bool isWithin(Location record, String ancestorId) => switch (record) {
      Ward() =>
        record.districtId == ancestorId || record.regionId == ancestorId,
      District() => record.regionId == ancestorId,
      Region() => false,
    };

void _checkLimit(int? limit) {
  if (limit != null && limit < 1) {
    throw RangeError.range(limit, 1, null, 'limit');
  }
}

/// Levenshtein distance; stops early once it must exceed [maximum].
///
/// [previous] and [current] are scratch rows, each at least `b.length + 1`
/// long. The caller owns them so that one search allocates them once, not
/// once per candidate.
int _editDistance(
  String a,
  String b,
  int maximum,
  List<int> previous,
  List<int> current,
) {
  for (var j = 0; j <= b.length; j++) {
    previous[j] = j;
  }
  for (var i = 1; i <= a.length; i++) {
    final unit = a.codeUnitAt(i - 1);
    current[0] = i;
    var smallest = i;
    for (var j = 1; j <= b.length; j++) {
      var cost = previous[j - 1] + (unit == b.codeUnitAt(j - 1) ? 0 : 1);
      if (previous[j] + 1 < cost) cost = previous[j] + 1;
      if (current[j - 1] + 1 < cost) cost = current[j - 1] + 1;
      current[j] = cost;
      if (cost < smallest) smallest = cost;
    }
    if (smallest > maximum) return maximum + 1;
    final swap = previous;
    previous = current;
    current = swap;
  }
  return previous[b.length];
}

/// How many edits a fuzzy match may be away, by query length.
int _tolerance(String queryKey) {
  if (queryKey.length < 4) return 0;
  return queryKey.length < 8 ? 1 : 2;
}

final class _Hit<T extends Location> {
  _Hit(this.rank, this.distance, this.level, this.key, this.record);

  final int rank;
  final int distance;
  final int level;
  final String key;
  final T record;
}

/// Implements the ranking in the API contract. [indexes] are in level order.
List<T> search<T extends Location>(
  List<Index<T>> indexes,
  String query,
  String? within,
  int? limit,
  bool fuzzy,
) {
  _checkLimit(limit);
  final q = searchKey(query);
  if (q.isEmpty) return [];
  final allowed = fuzzy ? _tolerance(q) : 0;
  final laterWord = ' $q';
  // Only names within `allowed` characters of the query's length are
  // compared, so this is as long as a row can get.
  final previous = List<int>.filled(q.length + allowed + 1, 0);
  final current = List<int>.filled(q.length + allowed + 1, 0);

  final hits = <_Hit<T>>[];
  for (var level = 0; level < indexes.length; level++) {
    final index = indexes[level];
    for (var i = 0; i < index.keys.length; i++) {
      final record = index.records[i];
      if (within != null && !isWithin(record, within)) continue;
      final key = index.keys[i];
      final int rank;
      var distance = 0;
      if (key == q) {
        rank = 0;
      } else if (key.startsWith(q)) {
        rank = 1;
      } else if (key.contains(laterWord)) {
        rank = 2;
      } else if (key.contains(q)) {
        rank = 3;
      } else if (allowed > 0 && (key.length - q.length).abs() <= allowed) {
        distance = _editDistance(q, key, allowed, previous, current);
        if (distance > allowed) continue;
        rank = 4;
      } else {
        continue;
      }
      hits.add(_Hit(rank, distance, level, key, record));
    }
  }
  // Rank, then edit distance, then level, then name order. Identifiers are
  // unique, so the order is total and does not depend on the sort being stable.
  hits.sort((a, b) {
    var order = a.rank - b.rank;
    if (order == 0) order = a.distance - b.distance;
    if (order == 0) order = a.level - b.level;
    if (order == 0) order = a.key.compareTo(b.key);
    if (order == 0) order = a.record.id.compareTo(b.record.id);
    return order;
  });
  final count = limit == null || limit > hits.length ? hits.length : limit;
  return [for (var i = 0; i < count; i++) hits[i].record];
}

/// Returns the single record with this name, `null` if there is none, and
/// throws [AmbiguousNameException] if there are several.
T? findByName<T extends Location>(Index<T> index, String name, String? within) {
  final key = searchKey(name);
  if (key.isEmpty) return null;
  // Keys are sorted: binary search for the first one equal to `key`.
  var low = 0;
  var high = index.keys.length;
  while (low < high) {
    final middle = (low + high) >> 1;
    if (index.keys[middle].compareTo(key) < 0) {
      low = middle + 1;
    } else {
      high = middle;
    }
  }
  final matches = <T>[];
  for (var i = low; i < index.keys.length && index.keys[i] == key; i++) {
    final record = index.records[i];
    if (within == null || isWithin(record, within)) matches.add(record);
  }
  if (matches.length > 1) throw AmbiguousNameException(name, matches);
  return matches.isEmpty ? null : matches.first;
}
