import 'package:mynewapp/core/platform/compass_channel.dart';
import 'package:mynewapp/features/prayer_times/domain/compass_source.dart';
import 'package:mynewapp/features/prayer_times/domain/heading_calculator.dart';

/// Reads the compass on an iPhone through Core Motion ([CompassChannel]), which removes the
/// phone's own magnetism from the field. The raw magnetometer does not, so there it reads as
/// constant interference.
///
/// The field is zero until iOS has calibrated it.
class IosCompassSource implements CompassSource {
  const IosCompassSource();

  @override
  Stream<CompassSample> samples() => CompassChannel.readings().map(
    (v) => CompassSample(
      acceleration: Vector3(v[0], v[1], v[2]),
      magneticField: Vector3(v[3], v[4], v[5]),
    ),
  );
}
