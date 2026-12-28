# Changelog

This package follows [semantic versioning](https://semver.org). Each release
states the dataset and API contract versions it embeds.

## 0.1.0 - unreleased draft

Dataset 0.1.0 · API contract 1.0.0. Not published.

### Added

- Lookup, listing and search for 31 regions, 154 districts and 4,080 wards,
  through static methods of `TanzaniaGeo`.
- `getRegions`, `getRegionById`, `getRegionByName`, `searchRegions`.
- `getDistricts`, `getDistrictById`, `getDistrictByName`,
  `getDistrictsByRegion`, `searchDistricts`.
- `getWards`, `getWardById`, `getWardByName`, `getWardsByDistrict`,
  `getWardsByRegion`, `searchWards`.
- `getAllLocations`, `getLocationById`, `getLocationHierarchy`, `getChildren`,
  `getParent`, `searchLocations`.
- `getDatasetInfo`, `searchKey`, `TanzaniaGeo.version`.
- Search options `within`, `limit` and `fuzzy`.
- Immutable records `Region`, `District` and `Ward`, all of the sealed class
  `Location`, with value equality and `toJson()` in the canonical field names;
  `LocationLevel`, `DatasetInfo`, `RecordCounts`.
- `AmbiguousNameException` (a `TanzaniaGeoException`). An invalid `limit` throws
  Dart's `RangeError`.
