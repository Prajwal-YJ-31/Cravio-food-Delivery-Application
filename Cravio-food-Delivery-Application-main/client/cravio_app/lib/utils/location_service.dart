import 'package:geolocator/geolocator.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class LocationService {
  /// Check if location services are enabled
  Future<bool> isLocationServiceEnabled() async {
    // Web doesn't have location service enable/disable concept
    if (kIsWeb) return true;
    return await Geolocator.isLocationServiceEnabled();
  }

  /// Request location permissions
  Future<LocationPermission> requestPermission() async {
    // On web, we can't request permissions programmatically
    if (kIsWeb) return LocationPermission.whileInUse;
    return await Geolocator.requestPermission();
  }

  /// Get current position with high accuracy
  Future<Position> getCurrentPosition() async {
    if (kIsWeb) {
      // On web, try to get position, but handle gracefully if not available
      try {
        return await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.medium,
        );
      } catch (e) {
        throw Exception('Location services are not available on web. Please use a mobile device or enable location services in your browser.');
      }
    }

    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services are disabled. Please enable location services.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permissions are denied. Please grant location permissions.');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permissions are permanently denied. Please enable them in settings.');
    }

    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  /// Get last known position (faster but less accurate)
  Future<Position?> getLastKnownPosition() async {
    if (kIsWeb) {
      // On web, last known position might not be available
      return null;
    }
    return await Geolocator.getLastKnownPosition();
  }

  /// Calculate distance between two positions in kilometers
  double calculateDistance(double startLatitude, double startLongitude,
      double endLatitude, double endLongitude) {
    return Geolocator.distanceBetween(
        startLatitude, startLongitude, endLatitude, endLongitude) / 1000;
  }
}