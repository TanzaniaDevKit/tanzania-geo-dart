# tanzania_geo

**Geographical data made simple.** Tanzania's regions, districts and wards as an
offline lookup library for Dart and Flutter.

Part of [**TanzaniaGeo**](https://github.com/TanzaniaDevKit), a free,
community-driven developer project that provides consistent, developer-friendly
geographical data for Tanzania. Created by Fikiri SM.

**Documentation:** <https://tanzaniadevkit.github.io/tanzania-geo-docs/sdk/dart> ·
[Data explorer](https://tanzaniadevkit.github.io/tanzania-geo-docs/explorer)

- 31 regions, 154 districts, 4,080 wards, embedded in the package
- Pure Dart with no dependencies: no Flutter plugin, no assets to declare, no
  database, no network
- Synchronous: no `await`, no loading state, nothing to initialise
- Immutable, null-safe records; a sealed class hierarchy the compiler can check
- The same answers as the JavaScript, Python and PHP SDKs

> **Status: 0.1.0 draft — not published to pub.dev.** Until the first release,
> install it from GitHub; see [Install](#install).
>
> This package provides **offline lookup**. It is not government verification or
> an official register of administrative areas; see
> [About the data](#about-the-data).

## Install

`tanzania_geo` is not on pub.dev yet. Until its first release, depend on the
GitHub repository. In `pubspec.yaml`:

```yaml
dependencies:
  tanzania_geo:
    git:
      url: https://github.com/TanzaniaDevKit/tanzania-geo-dart.git
```

```bash
dart pub get        # or: flutter pub get
```

That uses the current `main` branch. After the first release the command will
be:

```bash
dart pub add tanzania_geo        # or: flutter pub add tanzania_geo
```

## Quick start

```dart
import 'package:tanzania_geo/tanzania_geo.dart';

final regions = TanzaniaGeo.getRegions();
// [Region(TZ-REG-ARUSHA, Arusha), ...]   31, in name order

final districts = TanzaniaGeo.getDistrictsByRegion('TZ-REG-ARUSHA');
// Arumeru, Arusha, Karatu, Longido, Monduli, Ngorongoro

final wards = TanzaniaGeo.getWardsByDistrict('TZ-DIS-ARUSHA-ARUMERU');
// 53 wards, in name order

final results = TanzaniaGeo.searchLocations('Morogoro');
// the region Morogoro, then the district Morogoro

for (final region in regions) {
  print('${region.id} ${region.name}');
}
```

`dart run example/main.dart` runs a longer tour, and
[example/flutter_app](example/flutter_app) is a Flutter address form built on
these calls.

## Three rules

1. **Store `id`, not `name`.** Names can be corrected in a later release;
   identifiers do not change.
2. **Never parse an `id`.** It is opaque, and it is not a government code. Use
   `regionId`, `districtId` and `parentId`.
3. **Never identify a ward by name alone.** 244 ward names occur in more than
   one district; `Majengo` occurs in 20. A lookup by name finds 246 ambiguous,
   because it ignores apostrophes: `Kimanga` and `Kimang'a`, and `Ngapa` and
   `Ng'apa`, are different wards that it cannot tell apart.

## Records

| Class | Properties |
|---|---|
| `Region` | `id`, `name`, `level` (`LocationLevel.region`), `countryCode` (`'TZ'`), `parentId` (`null`) |
| `District` | `id`, `name`, `level`, `countryCode`, `parentId`, `regionId` |
| `Ward` | `id`, `name`, `level`, `countryCode`, `parentId`, `districtId`, `regionId` |

All three extend the sealed class `Location`, so `Location` is the type for "a
record of any level", and a `switch` over the three is checked for completeness:

```dart
String describe(Location location) => switch (location) {
      Region() => 'a region',
      District(:final regionId) => 'a district of $regionId',
      Ward(:final districtId) => 'a ward of $districtId',
    };
```

Records are immutable and compare by value, so they work in sets and as map
keys. Every list a method returns is a new list that you may sort, filter or
change.

`toJson()` uses the field names of the canonical dataset, so `jsonEncode` works
on a record or a list of records:

```dart
jsonEncode(TanzaniaGeo.getRegionById('TZ-REG-ARUSHA'));
// {"id":"TZ-REG-ARUSHA","name":"Arusha","level":"region","country_code":"TZ","parent_id":null}
```

There is no `fromJson`: store the `id` and look the record up again.

## API

Every method is a static method of `TanzaniaGeo`.

### Regions

| Method | Returns |
|---|---|
| `getRegions()` | `List<Region>` |
| `getRegionById(id)` | `Region?` |
| `getRegionByName(name)` | `Region?` |
| `searchRegions(query, {within, limit, fuzzy})` | `List<Region>` |

### Districts

| Method | Returns |
|---|---|
| `getDistricts()` | `List<District>` |
| `getDistrictById(id)` | `District?` |
| `getDistrictByName(name, {within})` | `District?` |
| `getDistrictsByRegion(regionId)` | `List<District>` |
| `searchDistricts(query, {within, limit, fuzzy})` | `List<District>` |

### Wards

| Method | Returns |
|---|---|
| `getWards()` | `List<Ward>` |
| `getWardById(id)` | `Ward?` |
| `getWardByName(name, {within})` | `Ward?` |
| `getWardsByDistrict(districtId)` | `List<Ward>` |
| `getWardsByRegion(regionId)` | `List<Ward>` |
| `searchWards(query, {within, limit, fuzzy})` | `List<Ward>` |

### Any level

| Method | Returns |
|---|---|
| `getAllLocations()` | `List<Location>`: regions, then districts, then wards |
| `getLocationById(id)` | `Location?` |
| `getParent(id)` | `Location?`: the record one level up |
| `getChildren(id)` | `List<Location>`: the records one level down |
| `getLocationHierarchy(id)` | `List<Location>?`: the path, region first |
| `searchLocations(query, {within, limit, fuzzy})` | `List<Location>` |

### Other

| Member | Returns |
|---|---|
| `getDatasetInfo()` | `DatasetInfo`: versions and record counts |
| `searchKey(value)` | `String`: the normalised form used to match names |
| `TanzaniaGeo.version` | `'0.1.0'`, the package itself |

The names are those of the other TanzaniaGeo SDKs (`getRegions` in JavaScript,
`get_regions` in Python), which is why they keep the `get` prefix that Dart
style usually drops.

## Behaviour

### Not found

Not finding something is not an error. Lookups return `null`; listings return
an empty list, also when the parent does not exist or is of the wrong level.

```dart
TanzaniaGeo.getWardById('nothing');                 // null
TanzaniaGeo.getDistrictsByRegion('nothing');        // []
TanzaniaGeo.getRegionById('TZ-DIS-ARUSHA-ARUMERU'); // null: that is a district
```

### Order

Every list is in name order, compared without regard to case, accents or
apostrophes, with ties broken by `id`. `getAllLocations()` lists regions, then
districts, then wards.

### Names

Identifiers are matched exactly. Names are matched loosely:

```dart
TanzaniaGeo.getRegionById('tz-reg-arusha');          // null
TanzaniaGeo.getRegionByName('  DAR-ES-SALAAM ');     // Dar es Salaam
TanzaniaGeo.searchKey('NG’APA');                     // 'ngapa'
```

### Ambiguous names

A by-name lookup that matches several records throws `AmbiguousNameException`.
It never picks one for you.

```dart
try {
  TanzaniaGeo.getWardByName('Majengo');
} on AmbiguousNameException catch (e) {
  e.matches.length;   // 20, in name order
}

TanzaniaGeo.getWardByName('Majengo', within: 'TZ-DIS-TANGA-TANGA');
// Ward(TZ-WRD-TANGA-TANGA-MAJENGO, Majengo)
```

`within` takes a region or district identifier. Because apostrophes are
ignored, two differently spelled names can be one name to a lookup: `Ng'apa` in
Lindi and `Ngapa` in Tunduru are ambiguous without `within`. 246 ward names are
ambiguous in this way or the plain way.

### Search

```dart
TanzaniaGeo.searchLocations('moro');                     // everything matching
TanzaniaGeo.searchLocations('ma', limit: 8);             // the best eight of 729
TanzaniaGeo.searchWards('kariakoo', within: 'TZ-REG-DAR-ES-SALAAM');
TanzaniaGeo.searchLocations('kilimanjro', fuzzy: true);  // Kilimanjaro
```

Results are ordered best first:

1. the name equals the query;
2. the name starts with it;
3. a later word of the name starts with it;
4. the name contains it;
5. with `fuzzy: true`, the name is within one typing mistake of a query of 4 to
   7 characters, or two of a longer one. Shorter queries get no near-misses.

Within one of these, regions come before districts and districts before wards,
then name order. `within` keeps only records inside that region or district; an
unknown identifier matches nothing. An empty query returns an empty list.

### Errors

| Thrown | When |
|---|---|
| `AmbiguousNameException` (a `TanzaniaGeoException`) | A by-name lookup matches more than one record. Carries `query` and `matches`. |
| `RangeError` (an `ArgumentError`) | `limit` is below 1, even if the query is empty |

Nothing else is thrown. A wrong type, such as a `double` for `limit`, does not
compile.

## Recipes

### Dependent dropdowns in Flutter

```dart
DropdownButtonFormField<String>(
  decoration: const InputDecoration(labelText: 'District'),
  items: [
    for (final district in TanzaniaGeo.getDistrictsByRegion(regionId))
      DropdownMenuItem(value: district.id, child: Text(district.name)),
  ],
  onChanged: (districtId) => setState(() {
    _districtId = districtId;
    _wardId = null;   // the old ward belongs to another district
  }),
)
```

The calls are synchronous and take microseconds, so they can be made directly
in `build`. [example/flutter_app/lib/main.dart](example/flutter_app/lib/main.dart)
has the complete region, district and ward form.

### Search as you type

```dart
TextField(
  onChanged: (text) => setState(() {
    _results = TanzaniaGeo.searchLocations(text, limit: 8, fuzzy: true);
  }),
)
```

Always pass a `limit`: `ma` alone matches 729 places.

### Showing a stored location

```dart
final path = TanzaniaGeo.getLocationHierarchy(order.wardId);
final address = path == null
    ? 'Unknown location'
    : path.reversed.map((location) => location.name).join(', ');
// "Akheri, Arumeru, Arusha"
```

`getLocationHierarchy` returns `null` for an identifier that is not in the
dataset, which can happen to a stored value after a dataset upgrade.

### Checking what a client sent

```dart
final ward = TanzaniaGeo.getWardById(request.wardId);
final valid = ward != null &&
    ward.districtId == request.districtId &&
    ward.regionId == request.regionId;
```

### Avoiding a pause on first use

Each level is decoded the first time it is needed. Regions and districts take
well under a millisecond. The first call that touches wards decodes and sorts
all 4,080 of them, which took 4 to 8 ms compiled ahead of time on a laptop and
will take longer on a slow phone. To move that out of the way of an animation, touch the
wards once at a quiet moment:

```dart
WidgetsBinding.instance.addPostFrameCallback((_) => TanzaniaGeo.getWards());
```

## Size and speed

Measured with Dart 3.14.2 on an Apple silicon laptop, compiled ahead of time
(`dart compile exe`), which is also how a Flutter release build is compiled.
Phones were not measured.

| | |
|---|---|
| First use of regions, then districts | under 0.1 ms, 0.2 ms |
| First use of wards (once per run) | 4 to 8 ms |
| The three dropdown calls afterwards | 0.2 µs |
| Lookup by `id` | 0.02 µs |
| Search across every level | 0.2 ms |
| The same with `fuzzy` | 0.5 ms |
| `getWards()`: a new list of 4,080 records | 6 µs |

| | |
|---|---|
| Published package | 14 files, 52 kB compressed, 125 kB unpacked |
| Added to a web build, JavaScript (minified) | 9 kB (3 kB gzipped) if only regions are used; 85 kB (39 kB gzipped) with all three levels |
| Added to a web build, WebAssembly | 9 kB if only regions are used; 88 kB with all three levels |
| Added to a native executable | 16 kB if only regions are used; 115 kB with all three levels |

"Added" is the growth of a compiled program that already uses maps, lists and
sorting, as any application does. Unused levels are removed by the compiler: an
application that never asks for wards does not ship them.

## Compatibility

Tested, not assumed. Anything not in this table has not been run.

| | Tested |
|---|---|
| Dart SDK | 3.0.7, 3.3.4, 3.5.4, 3.8.3 and 3.11.6 on Linux (arm64); 3.14.2 on macOS (arm64): the whole test suite and the analyzer on each |
| Dart on the web | Chrome 159: the test suite compiled to JavaScript and to WebAssembly. Node.js 26: JavaScript |
| Native executables | `dart compile exe` on macOS and Linux |
| Flutter | 3.50.2 only |
| Flutter targets | macOS desktop and the iOS 27.3 simulator: the contract cases, the checksum comparison and the example form, inside the running application. Chrome: the example's widget tests. Web release builds as JavaScript and as WebAssembly compile |

**Not tested:** Android (the example could not be built on the test machine,
which lacked the Android NDK); Windows; Linux desktop under Flutter; physical
phones; Flutter versions other than 3.50.2; browsers other than Chrome. The
package uses no platform library, no plugin and no native code, so there is no
known reason for these to differ, but that is an expectation, not a result.

The minimum is Dart 3.0, which shipped with Flutter 3.10.

## Data and versions

This package embeds one release of the canonical TanzaniaGeo dataset, which is
maintained in the [tanzania-geo-data](https://github.com/TanzaniaDevKit/tanzania-geo-data) repository.

| Package | Dataset | API contract |
|---|---|---|
| 0.1.0 | 0.1.0 | 1.0.0 |

```dart
final info = TanzaniaGeo.getDatasetInfo();

info.datasetVersion;        // '0.1.0'
info.contractVersion;       // '1.0.0'
info.recordCounts.wards;    // 4080
TanzaniaGeo.version;        // '0.1.0', the package itself
```

Every TanzaniaGeo SDK implements the same API contract ([`docs/api-contract.md`](https://github.com/TanzaniaDevKit/tanzania-geo-data/blob/main/docs/api-contract.md)
in the data repository) and passes the same 433 shared test cases, so a query
gives the same answer in Dart, JavaScript, Python and PHP.

The embedded data is checked in two ways. The vendored files are verified
against SHA-256 checksums when they are copied in and on every test run. And
the tests rebuild each canonical file from the records the package returns and
compare its checksum with the dataset's own, wherever the tests run, including
the browser; equal checksums mean nothing was added, lost or altered on the way
into the package.

| Canonical file | SHA-256 |
|---|---|
| `regions.json` | `843add5c703e7b1cd05be73d1f144fd569d446a76d43fbf717a4f545e20c423f` |
| `districts.json` | `e27db0b006ae22f7f967920b61fe606af2c641bca538a4b1df38a6fb593de187` |
| `wards.json` | `b754fc7f8f15e4413109e0a5a2e6039e206ab8fe680a135da4eedf872abfb32b` |

Data problems (a misspelled, missing or misplaced ward) are fixed in the
dataset, not here. Please report them to the
[tanzania-geo-data](https://github.com/TanzaniaDevKit/tanzania-geo-data/issues/new/choose) repository with its
_Data correction_ issue template.

## About the data

The TanzaniaGeo geographical dataset was compiled by consulting geographical
information published in National Bureau of Statistics (NBS) books and
publications. The project structures this information into developer-friendly
formats to make Tanzanian geographical data easier to access and integrate into
software applications.

TanzaniaGeo is an independent community project. NBS does not endorse, own,
maintain or sponsor it, and the records have not been checked one by one against
a current official list. Open data-quality questions are listed in
[`docs/data-quality.md`](https://github.com/TanzaniaDevKit/tanzania-geo-data/blob/main/docs/data-quality.md) in the
`tanzania-geo-data` repository.

## Limitations

- **Offline lookup only.** No coordinates, postcodes, populations, boundaries,
  streets or villages; the dataset has none. Nothing is verified against a
  government system.
- **No widgets.** The package has no Flutter dependency, so it also works in
  servers and command-line tools. A dropdown is a few lines; see Recipes.
- **English method names and messages.** Exception messages are for
  developers, not for showing to users.
- **One copy per isolate.** Each isolate decodes its own copy of the data on
  first use. Records can be sent between isolates like any other immutable
  object.
- **No `fromJson`.** Store identifiers and look records up.

## Development

```bash
dart pub get
dart run tool/check.dart --web
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for the individual commands, including
the fault-injection run that proves the tests catch mistakes and the comparison
with the other SDKs.

`data/`, `lib/src/generated/` and `test/support/contract.g.dart` are never
edited by hand. Everything under `lib/src` is private to the package and may
change in any release; import `package:tanzania_geo/tanzania_geo.dart` only.

## TanzaniaGeo repositories

| Repository | What it is |
|---|---|
| [tanzania-geo-data](https://github.com/TanzaniaDevKit/tanzania-geo-data) | The canonical dataset, the API contract and the cross-SDK checks |
| [tanzania-geo-js](https://github.com/TanzaniaDevKit/tanzania-geo-js) | JavaScript and TypeScript SDK |
| [tanzania-geo-python](https://github.com/TanzaniaDevKit/tanzania-geo-python) | Python SDK |
| [tanzania-geo-php](https://github.com/TanzaniaDevKit/tanzania-geo-php) | PHP SDK |
| [tanzania-geo-laravel](https://github.com/TanzaniaDevKit/tanzania-geo-laravel) | Laravel integration |
| [tanzania-geo-dart](https://github.com/TanzaniaDevKit/tanzania-geo-dart) | Dart and Flutter SDK |
| [tanzania-geo-docs](https://github.com/TanzaniaDevKit/tanzania-geo-docs) | Documentation and data explorer |

## Contributing

TanzaniaGeo is a community project: corrections, improvements, tests,
documentation and integrations are welcome. Report a bug or suggest a feature
with this repository's issue templates, and see
[CONTRIBUTING.md](CONTRIBUTING.md) for how to set up, what a change needs and
where each kind of change belongs.

## Releasing

Nothing is published automatically, and nothing has been published yet.
`pubspec.yaml` says `publish_to: none`, which makes `dart pub publish` refuse,
and `dart run tool/check_release.dart` lists what the first release needs,
starting with the status of the bundled dataset, which the MIT License of the
software does not cover. See
[CONTRIBUTING.md](CONTRIBUTING.md#releasing).

## License

The software in this repository is released under the [MIT License](LICENSE).
Copyright (c) 2026 Fikiri SM.

**The MIT License does not cover the geographical dataset** embedded in this
package. No license has been assigned to the dataset. Its source attribution and
status are in [DATA-NOTICE.md](DATA-NOTICE.md), and
[`LICENSING.md`](https://github.com/TanzaniaDevKit/tanzania-geo-data/blob/main/LICENSING.md) in
the `tanzania-geo-data` repository records what is still to be settled.
