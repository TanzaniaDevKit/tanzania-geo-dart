/// Tanzania's regions, districts and wards as an offline lookup library.
///
/// ```dart
/// import 'package:tanzania_geo/tanzania_geo.dart';
///
/// final regions = TanzaniaGeo.getRegions();
/// ```
///
/// Start at [TanzaniaGeo]. Records are [Region], [District] and [Ward], all of
/// them a [Location].
library;

export 'src/exceptions.dart' show AmbiguousNameException, TanzaniaGeoException;
export 'src/models.dart'
    show
        DatasetInfo,
        District,
        Location,
        LocationLevel,
        RecordCounts,
        Region,
        Ward;
export 'src/tanzania_geo.dart' show TanzaniaGeo;
