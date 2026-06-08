import 'package:geolocator/geolocator.dart';

class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  // Get current location
  Future<Map<String, dynamic>> getCurrentLocation() async {
    try {
      // Check location permissions
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return {
          'latitude': 0.0,
          'longitude': 0.0,
          'address': 'Location services disabled',
        };
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return {
            'latitude': 0.0,
            'longitude': 0.0,
            'address': 'Location permissions denied',
          };
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return {
          'latitude': 0.0,
          'longitude': 0.0,
          'address': 'Location permissions permanently denied',
        };
      }

      // Get current position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // Try to get address from coordinates (requires geocoding)
      String address = 'Location shared';
      
      return {
        'latitude': position.latitude,
        'longitude': position.longitude,
        'address': address,
        'timestamp': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      print('Error getting location: $e');
      return {
        'latitude': 0.0,
        'longitude': 0.0,
        'address': 'Unable to get location',
      };
    }
  }
}
