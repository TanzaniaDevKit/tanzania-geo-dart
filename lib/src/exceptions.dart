import 'models.dart';

/// Base class of every exception this package throws on purpose.
///
/// An invalid argument (a `limit` below 1) is a programming mistake and is
/// reported with Dart's own [RangeError] instead.
class TanzaniaGeoException implements Exception {
  /// Creates an exception with a message for the developer.
  const TanzaniaGeoException(this.message);

  /// What went wrong, in English, for the developer. Not meant for end users.
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// Thrown by a by-name lookup when several records share the name.
///
/// The package never picks one for you. Narrow the lookup with `within:`, or
/// read the candidates from [matches]:
///
/// ```dart
/// try {
///   TanzaniaGeo.getWardByName('Majengo');
/// } on AmbiguousNameException catch (e) {
///   print(e.matches.length); // 20
/// }
/// ```
final class AmbiguousNameException extends TanzaniaGeoException {
  /// Creates the exception for [query], which matched all of [matches].
  AmbiguousNameException(this.query, List<Location> matches)
      : matches = List.unmodifiable(matches),
        super(
          '${matches.length} '
          '${matches.isEmpty ? 'location' : matches.first.level.name}s '
          'are named "$query". '
          'Pass within: to choose one, or read exception.matches.',
        );

  /// The name that was looked up, as given.
  final String query;

  /// Every record with that name, in name order. Unmodifiable.
  final List<Location> matches;
}
