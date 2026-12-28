// The record types: immutable values with canonical JSON.

import 'dart:convert';

import 'package:tanzania_geo/tanzania_geo.dart';
import 'package:test/test.dart';

void main() {
  const region = Region(id: 'TZ-REG-ARUSHA', name: 'Arusha');
  const district = District(
      id: 'TZ-DIS-ARUSHA-ARUMERU', name: 'Arumeru', regionId: 'TZ-REG-ARUSHA');
  const ward = Ward(
    id: 'TZ-WRD-ARUSHA-ARUMERU-AKHERI',
    name: 'Akheri',
    districtId: 'TZ-DIS-ARUSHA-ARUMERU',
    regionId: 'TZ-REG-ARUSHA',
  );

  test('the three levels', () {
    expect(LocationLevel.values,
        [LocationLevel.region, LocationLevel.district, LocationLevel.ward]);
    expect(LocationLevel.values.map((level) => level.name),
        ['region', 'district', 'ward']);
    expect(region.level, LocationLevel.region);
    expect(district.level, LocationLevel.district);
    expect(ward.level, LocationLevel.ward);
  });

  test('fields', () {
    expect(region.countryCode, 'TZ');
    expect(region.parentId, isNull);
    expect(district.parentId, district.regionId);
    expect(ward.parentId, ward.districtId);
    expect(ward.countryCode, 'TZ');
  });

  test('toJson uses the canonical field names, in the canonical order', () {
    expect(
      jsonEncode(region),
      '{"id":"TZ-REG-ARUSHA","name":"Arusha","level":"region",'
      '"country_code":"TZ","parent_id":null}',
    );
    expect(
      jsonEncode(district),
      '{"id":"TZ-DIS-ARUSHA-ARUMERU","name":"Arumeru","level":"district",'
      '"country_code":"TZ","parent_id":"TZ-REG-ARUSHA",'
      '"region_id":"TZ-REG-ARUSHA"}',
    );
    expect(
      jsonEncode(ward),
      '{"id":"TZ-WRD-ARUSHA-ARUMERU-AKHERI","name":"Akheri","level":"ward",'
      '"country_code":"TZ","parent_id":"TZ-DIS-ARUSHA-ARUMERU",'
      '"district_id":"TZ-DIS-ARUSHA-ARUMERU","region_id":"TZ-REG-ARUSHA"}',
    );
    expect(jsonEncode(TanzaniaGeo.getRegions()), startsWith('[{"id":"TZ-REG-'));
  });

  test('toJson returns a new map each time', () {
    region.toJson()['name'] = 'changed';
    expect(region.toJson()['name'], 'Arusha');
  });

  test('records compare by value', () {
    expect(region, TanzaniaGeo.getRegionById(region.id));
    expect(district, TanzaniaGeo.getDistrictById(district.id));
    expect(ward, TanzaniaGeo.getWardById(ward.id));
    expect(region.hashCode, TanzaniaGeo.getRegionById(region.id).hashCode);
    expect(ward.hashCode, TanzaniaGeo.getWardById(ward.id).hashCode);

    expect(region, isNot(Region(id: region.id, name: 'Arusa')));
    expect(region, isNot(Region(id: 'TZ-REG-X', name: region.name)));
    expect(
        district,
        isNot(District(
            id: district.id, name: district.name, regionId: 'TZ-REG-MARA')));
    expect(
      ward,
      isNot(Ward(
          id: ward.id,
          name: ward.name,
          districtId: 'other',
          regionId: ward.regionId)),
    );
    expect(
      ward,
      isNot(Ward(
          id: ward.id,
          name: ward.name,
          districtId: ward.districtId,
          regionId: 'other')),
    );
  });

  test('records of different levels are never equal', () {
    const sameFields = District(
        id: 'TZ-REG-ARUSHA', name: 'Arusha', regionId: 'TZ-REG-ARUSHA');
    final Location other = sameFields;
    expect(region == other, false);
    expect({region, sameFields}, hasLength(2));
  });

  test('records work as map keys and in sets', () {
    final everything = TanzaniaGeo.getAllLocations();
    expect(everything.toSet(), hasLength(everything.length));
    final population = {ward: 1};
    expect(population[TanzaniaGeo.getWardById(ward.id)], 1);
  });

  test('toString names the level, the identifier and the name', () {
    expect(region.toString(), 'Region(TZ-REG-ARUSHA, Arusha)');
    expect(district.toString(), 'District(TZ-DIS-ARUSHA-ARUMERU, Arumeru)');
    expect(ward.toString(), 'Ward(TZ-WRD-ARUSHA-ARUMERU-AKHERI, Akheri)');
  });

  test('Location is sealed: a switch over the three classes is complete', () {
    String describe(Location location) => switch (location) {
          Region() => 'region ${location.name}',
          District(:final regionId) => 'district in $regionId',
          Ward(:final districtId) => 'ward in $districtId',
        };
    expect(describe(region), 'region Arusha');
    expect(describe(district), 'district in TZ-REG-ARUSHA');
    expect(describe(ward), 'ward in TZ-DIS-ARUSHA-ARUMERU');
  });

  test('DatasetInfo and RecordCounts are values too', () {
    final info = TanzaniaGeo.getDatasetInfo();
    expect(info, TanzaniaGeo.getDatasetInfo());
    expect(info.hashCode, TanzaniaGeo.getDatasetInfo().hashCode);
    expect(
      info,
      const DatasetInfo(
        datasetVersion: '0.1.0',
        schemaVersion: '1.0.0',
        contractVersion: '1.0.0',
        countryCode: 'TZ',
        recordCounts: RecordCounts(regions: 31, districts: 154, wards: 4080),
      ),
    );
    expect(
      info,
      isNot(const DatasetInfo(
        datasetVersion: '0.2.0',
        schemaVersion: '1.0.0',
        contractVersion: '1.0.0',
        countryCode: 'TZ',
        recordCounts: RecordCounts(regions: 31, districts: 154, wards: 4080),
      )),
    );
    expect(
      jsonEncode(info),
      '{"dataset_version":"0.1.0","schema_version":"1.0.0",'
      '"contract_version":"1.0.0","country_code":"TZ",'
      '"record_counts":{"regions":31,"districts":154,"wards":4080}}',
    );
    expect(info.recordCounts.toString(),
        'RecordCounts(regions: 31, districts: 154, wards: 4080)');
    expect(info.toString(), contains('dataset 0.1.0'));
    expect(const RecordCounts(regions: 1, districts: 2, wards: 3),
        isNot(const RecordCounts(regions: 1, districts: 2, wards: 4)));
  });

  test('exceptions can be created and described', () {
    const plain = TanzaniaGeoException('something');
    expect(plain.message, 'something');
    expect(plain.toString(), 'TanzaniaGeoException: something');
    final none = AmbiguousNameException('x', const []);
    expect(none.message, startsWith('0 locations are named "x".'));
    final two = AmbiguousNameException('Arusha', [district, district]);
    expect(two.message, startsWith('2 districts are named "Arusha".'));
  });
}
