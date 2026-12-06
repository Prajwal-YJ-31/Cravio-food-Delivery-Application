import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../models/session_model.dart';
import '../services/api_service.dart';
import 'dart:convert';


/// SessionProvider - Manages authentication state and user data
/// Handles login, signup, logout, and token persistence
class SessionProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final UserService _userService = UserService();

  late SharedPreferences _prefs;
  SessionModel _session = SessionModel.initial();
  bool _isLoading = false;
  String? _restaurantId; // Store restaurant ID locally
  Map<String, dynamic>? _cachedRestaurant; // Cache restaurant data

  // Getters
  SessionModel get session => _session;
  UserModel? get user => _session.user;
  String? get accessToken => _session.accessToken;
  String? get refreshToken => _session.refreshToken;
  bool get isAuthenticated => _session.isAuthenticated;
  bool get isLoading => _isLoading;
  String? get errorMessage => _session.errorMessage;
  bool get isRestaurantOwner => _session.isRestaurantOwner;
  bool get isRegularUser => _session.isRegularUser;
  bool get isAdmin => _session.isAdmin;
  String? get restaurantId => _restaurantId;
  Map<String, dynamic>? get cachedRestaurant => _cachedRestaurant;
  SharedPreferences get prefs => _prefs;

  /// Initialize session from SharedPreferences
  /// Call this on app startup (SplashScreen)
  Future<void> initializeSession() async {
    _setLoading(true);
    try {
      _prefs = await SharedPreferences.getInstance();
      
      // Initialize api_service with SharedPreferences from this provider
      final apiService = CravioApiService();
      await apiService.initialize(_prefs);
      
      final accessToken = _prefs.getString('accessToken');
      final refreshToken = _prefs.getString('refreshToken');
      final userJson = _prefs.getString('user');

      if (accessToken != null && userJson != null) {
        // Verify token is still valid
        final response = await _authService.checkLoginStatus();

        if (response['success']) {
          final userMap = _parseJsonString(userJson);
          _session = SessionModel(
            user: UserModel.fromJson(userMap),
            accessToken: accessToken,
            refreshToken: refreshToken,
            isAuthenticated: true,
          );
        } else {
          // Token expired, clear session
          await logout();
        }
      } else {
        _session = SessionModel.initial();
      }
    } catch (e) {
      _session = SessionModel.initial();
    } finally {
      _setLoading(false);
    }
  }

  /// User signup
  Future<bool> signup({
    required String name,
    required String email,
    required String password,
    required String address,
    required String role,
  }) async {
    _setLoading(true);
    try {
      final response = await _authService.signup(
        name: name,
        email: email,
        password: password,
        role: role,
        address:address,
      );

      if (response['success']) {
        final user = response['user'] as UserModel;
        final accessToken = response['accessToken'] as String;
        final refreshToken = response['refreshToken'] as String;

        // Save to preferences
        await _saveSession(user, accessToken, refreshToken);

        _session = SessionModel(
          user: user,
          accessToken: accessToken,
          refreshToken: refreshToken,
          isAuthenticated: true,
        );

        // Update all API services with new access token
        _updateApiServiceTokens(accessToken);

        notifyListeners();
        return true;
      } else {
        _session = _session.copyWith(
          errorMessage: response['message'] ?? 'Signup failed',
        );
        notifyListeners();
        return false;
      }
    } catch (e) {
      _session = _session.copyWith(
        errorMessage: 'Error during signup: ${e.toString()}',
      );
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// User login
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    try {
      final response = await _authService.login(
        email: email,
        password: password,
      );

      if (response['success']) {
        final user = response['user'] as UserModel;
        final accessToken = response['accessToken'] as String;
        final refreshToken = response['refreshToken'] as String;

        // Save to preferences
        await _saveSession(user, accessToken, refreshToken);

        _session = SessionModel(
          user: user,
          accessToken: accessToken,
          refreshToken: refreshToken,
          isAuthenticated: true,
        );

        // Update all API services with new access token
        _updateApiServiceTokens(accessToken);

        notifyListeners();
        return true;
      } else {
        _session = _session.copyWith(
          errorMessage: response['message'] ?? 'Login failed',
        );
        notifyListeners();
        return false;
      }
    } catch (e) {
      _session = _session.copyWith(
        errorMessage: 'Error during login: ${e.toString()}',
      );
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Logout user
  Future<void> logout() async {
    _setLoading(true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('accessToken');
      await prefs.remove('refreshToken');
      await prefs.remove('user');
      await prefs.remove('userPincode');
      await prefs.remove('cachedUserData');

      _session = SessionModel.initial();
      notifyListeners();
    } catch (e) {
      print('Error during logout: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Update user profile
  Future<bool> updateProfile({
  required String name,
  required String email,
  required String address,

  }) async {
    if (accessToken == null) return false;

    _setLoading(true);
    try {
      final response = await _userService.updateUser(
        name: name,
        email: email,
        address: address
      );

      if (response['success']) {
        final updatedUser = response['user'] as UserModel;

        // Update session
        _session = _session.copyWith(user: updatedUser);

        // Save to preferences
        await _saveSession(updatedUser, accessToken!, refreshToken);

        notifyListeners();
        return true;
      } else {
        _session = _session.copyWith(
          errorMessage: response['message'] ?? 'Failed to update profile',
        );
        notifyListeners();
        return false;
      }
    } catch (e) {
      _session = _session.copyWith(
        errorMessage: 'Error updating profile: ${e.toString()}',
      );
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Refresh user data from backend
  Future<bool> refreshUserData() async {
    if (accessToken == null) return false;

    try {
      final response = await _userService.getCurrentUser();

      if (response['success']) {
        final updatedUser = response['user'] as UserModel;

        // Update session
        _session = _session.copyWith(user: updatedUser);

        // Save to preferences
        await _saveSession(updatedUser, accessToken!, refreshToken);

        notifyListeners();
        return true;
      } else {
        return false;
      }
    } catch (e) {
      return false;
    }
  }

  /// Update access tokens globally in all API services
  void _updateApiServiceTokens(String accessToken) {
    try {
      final apiService = CravioApiService();
      apiService.updateAccessTokens(accessToken);
    } catch (e) {
      print('Error updating API service tokens: $e');
    }
  }

  /// Cache restaurant data for restaurant owners
  Future<void> cacheRestaurantData(String restaurantId, Map<String, dynamic> restaurantData) async {
    _restaurantId = restaurantId;
    _cachedRestaurant = restaurantData;
    await _prefs.setString('restaurantId', restaurantId);
    await _prefs.setString('cachedRestaurant', _convertToJsonString(restaurantData));
    notifyListeners();
  }

  /// Load cached restaurant data from SharedPreferences
  Future<void> loadCachedRestaurantData() async {
    final restaurantId = _prefs.getString('restaurantId');
    final restaurantJson = _prefs.getString('cachedRestaurant');
    
    if (restaurantId != null && restaurantJson != null) {
      _restaurantId = restaurantId;
      _cachedRestaurant = _parseJsonString(restaurantJson);
      notifyListeners();
    }
  }

  /// Clear restaurant cache
  Future<void> clearRestaurantCache() async {
    _restaurantId = null;
    _cachedRestaurant = null;
    await _prefs.remove('restaurantId');
    await _prefs.remove('cachedRestaurant');
    notifyListeners();
  }

  // Private helpers

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  Future<void> _saveSession(
    UserModel user,
    String accessToken,
    String? refreshToken,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('accessToken', accessToken);
    if (refreshToken != null) {
      await prefs.setString('refreshToken', refreshToken);
    }
    await prefs.setString('user', _convertToJsonString(user.toJson()));
  }

  String _convertToJsonString(Map<String, dynamic> json) {
    return jsonEncode(json);
  }

  Map<String, dynamic> _parseJsonString(String jsonString) {
    return jsonDecode(jsonString);
  }
}

// Import jsonEncode and jsonDecode
