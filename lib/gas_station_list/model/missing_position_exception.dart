import 'package:ecofuel/gas_station_list/enum/missing_position_cause.dart';

class MissingPositionException implements Exception {
  const MissingPositionException(this.cause);

  final MissingPositionCause cause;

  @override
  String toString() => cause.message;
}
