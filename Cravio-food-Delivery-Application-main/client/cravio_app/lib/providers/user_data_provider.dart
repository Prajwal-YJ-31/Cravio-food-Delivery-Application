import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../utils/location_service.dart' as location_utils;
import 'session_provider.dart';

class UserDataProvider with ChangeNotifier {
  UserModel? _currentUser;
  double? _userLatitude;
  double? _userLongitude;
  String? _userAddress;
  bool _isLoading = false;
  String? _error;
  late SharedPreferences _prefs;
  final location_utils.LocationService _locationService = location_utils.LocationService();

  // Getters
  UserModel? get currentUser => _currentUser;
  double? get userLatitude => _userLatitude;
  double? get userLongitude => _userLongitude;
  String? get userAddress => _userAddress;
  bool get isLoading => _isLoading;
  String? get error => _error;
  
  Future<void> initialize(BuildContext context) async {
    final sessionProvider = Provider.of<SessionProvider>(context, listen: false);
    _prefs = sessionProvider.prefs;

    // Load user location from preferences (independent of authentication)
    await _loadLocationData();

    // Load cached user data from preferences only if authenticated
    final userJson = _prefs.getString('cachedUserData');
    if (userJson != null) {
      try {
        final userMap = jsonDecode(userJson) as Map<String, dynamic>;
        _currentUser = UserModel.fromJson(userMap);
      } catch (e) {
        print('Error loading cached user data: $e');
      }
    }

    notifyListeners();
  }

  /// Load location data independently of user authentication
  Future<void> _loadLocationData() async {
    try {
      _userLatitude = _prefs.getDouble('userLatitude');
      _userLongitude = _prefs.getDouble('userLongitude');
      _userAddress = _prefs.getString('userAddress');
          } catch (e) {
     _userLatitude = null;
      _userLongitude = null;
      _userAddress = null;
    }
  }
  
  /// Fetch current user data from backend
  Future<bool> fetchCurrentUser(BuildContext context) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      final sessionProvider = Provider.of<SessionProvider>(context, listen: false);
      final apiService = CravioApiService();
      apiService.user.setAccessToken(sessionProvider.accessToken ?? '');
      
      final result = await apiService.user.getCurrentUser();
      
      if (result['success'] == true && result['user'] != null) {
        _currentUser = result['user'];
        // Persist user data to SharedPreferences
        await _prefs.setString('cachedUserData', jsonEncode(_currentUser!.toJson()));
        notifyListeners();
        return true;
      } else {
        _error = result['message'] ?? 'Failed to fetch user';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Error fetching user: $e';
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
    }
  }
  //check if location enabled
  Future<bool> isLocationEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

// requesting user to turn on location through dialog
Future<void> requestLocationPermission(BuildContext context) async {
  final enabled = await Geolocator.isLocationServiceEnabled();
  if (!enabled) {
    final serviceEnabled = await Geolocator.openLocationSettings();
    if (!serviceEnabled) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Location Services Disabled'),
          content: const Text('Please enable location services to continue.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
            ElevatedButton(
              onPressed: () => {Navigator.of(ctx).pop(), Geolocator.openLocationSettings()},
              child: const Text('Enable'),
            )
          ],
        ),
      );
    }
  }
}

  /// Auto-detect and set user location
  Future<bool> detectAndSetLocation(BuildContext context) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();
      // ask user to turn on locatipon if not enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        requestLocationPermission(context);
        serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) {
          _error = 'Location services are disabled.';
          notifyListeners();
          return false;
        }
      }

      final position = await _locationService.getCurrentPosition();

      _userLatitude = position.latitude;
      _userLongitude = position.longitude;

      // Get address from coordinates using reverse geocoding
      _userAddress = 'Location detected (${_userLatitude!.toStringAsFixed(4)}, ${_userLongitude!.toStringAsFixed(4)})';

      try {
        final apiService = CravioApiService();
        final reverseResult = await apiService.location.reverseGeocode(
          latitude: _userLatitude!,
          longitude: _userLongitude!,
        ).timeout(const Duration(seconds: 10)); // Add timeout

        if (reverseResult['success'] == true && reverseResult['address'] != null) {
          _userAddress = reverseResult['address'];
          //print('Address resolved: $_userAddress');
        } else {
          //print('Reverse geocoding failed: ${reverseResult['message']}');
        }
      } catch (e) {
        //print('Error getting address: $e - using coordinates as fallback');
      }

      // Save to SharedPreferences
      await _prefs.setDouble('userLatitude', _userLatitude!);
      await _prefs.setDouble('userLongitude', _userLongitude!);
      await _prefs.setString('userAddress', _userAddress!);
      
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Error detecting location: $e';
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Update user location
  Future<bool> updateLocation(double latitude, double longitude, BuildContext context) async {
    try {
      _userLatitude = latitude;
      _userLongitude = longitude;

      await _prefs.setDouble('userLatitude', latitude);
      await _prefs.setDouble('userLongitude', longitude);

      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Error updating location: $e';
      notifyListeners();
      return false;
    }
  }

  /// Check if user has set location
  bool hasLocation() {
    return _userLatitude != null && _userLongitude != null;
  }
  
  /// Clear user data on logout (but keep location data)
  Future<void> clearUserData() async {
    print('Clearing user data but keeping location data');
    _currentUser = null;
    // Keep location data - don't clear it
    // _userLatitude = null;
    // _userLongitude = null;
    // _userAddress = null;
    // Clear only cached user data from SharedPreferences
    await _prefs.remove('cachedUserData');
    //print('Location data after clear: lat=$_userLatitude, lng=$_userLongitude, address=$_userAddress');
    notifyListeners();
  }
  
  /// Update user profile
  Future<bool> updateUserProfile({
    String? name,
    String? email,
    String? address,
    required String accessToken,
    required BuildContext context,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      final apiService = CravioApiService();
      apiService.user.setAccessToken(accessToken);
      
      final result = await apiService.user.updateUser(
        name: name,
        email: email,
        address: address,
      );
      
      if (result['success'] == true && result['user'] != null) {
        _currentUser = result['user'];
        // Persist updated user data to SharedPreferences
        await _prefs.setString('cachedUserData', jsonEncode(_currentUser!.toJson()));
        notifyListeners();
        return true;
      } else {
        _error = result['message'] ?? 'Failed to update profile';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Error updating profile: $e';
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
    }
  }
}