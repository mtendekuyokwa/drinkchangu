import 'package:geolocator/geolocator.dart';

import '../../common/functions/demo/demo_store.dart';
import '../../constants/strings.dart';

/// Where the phone is, or a sentence saying why we can't tell.
typedef LocationResult = ({({double lat, double lng})? at, String? error});

/// Asks for location permission if needed, then reads the position. With
/// [demo] true, anything that goes wrong falls back to Area 47 so the demo
/// still works on an emulator with no location.
Future<LocationResult> currentLocation({required bool demo}) async {
  const fallback = (lat: DemoStore.homeLat, lng: DemoStore.homeLng);
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return demo
          ? (at: fallback, error: null)
          : (at: null, error: Strings.locationOff);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return demo
          ? (at: fallback, error: null)
          : (at: null, error: Strings.locationNeeded);
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 12),
      ),
    );
    return (at: (lat: position.latitude, lng: position.longitude), error: null);
  } on Object {
    return demo
        ? (at: fallback, error: null)
        : (at: null, error: Strings.locationOff);
  }
}
