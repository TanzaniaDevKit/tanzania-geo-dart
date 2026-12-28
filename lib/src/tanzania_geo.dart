import 'exceptions.dart';
import 'generated/data.g.dart' as data;
import 'models.dart';
import 'normalize.dart' as normalize;
import 'search.dart';
import 'store.dart' as store;

/// Tanzania's regions, districts and wards.
///
/// Every method is static; the class cannot be instantiated. The data is
/// embedded in the package, so nothing here reads a file, opens a database or
/// uses the network, and nothing is asynchronous.
///
/// ```dart
/// final regions = TanzaniaGeo.getRegions();
/// final districts = TanzaniaGeo.getDistrictsByRegion('TZ-REG-ARUSHA');
/// final wards = TanzaniaGeo.getWardsByDistrict('TZ-DIS-ARUSHA-ARUMERU');
/// final results = TanzaniaGeo.searchLocations('Morogoro');
/// ```
///
/// Conventions shared by every method:
///
/// * **Lists are in name order** and are new lists the caller may modify.
/// * **Not found is not an error.** A lookup returns `null`; a listing returns
///   an empty list, also for a parent that does not exist.
/// * **Identifiers are matched exactly.** `tz-reg-arusha` is not found.
/// * **Names are matched loosely**, ignoring case, accents and apostrophes.
///
/// The search methods take the same options: `within` (only records inside
/// this region or district), `limit` (at most this many; 1 or more, otherwise
/// a [RangeError] is thrown) and `fuzzy` (also return near-misses such as
/// `morogro` for Morogoro).
abstract final class TanzaniaGeo {
  /// Version of this package.
  static const String version = '0.1.0';

  // --- regions ---------------------------------------------------------------

  /// Returns all regions, in name order.
  static List<Region> getRegions() => List.of(store.regions.records);

  /// Returns the region with this identifier, or `null`.
  static Region? getRegionById(String id) => store.regions.byId[id];

  /// Returns the region with this name, ignoring case, accents and
  /// apostrophes; or `null`.
  static Region? getRegionByName(String name) =>
      findByName(store.regions, name, null);

  /// Returns regions matching [query], best match first.
  static List<Region> searchRegions(
    String query, {
    String? within,
    int? limit,
    bool fuzzy = false,
  }) =>
      search([store.regions], query, within, limit, fuzzy);

  // --- districts -------------------------------------------------------------

  /// Returns all districts, in name order.
  static List<District> getDistricts() => List.of(store.districts.records);

  /// Returns the district with this identifier, or `null`.
  static District? getDistrictById(String id) => store.districts.byId[id];

  /// Returns the district with this name, ignoring case, accents and
  /// apostrophes; or `null`.
  ///
  /// With [within], only districts of that region (by identifier) are
  /// considered. Throws [AmbiguousNameException] if several districts share
  /// the name.
  static District? getDistrictByName(String name, {String? within}) =>
      findByName(store.districts, name, within);

  /// Returns the districts of a region, in name order. Empty if the region is
  /// unknown.
  static List<District> getDistrictsByRegion(String regionId) =>
      List.of(store.districtsIn(regionId));

  /// Returns districts matching [query], best match first.
  static List<District> searchDistricts(
    String query, {
    String? within,
    int? limit,
    bool fuzzy = false,
  }) =>
      search([store.districts], query, within, limit, fuzzy);

  // --- wards -----------------------------------------------------------------

  /// Returns all wards, in name order.
  static List<Ward> getWards() => List.of(store.wards.records);

  /// Returns the ward with this identifier, or `null`.
  static Ward? getWardById(String id) => store.wards.byId[id];

  /// Returns the ward with this name, ignoring case, accents and apostrophes;
  /// or `null`.
  ///
  /// Many ward names are shared between districts, so pass [within] with a
  /// district or region identifier. Throws [AmbiguousNameException] if several
  /// wards share the name.
  static Ward? getWardByName(String name, {String? within}) =>
      findByName(store.wards, name, within);

  /// Returns the wards of a district, in name order. Empty if the district is
  /// unknown.
  static List<Ward> getWardsByDistrict(String districtId) =>
      List.of(store.wardsInDistrict(districtId));

  /// Returns the wards of every district of a region, in name order. Empty if
  /// the region is unknown.
  static List<Ward> getWardsByRegion(String regionId) =>
      List.of(store.wardsInRegion(regionId));

  /// Returns wards matching [query], best match first.
  static List<Ward> searchWards(
    String query, {
    String? within,
    int? limit,
    bool fuzzy = false,
  }) =>
      search([store.wards], query, within, limit, fuzzy);

  // --- any level -------------------------------------------------------------

  /// Returns every record: regions, then districts, then wards, each group in
  /// name order.
  static List<Location> getAllLocations() => [
        ...store.regions.records,
        ...store.districts.records,
        ...store.wards.records,
      ];

  /// Returns the record of any level with this identifier, or `null`.
  static Location? getLocationById(String id) => store.locationById(id);

  /// Returns the record one level up; `null` for a region or an unknown
  /// identifier.
  static Location? getParent(String id) {
    final parentId = store.locationById(id)?.parentId;
    return parentId == null ? null : store.locationById(parentId);
  }

  /// Returns the records directly below this one, in name order: the
  /// districts of a region, or the wards of a district.
  ///
  /// Empty for a ward or an unknown identifier.
  static List<Location> getChildren(String id) {
    if (store.regions.byId.containsKey(id)) {
      return List.of(store.districtsIn(id));
    }
    if (store.districts.byId.containsKey(id)) {
      return List.of(store.wardsInDistrict(id));
    }
    return [];
  }

  /// Returns the path from the region down to this record, top first. The
  /// record itself is last.
  ///
  /// `null` for an unknown identifier.
  static List<Location>? getLocationHierarchy(String id) {
    var record = store.locationById(id);
    if (record == null) return null;
    final path = <Location>[record];
    while (record != null && record.parentId != null) {
      record = store.locationById(record.parentId!);
      if (record != null) path.insert(0, record);
    }
    return path;
  }

  /// Returns records of every level matching [query], best match first.
  ///
  /// Results are ordered by how well they match, then by level (region,
  /// district, ward), then by name.
  static List<Location> searchLocations(
    String query, {
    String? within,
    int? limit,
    bool fuzzy = false,
  }) =>
      search<Location>(
        [store.regions, store.districts, store.wards],
        query,
        within,
        limit,
        fuzzy,
      );

  // --- other -----------------------------------------------------------------

  /// Returns the versions and record counts of the dataset embedded in this
  /// package.
  static DatasetInfo getDatasetInfo() => const DatasetInfo(
        datasetVersion: data.datasetVersion,
        schemaVersion: data.schemaVersion,
        contractVersion: data.contractVersion,
        countryCode: 'TZ',
        recordCounts: RecordCounts(
          regions: data.regionCount,
          districts: data.districtCount,
          wards: data.wardCount,
        ),
      );

  /// Returns the normalised form used to match and sort names:
  /// case-insensitive, accent-insensitive and apostrophe-insensitive.
  ///
  /// ```dart
  /// TanzaniaGeo.searchKey('NG’APA');        // 'ngapa'
  /// TanzaniaGeo.searchKey('Dar-es-Salaam'); // 'dar es salaam'
  /// ```
  ///
  /// The result is identical in every TanzaniaGeo SDK. Use it to match your
  /// own text against names the same way this package does; never show it to
  /// users or store it as a name.
  static String searchKey(String value) => normalize.searchKey(value);
}
