import 'package:flutter/material.dart';
import '../models/restaurant_model.dart';
import '../services/api_service.dart';

/// RestaurantProvider - Manages restaurant operations
/// Handles restaurant creation, updates, and fetching
class RestaurantProvider extends ChangeNotifier {
  final RestaurantService _restaurantService = RestaurantService();

  RestaurantModel? _restaurant;
  List<RestaurantModel> _restaurants = [];
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  RestaurantModel? get restaurant => _restaurant;
  List<RestaurantModel> get restaurants => _restaurants;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Create restaurant for owner
  Future<bool> createRestaurant({
    required String name,
    required String address,
    required double latitude,
    required double longitude,
    bool dineIn = false,
    String? pan,
    String? photo,
    required String accessToken,
  }) async {
    _setLoading(true);
    try {
      final response = await _restaurantService.createRestaurant(
        name: name,
        address: address,
        latitude: latitude,
        longitude: longitude,
        dineIn: dineIn,
        pan: pan,
        photo: photo,
      );

      if (response['success']) {
        _restaurant = response['restaurant'] as RestaurantModel;
        _errorMessage = null;
        notifyListeners();
        return true;
      } else {
        _errorMessage = response['message'] ?? 'Failed to create restaurant';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Error creating restaurant: ${e.toString()}';
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Fetch restaurants by pincode
  Future<bool> getRestaurantsNearby({
    required double latitude,
    required double longitude,
  }) async {
    _setLoading(true);
    try {
      final response = await _restaurantService.getRestaurantsByLocation(
        latitude: latitude,
        longitude: longitude,
      );

      if (response['success']) {
        _restaurants = response['restaurants'] ?? [];
        _errorMessage = null;
        notifyListeners();
        return true;
      } else {
        _errorMessage = response['message'] ?? 'Failed to fetch restaurants';
        _restaurants = [];
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Error fetching restaurants: ${e.toString()}';
      _restaurants = [];
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Search restaurants by name
  Future<bool> searchRestaurants({required String name}) async {
    _setLoading(true);
    try {
      final response = await _restaurantService.searchRestaurantsByName(name: name);

      if (response['success']) {
        _restaurants = response['restaurants'] ?? [];
        _errorMessage = null;
        notifyListeners();
        return true;
      } else {
        _errorMessage = response['message'] ?? 'No restaurants found';
        _restaurants = [];
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Error searching restaurants: ${e.toString()}';
      _restaurants = [];
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Fetch restaurant by ID
  Future<bool> getRestaurantById({required String restaurantId}) async {
    _setLoading(true);
    try {
      final response = await _restaurantService.getById(
        restaurantId: restaurantId,
      );

      if (response['success']) {
        _restaurant = response['restaurant'] as RestaurantModel;
        _errorMessage = null;
        notifyListeners();
        return true;
      } else {
        _errorMessage = response['message'] ?? 'Restaurant not found';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Error fetching restaurant: ${e.toString()}';
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Update restaurant
  Future<bool> updateRestaurant({
    required String restaurantId,
    String? name,
    String? address,
    double? latitude,
    double? longitude,
    bool? dineIn,
    String? pan,
    String? photo,
    required String accessToken,
  }) async {
    _setLoading(true);
    try {
      final response = await _restaurantService.updateRestaurant(
        name: name,
        address: address,
        latitude: latitude,
        longitude: longitude,
        dineIn: dineIn,
        pan: pan,
        photo: photo,
        restaurantId: restaurantId,
        
      );

      if (response['success']) {
        _restaurant = response['restaurant'] as RestaurantModel;
        _errorMessage = null;
        notifyListeners();
        return true;
      } else {
        _errorMessage = response['message'] ?? 'Failed to update restaurant';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Error updating restaurant: ${e.toString()}';
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Delete restaurant
  Future<bool> deleteRestaurant({
    required String restaurantId,
    required String accessToken,
  }) async {
    _setLoading(true);
    try {
      final response = await _restaurantService.deleteRestaurant(
        restaurantId: restaurantId,
      );

      if (response['success']) {
        _restaurant = null;
        _errorMessage = null;
        notifyListeners();
        return true;
      } else {
        _errorMessage = response['message'] ?? 'Failed to delete restaurant';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Error deleting restaurant: ${e.toString()}';
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Clear restaurants list
  void clearRestaurants() {
    _restaurants = [];
    notifyListeners();
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
