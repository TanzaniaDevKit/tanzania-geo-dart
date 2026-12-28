// The decoder of the embedded data, including the one form of record that the
// current dataset happens not to contain.

import 'package:tanzania_geo/src/store.dart';
import 'package:test/test.dart';

void main() {
  test('an identifier is the prefix followed by the stored tail', () {
    expect(
      decodeGroup('AKHERI|Akheri;AMBURENI|Ambureni', 'TZ-WRD-ARUSHA-ARUMERU-')
          .toList(),
      [
        ('TZ-WRD-ARUSHA-ARUMERU-AKHERI', 'Akheri'),
        ('TZ-WRD-ARUSHA-ARUMERU-AMBURENI', 'Ambureni'),
      ],
    );
  });

  test('an identifier stored whole (=ID) is used as it is', () {
    // After a rename an identifier stays frozen and may no longer follow its
    // parent's. The generator then stores it whole.
    expect(
      decodeGroup('=TZ-WRD-OLD-PLACE-NAME|New Name;B|Bee', 'TZ-WRD-X-Y-')
          .toList(),
      [('TZ-WRD-OLD-PLACE-NAME', 'New Name'), ('TZ-WRD-X-Y-B', 'Bee')],
    );
  });

  test('a name keeps everything after the first bar', () {
    expect(decodeGroup("A|Ng'apa (\"B\") No.5/6", 'P-').single,
        ('P-A', "Ng'apa (\"B\") No.5/6"));
  });

  test('an empty group holds no records', () {
    expect(decodeGroup('', 'TZ-DIS-X-'), isEmpty);
  });

  test('the three indexes are consistent with each other', () {
    expect(regions.records, hasLength(31));
    expect(regions.keys, hasLength(31));
    expect(regions.byId, hasLength(31));
    expect(districts.records, hasLength(154));
    expect(wards.records, hasLength(4080));
    for (final index in [regions, districts, wards]) {
      expect(index.keys, [...index.keys]..sort());
      for (final record in index.records) {
        expect(index.byId[record.id], same(record));
      }
      expect(() => index.records.removeLast(), throwsUnsupportedError);
      expect(() => index.keys.removeLast(), throwsUnsupportedError);
    }
  });

  test('children are grouped in name order; an unknown parent has none', () {
    expect(districtsIn('TZ-REG-ARUSHA').map((d) => d.name),
        ['Arumeru', 'Arusha', 'Karatu', 'Longido', 'Monduli', 'Ngorongoro']);
    expect(wardsInDistrict('TZ-DIS-ARUSHA-ARUMERU'), hasLength(53));
    expect(wardsInRegion('TZ-REG-ARUSHA').length,
        greaterThan(wardsInDistrict('TZ-DIS-ARUSHA-ARUMERU').length));
    expect(districtsIn('nothing'), isEmpty);
    expect(wardsInDistrict('nothing'), isEmpty);
    expect(wardsInRegion('nothing'), isEmpty);
    expect(locationById('nothing'), isNull);
  });
}
