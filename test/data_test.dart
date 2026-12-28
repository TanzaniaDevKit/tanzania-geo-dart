// The embedded data must be exactly the canonical dataset: nothing added,
// lost or altered. Runs on every platform.

import 'package:tanzania_geo/src/generated/data.g.dart' as data;
import 'package:tanzania_geo/tanzania_geo.dart';
import 'package:test/test.dart';

import 'support/integrity.dart';

void main() {
  group('decoded records rebuild the canonical file, byte for byte', () {
    for (final MapEntry(key: file, value: load) in levels.entries) {
      test(file, () {
        expect(sha256Of(canonicalFile(load())), expectedSha256(file));
      });
    }

    test('the check used on devices agrees: nothing is corrupted', () {
      expect(corruptedFiles(), isEmpty);
    });

    test('and one changed letter would be noticed', () {
      final regions = TanzaniaGeo.getRegions();
      regions[0] = Region(id: regions[0].id, name: 'Arusa');
      expect(
        sha256Of(canonicalFile(regions)),
        isNot(data.canonicalSha256['regions.json']),
      );
    });
  });

  test('the checksums are the ones this dataset version was released with', () {
    // Pinned by hand: a new dataset is a deliberate change to these lines.
    expect(data.datasetVersion, '0.1.0');
    expect(data.canonicalSha256, {
      'regions.json':
          '843add5c703e7b1cd05be73d1f144fd569d446a76d43fbf717a4f545e20c423f',
      'districts.json':
          'e27db0b006ae22f7f967920b61fe606af2c641bca538a4b1df38a6fb593de187',
      'wards.json':
          'b754fc7f8f15e4413109e0a5a2e6039e206ab8fe680a135da4eedf872abfb32b',
    });
  });

  test('versions and counts', () {
    final info = TanzaniaGeo.getDatasetInfo();
    expect(info.datasetVersion, '0.1.0');
    expect(info.schemaVersion, '1.0.0');
    expect(info.contractVersion, '1.0.0');
    expect(info.countryCode, 'TZ');
    expect(info.recordCounts.regions, TanzaniaGeo.getRegions().length);
    expect(info.recordCounts.districts, TanzaniaGeo.getDistricts().length);
    expect(info.recordCounts.wards, TanzaniaGeo.getWards().length);
    expect(
      info.recordCounts,
      const RecordCounts(regions: 31, districts: 154, wards: 4080),
    );
    expect(TanzaniaGeo.getAllLocations(), hasLength(4265));
  });

  test('identifiers are unique, and every parent exists at the right level',
      () {
    final everything = TanzaniaGeo.getAllLocations();
    expect({for (final record in everything) record.id},
        hasLength(everything.length));
    for (final record in everything) {
      switch (record) {
        case Region():
          expect(record.parentId, isNull);
        case District():
          expect(record.parentId, record.regionId);
          expect(TanzaniaGeo.getRegionById(record.regionId), isNotNull);
        case Ward():
          expect(record.parentId, record.districtId);
          final district = TanzaniaGeo.getDistrictById(record.districtId);
          expect(district, isNotNull);
          expect(district!.regionId, record.regionId);
      }
    }
  });

  test(
      'identifiers use only A-Z, 0-9 and "-", so code unit order is code '
      'point order', () {
    final allowed = RegExp(r'^TZ-(REG|DIS|WRD)-[A-Z0-9]+(-[A-Z0-9]+)*$');
    for (final record in TanzaniaGeo.getAllLocations()) {
      expect(record.id, matches(allowed));
    }
  });

  test('every region has districts and every district has wards', () {
    for (final region in TanzaniaGeo.getRegions()) {
      expect(TanzaniaGeo.getDistrictsByRegion(region.id), isNotEmpty);
    }
    for (final district in TanzaniaGeo.getDistricts()) {
      expect(TanzaniaGeo.getWardsByDistrict(district.id), isNotEmpty);
    }
  });

  test('children partition each level exactly', () {
    final districts = [
      for (final region in TanzaniaGeo.getRegions())
        ...TanzaniaGeo.getDistrictsByRegion(region.id),
    ];
    expect(districts.toSet(), TanzaniaGeo.getDistricts().toSet());
    expect(districts, hasLength(154));

    final wards = [
      for (final district in TanzaniaGeo.getDistricts())
        ...TanzaniaGeo.getWardsByDistrict(district.id),
    ];
    expect(wards.toSet(), TanzaniaGeo.getWards().toSet());
    expect(wards, hasLength(4080));

    final wardsByRegion = [
      for (final region in TanzaniaGeo.getRegions())
        ...TanzaniaGeo.getWardsByRegion(region.id),
    ];
    expect(wardsByRegion.toSet(), TanzaniaGeo.getWards().toSet());
    expect(wardsByRegion, hasLength(4080));
  });

  test('the embedded data is plain ASCII source: names survive unchanged', () {
    // Names with the punctuation that occurs in the dataset.
    expect(TanzaniaGeo.getWards().map((ward) => ward.name),
        containsAll(<String>["Ng'apa", 'Dule "B"', 'Oljoro No.5']));
  });
}
