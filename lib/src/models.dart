/// The administrative levels in the dataset, from largest to smallest.
///
/// `LocationLevel.ward.name` is `'ward'`, the spelling used in the canonical
/// dataset and by [Location.toJson].
enum LocationLevel {
  /// A first-level administrative area.
  region,

  /// A second-level area.
  district,

  /// A third-level area.
  ward,
}

/// A record of any level: a [Region], a [District] or a [Ward].
///
/// The class is sealed, so a `switch` over the three subclasses is checked for
/// completeness by the compiler:
///
/// ```dart
/// final label = switch (location) {
///   Region() => 'Region',
///   District() => 'District',
///   Ward() => 'Ward',
/// };
/// ```
///
/// Records are immutable and compare by value.
sealed class Location {
  const Location._({required this.id, required this.name});

  /// Stable identifier, for example `TZ-REG-ARUSHA`.
  ///
  /// Opaque: never parse it, and it is not a government code. Store this, not
  /// [name]; a name can be corrected in a later release, an identifier cannot
  /// change.
  final String id;

  /// Display name, for example `Dar es Salaam`.
  final String name;

  /// Which of the three levels this record belongs to.
  LocationLevel get level;

  /// ISO 3166-1 alpha-2 country code. Always `TZ`.
  String get countryCode => 'TZ';

  /// Identifier of the record one level up; `null` for a region.
  String? get parentId;

  /// The record as a map with the field names of the canonical dataset
  /// (`id`, `name`, `level`, `country_code`, `parent_id`, …), in its field
  /// order. `jsonEncode(location)` uses this.
  Map<String, Object?> toJson();

  @override
  String toString() => '$runtimeType($id, $name)';
}

/// A first-level administrative area.
final class Region extends Location {
  /// Creates a region record. Records normally come from `TanzaniaGeo`.
  const Region({required super.id, required super.name}) : super._();

  @override
  LocationLevel get level => LocationLevel.region;

  /// Regions have no parent record. Always `null`.
  @override
  String? get parentId => null;

  @override
  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'level': level.name,
        'country_code': countryCode,
        'parent_id': null,
      };

  @override
  bool operator ==(Object other) =>
      other is Region && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(Region, id, name);
}

/// A second-level area. Some entries are councils rather than districts.
final class District extends Location {
  /// Creates a district record. Records normally come from `TanzaniaGeo`.
  const District({
    required super.id,
    required super.name,
    required this.regionId,
  }) : super._();

  /// Identifier of the region this district belongs to.
  final String regionId;

  @override
  LocationLevel get level => LocationLevel.district;

  /// Always equal to [regionId].
  @override
  String get parentId => regionId;

  @override
  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'level': level.name,
        'country_code': countryCode,
        'parent_id': parentId,
        'region_id': regionId,
      };

  @override
  bool operator ==(Object other) =>
      other is District &&
      other.id == id &&
      other.name == name &&
      other.regionId == regionId;

  @override
  int get hashCode => Object.hash(District, id, name, regionId);
}

/// A third-level area. Ward names are unique only within a district.
final class Ward extends Location {
  /// Creates a ward record. Records normally come from `TanzaniaGeo`.
  const Ward({
    required super.id,
    required super.name,
    required this.districtId,
    required this.regionId,
  }) : super._();

  /// Identifier of the district this ward belongs to.
  final String districtId;

  /// Identifier of the region this ward belongs to.
  final String regionId;

  @override
  LocationLevel get level => LocationLevel.ward;

  /// Always equal to [districtId].
  @override
  String get parentId => districtId;

  @override
  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'level': level.name,
        'country_code': countryCode,
        'parent_id': parentId,
        'district_id': districtId,
        'region_id': regionId,
      };

  @override
  bool operator ==(Object other) =>
      other is Ward &&
      other.id == id &&
      other.name == name &&
      other.districtId == districtId &&
      other.regionId == regionId;

  @override
  int get hashCode => Object.hash(Ward, id, name, districtId, regionId);
}

/// How many records of each level the embedded dataset holds.
final class RecordCounts {
  /// Creates a set of counts.
  const RecordCounts({
    required this.regions,
    required this.districts,
    required this.wards,
  });

  /// Number of regions.
  final int regions;

  /// Number of districts.
  final int districts;

  /// Number of wards.
  final int wards;

  /// The counts as a map: `regions`, `districts`, `wards`.
  Map<String, Object?> toJson() =>
      {'regions': regions, 'districts': districts, 'wards': wards};

  @override
  bool operator ==(Object other) =>
      other is RecordCounts &&
      other.regions == regions &&
      other.districts == districts &&
      other.wards == wards;

  @override
  int get hashCode => Object.hash(regions, districts, wards);

  @override
  String toString() =>
      'RecordCounts(regions: $regions, districts: $districts, wards: $wards)';
}

/// Describes the dataset embedded in this version of the package.
final class DatasetInfo {
  /// Creates a description. Normally read from `TanzaniaGeo.getDatasetInfo()`.
  const DatasetInfo({
    required this.datasetVersion,
    required this.schemaVersion,
    required this.contractVersion,
    required this.countryCode,
    required this.recordCounts,
  });

  /// Version of the canonical TanzaniaGeo dataset.
  final String datasetVersion;

  /// Version of the record schema.
  final String schemaVersion;

  /// Version of the cross-SDK API contract this package implements.
  final String contractVersion;

  /// ISO 3166-1 alpha-2 country code. Always `TZ`.
  final String countryCode;

  /// How many records of each level there are.
  final RecordCounts recordCounts;

  /// The description as a map with the field names of the canonical dataset.
  Map<String, Object?> toJson() => {
        'dataset_version': datasetVersion,
        'schema_version': schemaVersion,
        'contract_version': contractVersion,
        'country_code': countryCode,
        'record_counts': recordCounts.toJson(),
      };

  @override
  bool operator ==(Object other) =>
      other is DatasetInfo &&
      other.datasetVersion == datasetVersion &&
      other.schemaVersion == schemaVersion &&
      other.contractVersion == contractVersion &&
      other.countryCode == countryCode &&
      other.recordCounts == recordCounts;

  @override
  int get hashCode => Object.hash(
        datasetVersion,
        schemaVersion,
        contractVersion,
        countryCode,
        recordCounts,
      );

  @override
  String toString() => 'DatasetInfo(dataset $datasetVersion, '
      'schema $schemaVersion, contract $contractVersion, $recordCounts)';
}
