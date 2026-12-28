// Checks search and name lookup against a second implementation written here
// in the most direct way the API contract can be read: no early exits, no
// length filter, no binary search. Roughly two thousand calls, built from the
// dataset itself, must give identical results.
@Timeout(Duration(minutes: 10)) // compiled to JavaScript this takes a while
library;

import 'package:tanzania_geo/tanzania_geo.dart';
import 'package:test/test.dart';

/// Levenshtein distance, the textbook full table.
int editDistance(String a, String b) {
  final table = [
    for (var i = 0; i <= a.length; i++)
      [for (var j = 0; j <= b.length; j++) i == 0 ? j : (j == 0 ? i : 0)],
  ];
  for (var i = 1; i <= a.length; i++) {
    for (var j = 1; j <= b.length; j++) {
      final substitution = table[i - 1][j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1);
      final deletion = table[i - 1][j] + 1;
      final insertion = table[i][j - 1] + 1;
      table[i][j] = [substitution, deletion, insertion].reduce(
        (x, y) => x < y ? x : y,
      );
    }
  }
  return table[a.length][b.length];
}

bool inside(Location record, String ancestorId) =>
    TanzaniaGeo.getLocationHierarchy(record.id)!
        .any((step) => step.id == ancestorId && step.id != record.id);

List<String> referenceSearch(
  List<Location> candidates,
  String query, {
  String? within,
  int? limit,
  bool fuzzy = false,
}) {
  final q = TanzaniaGeo.searchKey(query);
  if (q.isEmpty) return [];
  final tolerance = q.length < 4 ? 0 : (q.length < 8 ? 1 : 2);
  final hits = <(int, int, int, String, String)>[];
  for (final record in candidates) {
    if (within != null && !inside(record, within)) continue;
    final k = TanzaniaGeo.searchKey(record.name);
    var distance = 0;
    final int rank;
    if (k == q) {
      rank = 0;
    } else if (k.startsWith(q)) {
      rank = 1;
    } else if (k.contains(' $q')) {
      rank = 2;
    } else if (k.contains(q)) {
      rank = 3;
    } else if (fuzzy && (distance = editDistance(q, k)) <= tolerance) {
      rank = 4;
    } else {
      continue;
    }
    hits.add((rank, distance, record.level.index, k, record.id));
  }
  hits.sort((a, b) {
    for (final order in [
      a.$1 - b.$1,
      a.$2 - b.$2,
      a.$3 - b.$3,
      a.$4.compareTo(b.$4),
      a.$5.compareTo(b.$5),
    ]) {
      if (order != 0) return order;
    }
    return 0;
  });
  final ids = [for (final hit in hits) hit.$5];
  return limit == null || limit >= ids.length ? ids : ids.sublist(0, limit);
}

List<String> ids(List<Location> records) => [for (final r in records) r.id];

void main() {
  final everything = TanzaniaGeo.getAllLocations();
  // Every 29th record: 148 names spread over all three levels.
  final sample = [
    for (var i = 0; i < everything.length; i += 29) everything[i],
  ];

  /// Queries a person might type for [name]: the whole of it, its start, its
  /// end, a middle piece, and three kinds of typing mistake.
  List<String> queriesFor(String name) {
    final middle = name.length ~/ 2;
    return {
      name,
      name.substring(0, name.length < 3 ? name.length : 3),
      name.substring(name.length < 4 ? 0 : name.length - 4),
      name.substring(middle ~/ 2, middle + 1),
      name.substring(0, middle) + name.substring(middle + 1), // one missing
      '${name.substring(0, middle)}x${name.substring(middle)}', // one extra
      '${name.substring(0, middle)}q${name.substring(middle + 1)}', // one wrong
      'z$name', // a wrong start
    }.toList();
  }

  test('searchLocations, plain and fuzzy', () {
    var calls = 0;
    for (final record in sample) {
      for (final query in queriesFor(record.name)) {
        for (final fuzzy in [false, true]) {
          expect(
            ids(TanzaniaGeo.searchLocations(query, fuzzy: fuzzy)),
            referenceSearch(everything, query, fuzzy: fuzzy),
            reason: 'searchLocations("$query", fuzzy: $fuzzy)',
          );
          calls++;
        }
      }
    }
    expect(calls, greaterThan(2000));
  });

  test('each level, with within and limit', () {
    final regions = TanzaniaGeo.getRegions();
    final districts = TanzaniaGeo.getDistricts();
    final wards = TanzaniaGeo.getWards();
    for (var i = 0; i < sample.length; i += 3) {
      final record = sample[i];
      final path = TanzaniaGeo.getLocationHierarchy(record.id)!;
      for (final within in [path.first.id, path[path.length ~/ 2].id]) {
        for (final query in queriesFor(record.name).take(5)) {
          for (final limit in [null, 1, 4]) {
            const fuzzy = true;
            final reason = '"$query" within $within limit $limit';
            expect(
              ids(TanzaniaGeo.searchRegions(query,
                  within: within, limit: limit, fuzzy: fuzzy)),
              referenceSearch(regions, query,
                  within: within, limit: limit, fuzzy: fuzzy),
              reason: 'regions $reason',
            );
            expect(
              ids(TanzaniaGeo.searchDistricts(query,
                  within: within, limit: limit, fuzzy: fuzzy)),
              referenceSearch(districts, query,
                  within: within, limit: limit, fuzzy: fuzzy),
              reason: 'districts $reason',
            );
            expect(
              ids(TanzaniaGeo.searchWards(query,
                  within: within, limit: limit, fuzzy: fuzzy)),
              referenceSearch(wards, query,
                  within: within, limit: limit, fuzzy: fuzzy),
              reason: 'wards $reason',
            );
            expect(
              ids(TanzaniaGeo.searchLocations(query,
                  within: within, limit: limit, fuzzy: fuzzy)),
              referenceSearch(everything, query,
                  within: within, limit: limit, fuzzy: fuzzy),
              reason: 'locations $reason',
            );
          }
        }
      }
    }
  });

  test('lookup by name: one match, none, or every match in name order', () {
    final wards = TanzaniaGeo.getWards();
    final byKey = <String, List<Ward>>{};
    for (final ward in wards) {
      (byKey[TanzaniaGeo.searchKey(ward.name)] ??= []).add(ward);
    }
    for (final group in byKey.values) {
      final name = group.first.name;
      if (group.length == 1) {
        expect(TanzaniaGeo.getWardByName(name), group.single, reason: name);
      } else {
        expect(
          () => TanzaniaGeo.getWardByName(name),
          throwsA(isA<AmbiguousNameException>().having(
            (e) => ids(e.matches),
            'matches',
            ids(group), // getWards() is already in name order
          )),
          reason: name,
        );
      }
    }
    expect(byKey.values.where((group) => group.length > 1).length, 246);
  });
}
