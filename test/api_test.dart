// Every public operation, with the Dart-specific behaviour the shared
// fixtures cannot express: types, list ownership, exceptions.

import 'package:tanzania_geo/tanzania_geo.dart';
import 'package:test/test.dart';

const arusha = 'TZ-REG-ARUSHA';
const arumeru = 'TZ-DIS-ARUSHA-ARUMERU';
const akheri = 'TZ-WRD-ARUSHA-ARUMERU-AKHERI';

List<String> names(Iterable<Location> records) =>
    [for (final record in records) record.name];

List<String> ids(Iterable<Location> records) =>
    [for (final record in records) record.id];

/// Name order as the contract defines it, computed independently.
List<String> inNameOrder(List<Location> records) {
  final sorted = [...records]..sort((a, b) {
      final byKey = TanzaniaGeo.searchKey(a.name)
          .compareTo(TanzaniaGeo.searchKey(b.name));
      return byKey != 0 ? byKey : a.id.compareTo(b.id);
    });
  return ids(sorted);
}

void main() {
  test('the package version', () {
    expect(TanzaniaGeo.version, '0.1.0');
  });

  group('regions', () {
    test('getRegions', () {
      final List<Region> regions = TanzaniaGeo.getRegions();
      expect(regions, hasLength(31));
      expect(regions.first.name, 'Arusha');
      expect(regions.last.name, 'Tanga');
      expect(ids(regions), inNameOrder(regions));
    });

    test('getRegionById', () {
      final Region? region = TanzaniaGeo.getRegionById(arusha);
      expect(region, const Region(id: arusha, name: 'Arusha'));
      expect(TanzaniaGeo.getRegionById('TZ-REG-NOWHERE'), isNull);
      expect(TanzaniaGeo.getRegionById('tz-reg-arusha'), isNull);
      expect(TanzaniaGeo.getRegionById(' $arusha'), isNull);
      expect(TanzaniaGeo.getRegionById(''), isNull);
      expect(TanzaniaGeo.getRegionById(arumeru), isNull, reason: 'a district');
    });

    test('getRegionByName', () {
      expect(TanzaniaGeo.getRegionByName('Arusha')?.id, arusha);
      expect(TanzaniaGeo.getRegionByName('  ARUSHA ')?.id, arusha);
      expect(
          TanzaniaGeo.getRegionByName('dar-es-salaam')?.name, 'Dar es Salaam');
      expect(TanzaniaGeo.getRegionByName('Arush'), isNull);
      expect(TanzaniaGeo.getRegionByName(''), isNull);
      expect(TanzaniaGeo.getRegionByName('Arumeru'), isNull);
    });

    test('searchRegions', () {
      final List<Region> found = TanzaniaGeo.searchRegions('ma');
      expect(names(found), [
        'Manyara', 'Mara', // start with "ma"
        'Mjini Magharibi', // a later word starts with it
        'Dodoma', 'Kigoma', 'Kilimanjaro', 'Ruvuma', // contain it
      ]);
      expect(names(TanzaniaGeo.searchRegions('ma', limit: 2)),
          ['Manyara', 'Mara']);
      expect(names(TanzaniaGeo.searchRegions('morogro', fuzzy: true)),
          ['Morogoro']);
      expect(TanzaniaGeo.searchRegions('morogro'), isEmpty);
      expect(TanzaniaGeo.searchRegions('a', within: arusha), isEmpty,
          reason: 'a region is inside nothing');
    });
  });

  group('districts', () {
    test('getDistricts', () {
      final List<District> districts = TanzaniaGeo.getDistricts();
      expect(districts, hasLength(154));
      expect(ids(districts), inNameOrder(districts));
    });

    test('getDistrictById', () {
      final District? district = TanzaniaGeo.getDistrictById(arumeru);
      expect(district,
          const District(id: arumeru, name: 'Arumeru', regionId: arusha));
      expect(TanzaniaGeo.getDistrictById(arusha), isNull, reason: 'a region');
      expect(TanzaniaGeo.getDistrictById('nothing'), isNull);
    });

    test('getDistrictByName', () {
      expect(TanzaniaGeo.getDistrictByName('arumeru')?.id, arumeru);
      expect(TanzaniaGeo.getDistrictByName('Arumeru', within: arusha)?.id,
          arumeru);
      expect(TanzaniaGeo.getDistrictByName('Arumeru', within: 'TZ-REG-MARA'),
          isNull);
      expect(TanzaniaGeo.getDistrictByName('Nowhere'), isNull);
    });

    test('getDistrictsByRegion', () {
      final List<District> districts = TanzaniaGeo.getDistrictsByRegion(arusha);
      expect(names(districts),
          ['Arumeru', 'Arusha', 'Karatu', 'Longido', 'Monduli', 'Ngorongoro']);
      expect(districts.every((district) => district.regionId == arusha), true);
      expect(TanzaniaGeo.getDistrictsByRegion('TZ-REG-NOWHERE'), isEmpty);
      expect(TanzaniaGeo.getDistrictsByRegion(arumeru), isEmpty);
      expect(TanzaniaGeo.getDistrictsByRegion(''), isEmpty);
    });

    test('searchDistricts', () {
      final List<District> found =
          TanzaniaGeo.searchDistricts('aru', within: arusha);
      expect(names(found), ['Arumeru', 'Arusha']);
      expect(
          TanzaniaGeo.searchDistricts('aru', within: 'TZ-REG-MARA'), isEmpty);
    });
  });

  group('wards', () {
    test('getWards', () {
      final List<Ward> wards = TanzaniaGeo.getWards();
      expect(wards, hasLength(4080));
      expect(ids(wards), inNameOrder(wards));
    });

    test('getWardById', () {
      final Ward? ward = TanzaniaGeo.getWardById(akheri);
      expect(
        ward,
        const Ward(
            id: akheri, name: 'Akheri', districtId: arumeru, regionId: arusha),
      );
      expect(TanzaniaGeo.getWardById(arumeru), isNull, reason: 'a district');
      expect(TanzaniaGeo.getWardById('nothing'), isNull);
    });

    test('getWardByName', () {
      expect(TanzaniaGeo.getWardByName('Akheri')?.id, akheri);
      expect(
        TanzaniaGeo.getWardByName('Majengo', within: 'TZ-DIS-TANGA-TANGA')?.id,
        'TZ-WRD-TANGA-TANGA-MAJENGO',
      );
      expect(TanzaniaGeo.getWardByName('Akheri', within: arusha)?.id, akheri);
      expect(
          TanzaniaGeo.getWardByName('Akheri', within: 'TZ-REG-MARA'), isNull);
      expect(TanzaniaGeo.getWardByName('Akheri', within: ''), isNull);
    });

    test('getWardByName ignores apostrophes, which can make names collide', () {
      // Ng'apa (Lindi) and Ngapa (Tunduru) are one name to a lookup.
      expect(
        () => TanzaniaGeo.getWardByName("Ng'apa"),
        throwsA(isA<AmbiguousNameException>().having(
          (e) => [for (final match in e.matches) match.name],
          'names',
          ["Ng'apa", 'Ngapa'],
        )),
      );
      expect(
          TanzaniaGeo.getWardByName('NGAPA', within: 'TZ-DIS-LINDI-LINDI')
              ?.name,
          "Ng'apa");
      expect(TanzaniaGeo.getWardByName('ng’apa', within: 'TZ-REG-RUVUMA')?.name,
          'Ngapa');
    });

    test('getWardsByDistrict', () {
      final List<Ward> wards = TanzaniaGeo.getWardsByDistrict(arumeru);
      expect(wards, hasLength(53));
      expect(wards.first.id, akheri);
      expect(ids(wards), inNameOrder(wards));
      expect(wards.every((ward) => ward.districtId == arumeru), true);
      expect(TanzaniaGeo.getWardsByDistrict(arusha), isEmpty);
      expect(TanzaniaGeo.getWardsByDistrict('nothing'), isEmpty);
    });

    test('getWardsByRegion', () {
      final List<Ward> wards = TanzaniaGeo.getWardsByRegion(arusha);
      expect(wards.every((ward) => ward.regionId == arusha), true);
      expect(ids(wards), inNameOrder(wards));
      expect(
        wards.length,
        TanzaniaGeo.getDistrictsByRegion(arusha)
            .map((d) => TanzaniaGeo.getWardsByDistrict(d.id).length)
            .reduce((a, b) => a + b),
      );
      expect(TanzaniaGeo.getWardsByRegion(arumeru), isEmpty);
    });

    test('searchWards', () {
      final List<Ward> found = TanzaniaGeo.searchWards('kariako',
          within: 'TZ-REG-DAR-ES-SALAAM', limit: 5, fuzzy: true);
      expect(ids(found), ['TZ-WRD-DAR-ES-SALAAM-ILALA-KARIAKOO']);
      expect(
        TanzaniaGeo.searchWards('majengo')
            .every((ward) => ward.name.contains('Majengo')),
        true,
      );
    });
  });

  group('any level', () {
    test('getAllLocations', () {
      final List<Location> all = TanzaniaGeo.getAllLocations();
      expect(all, hasLength(4265));
      expect(ids(all), [
        ...ids(TanzaniaGeo.getRegions()),
        ...ids(TanzaniaGeo.getDistricts()),
        ...ids(TanzaniaGeo.getWards()),
      ]);
    });

    test('getLocationById', () {
      expect(TanzaniaGeo.getLocationById(arusha), isA<Region>());
      expect(TanzaniaGeo.getLocationById(arumeru), isA<District>());
      expect(TanzaniaGeo.getLocationById(akheri), isA<Ward>());
      expect(TanzaniaGeo.getLocationById('nothing'), isNull);
      expect(TanzaniaGeo.getLocationById(akheri.toLowerCase()), isNull);
    });

    test('getParent', () {
      expect(TanzaniaGeo.getParent(akheri)?.id, arumeru);
      expect(TanzaniaGeo.getParent(arumeru)?.id, arusha);
      expect(TanzaniaGeo.getParent(arusha), isNull);
      expect(TanzaniaGeo.getParent('nothing'), isNull);
    });

    test('getChildren', () {
      expect(TanzaniaGeo.getChildren(arusha),
          TanzaniaGeo.getDistrictsByRegion(arusha));
      expect(TanzaniaGeo.getChildren(arumeru),
          TanzaniaGeo.getWardsByDistrict(arumeru));
      expect(TanzaniaGeo.getChildren(akheri), isEmpty);
      expect(TanzaniaGeo.getChildren('nothing'), isEmpty);
      // The result is a List<Location>, so a record of any level may be added.
      TanzaniaGeo.getChildren(arusha).add(TanzaniaGeo.getWardById(akheri)!);
    });

    test('getLocationHierarchy', () {
      expect(ids(TanzaniaGeo.getLocationHierarchy(akheri)!),
          [arusha, arumeru, akheri]);
      expect(
          ids(TanzaniaGeo.getLocationHierarchy(arumeru)!), [arusha, arumeru]);
      expect(ids(TanzaniaGeo.getLocationHierarchy(arusha)!), [arusha]);
      expect(TanzaniaGeo.getLocationHierarchy('nothing'), isNull);
    });

    test('every record: parent, children and hierarchy agree', () {
      for (final record in TanzaniaGeo.getAllLocations()) {
        final path = TanzaniaGeo.getLocationHierarchy(record.id)!;
        expect(path.last, record);
        expect(path.first, isA<Region>());
        expect(path, hasLength(record.level.index + 1));
        final parent = TanzaniaGeo.getParent(record.id);
        expect(parent?.id, record.parentId);
        if (parent != null) {
          expect(path[path.length - 2], parent);
          expect(TanzaniaGeo.getChildren(parent.id), contains(record));
        }
        expect(TanzaniaGeo.getLocationById(record.id), record);
      }
    });

    test('searchLocations', () {
      final List<Location> found = TanzaniaGeo.searchLocations('Morogoro');
      expect(found[0], isA<Region>());
      expect(found[1], isA<District>());
      expect(names(found.take(2)), ['Morogoro', 'Morogoro']);
      expect(names(TanzaniaGeo.searchLocations('morogro', fuzzy: true)),
          ['Morogoro', 'Morogoro']);
    });
  });

  group('search', () {
    test('ranks: exact, prefix, later word, substring', () {
      final seen = <int>{};
      for (final query in ['mara', 'moshi', 'tanga', 'ma']) {
        final q = TanzaniaGeo.searchKey(query);
        int rank(String key) => key == q
            ? 0
            : key.startsWith(q)
                ? 1
                : key.contains(' $q')
                    ? 2
                    : 3;
        final found = TanzaniaGeo.searchLocations(query);
        final keys = [for (final r in found) TanzaniaGeo.searchKey(r.name)];
        expect(keys.every((key) => key.contains(q)), true);
        final ranks = keys.map(rank).toList();
        expect(ranks, [...ranks]..sort(), reason: 'ranks never decrease');
        seen.addAll(ranks);
      }
      expect(seen, {0, 1, 2, 3}, reason: 'every rank occurs');
      expect(TanzaniaGeo.searchLocations('mara').first,
          const Region(id: 'TZ-REG-MARA', name: 'Mara'));
    });

    test('within one rank: regions, then districts, then wards', () {
      final exact = TanzaniaGeo.searchLocations('Arusha')
          .where((r) => TanzaniaGeo.searchKey(r.name) == 'arusha')
          .toList();
      final levels = [for (final r in exact) r.level.index];
      expect(levels, [...levels]..sort());
      expect(levels.first, 0);
    });

    test('an empty query finds nothing', () {
      expect(TanzaniaGeo.searchLocations(''), isEmpty);
      expect(TanzaniaGeo.searchLocations('   '), isEmpty);
      expect(TanzaniaGeo.searchLocations("'"), isEmpty);
      expect(TanzaniaGeo.searchLocations('日本', fuzzy: true), isEmpty);
    });

    test('within: an unknown or empty identifier matches nothing', () {
      expect(TanzaniaGeo.searchLocations('a', within: 'nothing'), isEmpty);
      expect(TanzaniaGeo.searchLocations('a', within: ''), isEmpty);
      expect(TanzaniaGeo.searchLocations('a', within: akheri), isEmpty);
    });

    test('within a region returns its districts and wards, not itself', () {
      final found = TanzaniaGeo.searchLocations('a', within: arusha);
      expect(found, isNotEmpty);
      expect(found.whereType<Region>(), isEmpty);
      for (final record in found) {
        expect(TanzaniaGeo.getLocationHierarchy(record.id)!.first.id, arusha);
      }
    });

    test('limit keeps the best matches, and may exceed the number found', () {
      final all = TanzaniaGeo.searchLocations('ma');
      expect(all.length, greaterThan(100));
      expect(TanzaniaGeo.searchLocations('ma', limit: 1), [all.first]);
      expect(TanzaniaGeo.searchLocations('ma', limit: 7), all.sublist(0, 7));
      expect(TanzaniaGeo.searchLocations('ma', limit: 1000000), all);
    });

    test('fuzzy: tolerance grows with the length of the query', () {
      // Fewer than 4 characters: no near-misses at all.
      expect(TanzaniaGeo.searchRegions('mra', fuzzy: true), isEmpty);
      // 4 to 7: one edit.
      expect(
          names(TanzaniaGeo.searchRegions('arusa', fuzzy: true)), ['Arusha']);
      expect(TanzaniaGeo.searchRegions('arsa', fuzzy: true), isEmpty);
      // 8 or more: two edits.
      expect(names(TanzaniaGeo.searchRegions('kilimanjro', fuzzy: true)),
          ['Kilimanjaro']);
      expect(names(TanzaniaGeo.searchRegions('kilmanjro', fuzzy: true)),
          ['Kilimanjaro']);
      expect(TanzaniaGeo.searchRegions('klmanjro', fuzzy: true), isEmpty);
    });

    test('fuzzy adds near-misses after every ordinary match', () {
      final plain = TanzaniaGeo.searchLocations('kibaha');
      final fuzzy = TanzaniaGeo.searchLocations('kibaha', fuzzy: true);
      expect(fuzzy.sublist(0, plain.length), plain);
      expect(fuzzy.length, greaterThan(plain.length));
    });
  });

  group('invalid limit', () {
    final searches = <String, void Function(int)>{
      'searchRegions': (n) => TanzaniaGeo.searchRegions('a', limit: n),
      'searchDistricts': (n) => TanzaniaGeo.searchDistricts('a', limit: n),
      'searchWards': (n) => TanzaniaGeo.searchWards('a', limit: n),
      'searchLocations': (n) => TanzaniaGeo.searchLocations('a', limit: n),
    };
    for (final MapEntry(key: name, value: search) in searches.entries) {
      test('$name throws RangeError for 0 and below', () {
        for (final limit in [0, -1, -1000]) {
          expect(
            () => search(limit),
            throwsA(isA<RangeError>()
                .having((e) => e.name, 'name', 'limit')
                .having((e) => e.invalidValue, 'invalidValue', limit)
                .having((e) => e.start, 'start', 1)),
          );
        }
        search(1);
      });
    }

    test('it is an ArgumentError, and is thrown even for an empty query', () {
      expect(() => TanzaniaGeo.searchWards('', limit: 0), throwsArgumentError);
      expect(
          () => TanzaniaGeo.searchWards('zzzzzz', limit: 0), throwsRangeError);
    });

    test('null means no limit', () {
      expect(TanzaniaGeo.searchRegions('a', limit: null), hasLength(26));
    });
  });

  group('ambiguous names', () {
    test('a shared ward name throws, carrying every match in name order', () {
      try {
        TanzaniaGeo.getWardByName(' majengo ');
        fail('expected AmbiguousNameException');
      } on AmbiguousNameException catch (e) {
        expect(e.query, ' majengo ', reason: 'as given, not normalised');
        expect(e.matches, hasLength(20));
        expect(e.matches, everyElement(isA<Ward>()));
        expect(e.matches.every((ward) => ward.name == 'Majengo'), true);
        expect(ids(e.matches), [...ids(e.matches)]..sort());
        expect(
          e.message,
          '20 wards are named " majengo ". '
          'Pass within: to choose one, or read exception.matches.',
        );
        expect(e.toString(), 'AmbiguousNameException: ${e.message}');
        expect(() => e.matches.add(e.matches.first), throwsUnsupportedError);
      }
    });

    test('it is a TanzaniaGeoException and an Exception, not an Error', () {
      expect(
        () => TanzaniaGeo.getWardByName('Majengo'),
        throwsA(allOf(
          isA<AmbiguousNameException>(),
          isA<TanzaniaGeoException>(),
          isA<Exception>(),
          isNot(isA<Error>()),
        )),
      );
    });

    test('within a region the name may still be ambiguous', () {
      final byRegion = <String, int>{};
      for (final ward in TanzaniaGeo.searchWards('Majengo')
          .where((ward) => ward.name == 'Majengo')) {
        byRegion[ward.regionId] = (byRegion[ward.regionId] ?? 0) + 1;
      }
      final shared = byRegion.entries.firstWhere((entry) => entry.value > 1);
      final single = byRegion.entries.firstWhere((entry) => entry.value == 1);
      expect(
        () => TanzaniaGeo.getWardByName('Majengo', within: shared.key),
        throwsA(isA<AmbiguousNameException>()
            .having((e) => e.matches, 'matches', hasLength(shared.value))),
      );
      expect(TanzaniaGeo.getWardByName('Majengo', within: single.key)?.regionId,
          single.key);
    });

    test('a district name shared between regions', () {
      final byKey = <String, List<District>>{};
      for (final district in TanzaniaGeo.getDistricts()) {
        (byKey[TanzaniaGeo.searchKey(district.name)] ??= []).add(district);
      }
      final shared = byKey.values.where((group) => group.length > 1);
      for (final group in shared) {
        expect(() => TanzaniaGeo.getDistrictByName(group.first.name),
            throwsA(isA<AmbiguousNameException>()));
        for (final district in group) {
          expect(
            TanzaniaGeo.getDistrictByName(district.name,
                within: district.regionId),
            district,
          );
        }
      }
    });

    test('every ward is found by name within its own district', () {
      for (final ward in TanzaniaGeo.getWards()) {
        expect(
            TanzaniaGeo.getWardByName(ward.name, within: ward.districtId), ward,
            reason: ward.id);
      }
    });

    test(
        '244 ward names occur in more than one district; 246 as a lookup '
        'sees them', () {
      final byName = <String, Set<String>>{};
      final byKey = <String, Set<String>>{};
      for (final ward in TanzaniaGeo.getWards()) {
        (byName[ward.name] ??= {}).add(ward.districtId);
        (byKey[TanzaniaGeo.searchKey(ward.name)] ??= {}).add(ward.districtId);
      }
      expect(byName.values.where((d) => d.length > 1), hasLength(244));
      expect(byKey.values.where((d) => d.length > 1), hasLength(246));
      expect(byName['Majengo'], hasLength(20));
    });
  });

  group('lists belong to the caller', () {
    test('changing a returned list changes nothing else', () {
      final calls = <List<Location> Function()>[
        TanzaniaGeo.getRegions,
        TanzaniaGeo.getDistricts,
        TanzaniaGeo.getWards,
        TanzaniaGeo.getAllLocations,
        () => TanzaniaGeo.getDistrictsByRegion(arusha),
        () => TanzaniaGeo.getWardsByDistrict(arumeru),
        () => TanzaniaGeo.getWardsByRegion(arusha),
        () => TanzaniaGeo.getChildren(arusha),
        () => TanzaniaGeo.getChildren(arumeru),
        () => TanzaniaGeo.getLocationHierarchy(akheri)!,
        () => TanzaniaGeo.searchLocations('arusha'),
      ];
      for (final call in calls) {
        final before = ids(call());
        call()
          ..removeLast()
          ..shuffle()
          ..clear();
        expect(ids(call()), before);
        expect(identical(call(), call()), false);
      }
    });

    test('an empty result is also a new, modifiable list', () {
      final empty = <List<Location> Function()>[
        () => TanzaniaGeo.getDistrictsByRegion('nothing'),
        () => TanzaniaGeo.getWardsByDistrict('nothing'),
        () => TanzaniaGeo.getWardsByRegion('nothing'),
        () => TanzaniaGeo.getChildren('nothing'),
        () => TanzaniaGeo.searchLocations(''),
        () => TanzaniaGeo.searchLocations('zzzzzzzz'),
      ];
      for (final call in empty) {
        expect(call(), isEmpty);
        call().length = 0;
        expect(identical(call(), call()), false);
      }
      TanzaniaGeo.getDistrictsByRegion('nothing')
          .add(TanzaniaGeo.getDistrictById(arumeru)!);
      expect(TanzaniaGeo.getDistrictsByRegion('nothing'), isEmpty);
    });
  });
}
