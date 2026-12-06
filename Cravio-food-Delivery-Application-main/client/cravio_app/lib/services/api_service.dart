// ============================================================================
// CRAVIO FLUTTER API INTEGRATION SERVICE
// ============================================================================
// This file contains all API integration services for the Cravio Food Delivery App
// Designed to match the backend API exactly
// ============================================================================

import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

// ============================================================================
// API BASE CONFIGURATION
// ============================================================================

class ApiConfig {
  static const String baseUrl = 'https://cravio-xy2a.onrender.com/api';
  static const Duration timeoutDuration = Duration(seconds: 60);
  
  // API Endpoints
  static const String authBase = '$baseUrl/auth';
  static const String userBase = '$baseUrl/users';
  static const String restaurantBase = '$baseUrl/restaurants';
  static const String menuBase = '$baseUrl/menus';
  static const String cartBase = '$baseUrl/carts';
  static const String orderBase = '$baseUrl/orders';
  static const String searchBase = '$baseUrl/search';
  static const String uploadBase = '$baseUrl/upload';
  static const String locationBase = '$baseUrl/location';
  static const String kycBase = '$baseUrl/kyc';
  static const String reviewBase = '$baseUrl/reviews';
  static const String adminBase = '$baseUrl/admin';
}

// ============================================================================
// AUTH SERVICE - Handle login, signup, OTP, and token management
// ============================================================================

class AuthService {
  static final AuthService _instance = AuthService._internal();
  
  factory AuthService() {
    return _instance;
  }
  
  AuthService._internal();
  
  late SharedPreferences _prefs;
  String? _accessToken;
  String? _refreshToken;
  
  Future<void> initialize(SharedPreferences? prefs) async {
    if (prefs != null) {
      _prefs = prefs;
    } else {
      _prefs = await SharedPreferences.getInstance();
    }
    _accessToken = _prefs.getString('accessToken');
    _refreshToken = _prefs.getString('refreshToken');
  }
  //// calling LoginStatus from backend api /auth/status
  /// ========== CHECK LOGIN STATUS ==========
  Future<Map<String, dynamic>> checkLoginStatus() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.authBase}/status'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': 'Token is valid',
        };
      } else {
        return {
          'success': false,
          'message': 'Token is invalid or expired',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error checking login status: $e',
      };
    }
  }



  // ========== SIGNUP ==========
  // POST /auth/signup
  // Required Body: { name, email, phone, password, role, address }
  // Returns: { user, accessToken, refreshToken, message }
  Future<Map<String, dynamic>> signup({
    required String name,
    required String email,
    required String password,
    required String role,
    required String address,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.authBase}/signup'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name,
          'email': email,
          'password': password,
          'role': role,
          'address': address,
        }),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _accessToken = data['accessToken'];
        _refreshToken = data['refreshToken'];
        await _prefs.setString('accessToken', _accessToken ?? '');
        await _prefs.setString('refreshToken', _refreshToken ?? '');
        return {
          'success': true,
          'user': UserModel.fromJson(data['user'] ?? {}),
          'accessToken': _accessToken,
          'refreshToken': _refreshToken,
          'message': data['message'] ?? 'Signup successful',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Signup failed',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Signup error: $e',
      };
    }
  }
  
  // ========== LOGIN ==========
  // POST /auth/login
  // Required Body: { email, password }
  // Returns: { user, accessToken, refreshToken, message }
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.authBase}/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _accessToken = data['accessToken'];
        _refreshToken = data['refreshToken'];
        await _prefs.setString('accessToken', _accessToken ?? '');
        await _prefs.setString('refreshToken', _refreshToken ?? '');
        return {
          'success': true,
          'user': UserModel.fromJson(data['user'] ?? {}),
          'accessToken': _accessToken,
          'refreshToken': _refreshToken,
          'message': 'Login successful',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Login failed',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Login error: $e',
      };
    }
  }
  
  // ========== REFRESH TOKEN ==========
  // POST /auth/refresh
  // Returns: { accessToken, refreshToken, message }
  Future<Map<String, dynamic>> refreshTokenS() async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.authBase}/refresh'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_refreshToken',
        },
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _accessToken = data['accessToken'];
        _refreshToken = data['refreshToken'];
        await _prefs.setString('accessToken', _accessToken ?? '');
        await _prefs.setString('refreshToken', _refreshToken ?? '');
        return {
          'success': true,
          'accessToken': _accessToken,
          'refreshToken': _refreshToken,
          'message': data['message'] ?? 'Token refreshed',
        };
      } else {
        return {
          'success': false,
          'message': 'Token refresh failed',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Refresh token error: $e',
      };
    }
  }
  
  // ========== LOGOUT ==========
  // POST /auth/logout
  // Requires: Authorization header with accessToken
  // Returns: { message }
  Future<Map<String, dynamic>> logout() async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.authBase}/logout'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        _accessToken = null;
        _refreshToken = null;
        await _prefs.remove('accessToken');
        await _prefs.remove('refreshToken');
        return {
          'success': true,
          'message': 'Logout successful',
        };
      } else {
        return {
          'success': false,
          'message': 'Logout failed',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Logout error: $e',
      };
    }
  }
  
  // ========== SEND OTP ==========
  // POST /auth/send-otp
  // Required Body: { email }
  // Returns: { message }
  Future<Map<String, dynamic>> sendOtp({required String email}) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.authBase}/send-otp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'OTP sent successfully',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to send OTP',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Send OTP error: $e',
      };
    }
  }
  
  // ========== RESET PASSWORD WITH OTP ==========
  // POST /auth/reset-password
  // Required Body: { email, otp, newPassword }
  // Returns: { message }
  Future<Map<String, dynamic>> resetPasswordWithOtp({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.authBase}/reset-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'otp': otp,
          'newPassword': newPassword,
        }),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'Password reset successfully',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Password reset failed',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Reset password error: $e',
      };
    }
  }
  
  // ========== SEND PHONE OTP ==========
  // POST /auth/phone/send-otp
  // Requires: Authorization header
  // Body: { phone }
  // Returns: { message }
  Future<Map<String, dynamic>> sendPhoneOtp({required String phone}) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.authBase}/phone/send-otp'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode({'phone': phone}),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'OTP sent successfully',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to send phone OTP',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Send phone OTP error: $e',
      };
    }
  }
  
  // ========== VERIFY PHONE OTP ==========
  // POST /auth/phone/verify-otp
  // Requires: Authorization header
  // Body: { phone, otp }
  // Returns: { message, user }
  Future<Map<String, dynamic>> verifyPhoneOtp({
    required String phone,
    required String otp,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.authBase}/phone/verify-otp'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode({
          'phone': phone,
          'otp': otp,
        }),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'Phone verified successfully',
          'user': data['user'] != null ? UserModel.fromJson(data['user']) : null,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to verify phone OTP',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Verify phone OTP error: $e',
      };
    }
  }

  // Getter methods
  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;
}

// ============================================================================
// USER SERVICE - Handle user profile operations
// ============================================================================

class UserService {
  static final UserService _instance = UserService._internal();
  
  factory UserService() {
    return _instance;
  }
  
  UserService._internal();
  
  late String _accessToken;
  
  void setAccessToken(String token) {
    _accessToken = token;
  }
  
  // ========== GET CURRENT USER ==========
  // GET /user/
  // Requires: Authorization header
  // Returns: User object
  Future<Map<String, dynamic>> getCurrentUser() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.userBase}/'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'user': UserModel.fromJson(data['user'] ?? {}),
          'message': 'User fetched successfully',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to fetch user',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== UPDATE USER PROFILE ==========
  // PUT /user/
  // Requires: Authorization header
  // Body: { name, email, address, password, etc. } - any field to update
  // Returns: Updated user object
  Future<Map<String, dynamic>> updateUser({
    String? name,
    String? email,
    String? address,
    String? password,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (name != null) body['name'] = name;
      if (email != null) body['email'] = email;
      if (address != null) body['address'] = address;
      if (password != null) body['password'] = password;
      
      final response = await http.put(
        Uri.parse('${ApiConfig.userBase}/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode(body),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'user': UserModel.fromJson(data['user'] ?? {}),
          'message': data['message'] ?? 'Profile updated successfully',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to update profile',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== DELETE USER ==========
  // DELETE /user/{id}
  // Requires: Authorization header
  // Returns: { message }
  Future<Map<String, dynamic>> deleteUser({required String userId}) async {
    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.userBase}/$userId'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'User deleted successfully',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to delete user',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
}

// ============================================================================
// RESTAURANT SERVICE - Handle restaurant operations
// ============================================================================

class RestaurantService {
  static final RestaurantService _instance = RestaurantService._internal();
  
  factory RestaurantService() {
    return _instance;
  }
  
  RestaurantService._internal();
  
  late String _accessToken;
  
  void setAccessToken(String token) {
    _accessToken = token;
  }
  
  // ========== GET RESTAURANTS BY NAME SEARCH ==========
  // GET /restaurant?name=query
  // Returns: Array of restaurant objects matching the name
  Future<Map<String, dynamic>> searchRestaurantsByName({required String name}) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.restaurantBase}/search/$name'),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'restaurants': data['restaurants'] ?? data,
          'message': 'Search successful',
        };
      } else {
        return {
          'success': false,
          'message': 'No restaurants found',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== GET RESTAURANTS NEAR LOCATION ==========
  
  // Legacy compatibility - pincode-based search is deprecated.
  Future<Map<String, dynamic>> getRestaurantsByPincode({required String pincode}) async {
    return {
      'success': false,
      'message': 'Pincode search is deprecated. Please update to location-based search.',
    };
  }

  // ========== GET RESTAURANTS BY LOCATION ==========
  // GET /restaurants/nearby?lat={lat}&lng={lng}
  // Returns: List of restaurants near the given coordinates (geohash-based)
  Future<Map<String, dynamic>> getRestaurantsByLocation({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.restaurantBase}/nearby?lat=$latitude&lng=$longitude'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': data['success'] ?? false,
          'restaurants': data['restaurants'] ?? [],
          'message': data['message'] ?? '',
        };
      } else {
        return {
          'success': false,
          'message': 'Failed to fetch restaurants: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
 
  // ========== GET OWNER'S RESTAURANT ==========
  // GET /restaurant/
  // Requires: Authorization header
  // Returns: Restaurant object for the logged-in owner
  Future<Map<String, dynamic>> getOwnRestaurant() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.restaurantBase}/'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'restaurant': data['restaurant'] ?? data,
          'message': 'Restaurant fetched successfully',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to fetch restaurant',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== CREATE RESTAURANT (Owner only) ==========
  // Requires: Authorization header
  // Body: { name, address, latitude, longitude, dineIn?, pan?, photo? }
  // Returns: Created restaurant object
  Future<Map<String, dynamic>> createRestaurant({
    required String name,
    required String address,
    required double latitude,
    required double longitude,
    bool dineIn = false,
    String? pan,
    String? photo,
  }) async {
    try {
      if (_accessToken.isEmpty) {
        return {
          'success': false,
          'message': 'Access token is missing. Please login again.',
        };
      }

      final body = {
        'name': name,
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
        'dineIn': dineIn,
      };
      if (pan != null && pan.isNotEmpty) {
        body['pan'] = pan;
      }
      if (photo != null) {
        body['photo'] = photo;
      }
      
      
      final response = await http.post(
        Uri.parse('${ApiConfig.restaurantBase}/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode(body),
      ).timeout(ApiConfig.timeoutDuration);
      
      
      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'restaurant': data['restaurant'] ?? data,
          'message': data['message'] ?? 'Restaurant created successfully',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to create restaurant',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  


  // ========== UPDATE RESTAURANT (Owner only) ==========
  // PUT /restaurant/{id}
  // Requires: Authorization header
  // Body: { name?, address?, latitude?, longitude?, dineIn?, pan?, photo? } - any field to update
  // Returns: Updated restaurant object
  Future<Map<String, dynamic>> updateRestaurant({
    required String restaurantId,
    String? name,
    String? address,
    double? latitude,
    double? longitude,
    bool? dineIn,
    String? pan,
    String? photo,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (name != null) body['name'] = name;
      if (address != null) body['address'] = address;
      if (latitude != null) body['latitude'] = latitude;
      if (longitude != null) body['longitude'] = longitude;
      if (dineIn != null) body['dineIn'] = dineIn;
      if (pan != null) body['pan'] = pan;
      if (photo != null) body['photo'] = photo;
      
      final response = await http.put(
        Uri.parse('${ApiConfig.restaurantBase}/$restaurantId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode(body),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'restaurant': data['restaurant'] ?? data,
          'message': data['message'] ?? 'Restaurant updated successfully',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to update restaurant',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== DELETE RESTAURANT (Owner only) ==========
  // DELETE /restaurant/{id}
  // Requires: Authorization header
  // Returns: { message }
  Future<Map<String, dynamic>> deleteRestaurant({required String restaurantId}) async {
    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.restaurantBase}/$restaurantId'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'Restaurant deleted successfully',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to delete restaurant',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== GET RESTAURANT BY ID ==========
  // GET /restaurant/{id}
  // Returns: Restaurant object
  Future<Map<String, dynamic>> getById({required String restaurantId}) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.restaurantBase}/rest?id=$restaurantId'),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'restaurant': data['restaurant'] ?? data,
          'message': 'Restaurant fetched successfully',
        };
      } else {
        return {
          'success': false,
          'message': 'Restaurant not found',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
}

// ============================================================================
// MENU SERVICE - Handle menu items operations
// ============================================================================

class MenuService {
  static final MenuService _instance = MenuService._internal();
  
  factory MenuService() {
    return _instance;
  }
  
  MenuService._internal();
  
  late String _accessToken;
  
  void setAccessToken(String token) {
    _accessToken = token;
  }
  
  // ========== GET ALL MENUS ==========
  // GET /menu/
  // Returns: Array of all menu items from all restaurants
  Future<Map<String, dynamic>> getAllMenus() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.menuBase}/'),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'menus': data['menus'] ?? data,
          'message': 'Menus fetched successfully',
        };
      } else {
        return {
          'success': false,
          'message': 'Failed to fetch menus',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== GET MENUS BY RESTAURANT ==========
  // GET /menu/?restaurant_id=query
  // Returns: Array of menu items for a specific restaurant
  Future<Map<String, dynamic>> getMenusByRestaurant({required String restaurantId}) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.menuBase}/restaurant?restaurant_id=$restaurantId'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'menus': data['menus'] ?? data,
          'message': 'Menus fetched successfully',
        };
      } else {
        return {
          'success': false,
          'message': 'No menus found for restaurant',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== GET SPECIFIC MENU ITEM ==========
  // GET /menu/single/{id}
  // Returns: Menu item object
  Future<Map<String, dynamic>> getMenu({required String menuId}) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.menuBase}/single?id=$menuId'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        
        // Handle both response formats: { menu: {...} } or { menus: [...] }
        dynamic menuItem;
        if (data['menu'] != null) {
          menuItem = data['menu'];
        } else if (data['menus'] != null && data['menus'] is List && (data['menus'] as List).isNotEmpty) {
          menuItem = data['menus'][0];
        } else {
          menuItem = data;
        }
        return {
          'success': true,
          'menu': menuItem,
          'message': 'Menu fetched successfully',
        };
      } else {
        return {
          'success': false,
          'message': 'Menu not found',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }


  // get menus near user location
  Future<Map<String, dynamic>> getMenusByLocation({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.menuBase}/location?lat=$latitude&lng=$longitude'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'menus': data['menus'] ?? data,
          'message': 'Menus fetched successfully',
        };
      } else {
        return {
          'success': false,
          'message': 'No menus found for this location',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  // Legacy compatibility - pincode-based menu fetch is deprecated.
  Future<Map<String, dynamic>> getMenusByPincode({required String pincode}) async {
    return {
      'success': false,
      'message': 'Pincode menu lookup is deprecated. Please update to location-based search.',
    };
  }
/*
  // ========== GET MENUS BY LOCATION ==========
  // GET /menus/location?lat={lat}&lng={lng}
  // Returns: List of menu items from restaurants near the given coordinates (geohash-based)
  Future<Map<String, dynamic>> getMenusByLocation({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.menuBase}/location?lat=$latitude&lng=$longitude'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': data['success'] ?? false,
          'menus': data['menus'] ?? [],
          'message': data['message'] ?? '',
        };
      } else {
        return {
          'success': false,
          'message': 'Failed to fetch menus: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
*/
  
  // ========== CREATE MENU ITEM (Owner only) ==========
  // POST /menu/
  // Requires: Authorization header
  // Body: { restaurant_id, name, price, details?, photo? }
  // Returns: Created menu item object
  Future<Map<String, dynamic>> createMenu({
    required String restaurantId,
    required String name,
    required double price,
    String? details,
    String? photo,
  }) async {
    try {
      final body = {
        'restaurant_id': restaurantId,
        'name': name,
        'price': price,
      };
      if (details != null) body['details'] = details;
      if (photo != null) body['photo'] = photo;
      
      final response = await http.post(
        Uri.parse('${ApiConfig.menuBase}/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode(body),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'menu': data['menu'] ?? data,
          'message': data['message'] ?? 'Menu created successfully',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to create menu',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== UPDATE MENU ITEM (Owner only) ==========
  // PUT /menu/{id}
  // Requires: Authorization header
  // Body: { name?, price?, details?,  photo? }
  // Returns: Updated menu item object
  Future<Map<String, dynamic>> updateMenu({
    required String menuId,
    String? name,
    double? price,
    String? details,
    String? photo,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (name != null) body['name'] = name;
      if (price != null) body['price'] = price;
      if (details != null) body['details'] = details;
      if (photo != null) body['photo'] = photo;
      
      final response = await http.put(
        Uri.parse('${ApiConfig.menuBase}/$menuId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode(body),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'menu': data['menu'] ?? data,
          'message': data['message'] ?? 'Menu updated successfully',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to update menu',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== DELETE MENU ITEM (Owner only) ==========
  // DELETE /menu/{id}
  // Requires: Authorization header
  // Returns: { message }
  Future<Map<String, dynamic>> deleteMenu({required String menuId}) async {
    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.menuBase}/$menuId'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'Menu deleted successfully',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to delete menu',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
}

// ============================================================================
// CART SERVICE - Handle shopping cart operations
// ============================================================================

class CartService {
  static final CartService _instance = CartService._internal();
  
  factory CartService() {
    return _instance;
  }
  
  CartService._internal();
  
  late String _accessToken;
  
  void setAccessToken(String token) {
    _accessToken = token;
  }
  
  // ========== GET USER'S CART ==========
  // GET /cart/my
  // Requires: Authorization header
  // Returns: User's cart object with items populated
  Future<Map<String, dynamic>> getCart() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.cartBase}/my'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'cart': data is Map && data.containsKey('_id') ? data : (data['cart'] ?? data),
          'message': 'Cart fetched successfully',
        };
      } else if (response.statusCode == 404) {
        return {
          'success': true,
          'message': 'Add Items to Cart',
        };
      } else {
        return {
          'success': false,
          'message': 'Failed to fetch cart',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== ADD ITEM TO CART ==========
  // POST /cart/add
  // Requires: Authorization header
  // Body: { menuId, quantity }
  // Returns: Updated cart object
  Future<Map<String, dynamic>> addToCart({
    required String menuId,
    int quantity = 1,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.cartBase}/add'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode({
          'menuId': menuId,
          'quantity': quantity,
        }),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'cart': data['cart'] ?? data,
          'message': data['message'] ?? 'Item added to cart',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to add item',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== REMOVE ITEM FROM CART ==========
  // POST /cart/remove
  // Requires: Authorization header
  // Body: { menuId }
  // Returns: Updated cart object
  Future<Map<String, dynamic>> removeFromCart({required String menuId}) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.cartBase}/remove'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode({'menuId': menuId}),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'cart': data['cart'] ?? data,
          'message': data['message'] ?? 'Item removed from cart',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to remove item',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== UPDATE CART ITEM QUANTITY ==========
  // POST /cart/update-quantity
  // Requires: Authorization header
  // Body: { menuId, quantity }
  // Returns: Updated cart object
  Future<Map<String, dynamic>> updateCartItemQuantity({
    required String menuId,
    required int quantity,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.cartBase}/update-quantity'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode({
          'menuId': menuId,
          'quantity': quantity,
        }),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'cart': data['cart'] ?? data,
          'message': 'Quantity updated',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to update quantity',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== CLEAR CART ==========
  // DELETE /cart/clear
  // Requires: Authorization header
  // Returns: { message }
  Future<Map<String, dynamic>> clearCart() async {
    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.cartBase}/clear'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'Cart cleared',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to clear cart',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
}

// ============================================================================
// ORDER SERVICE - Handle order operations
// ============================================================================

class OrderService {
  static final OrderService _instance = OrderService._internal();
  
  factory OrderService() {
    return _instance;
  }
  
  OrderService._internal();
  
  late String _accessToken;
  
  void setAccessToken(String token) {
    _accessToken = token;
  }
  
  // ========== GET RESTAURANT'S ORDERS (Owner only) ==========
  // GET /restaurants/orders
  // Requires: Authorization header
  // Returns: Array of restaurant's orders with completed payments
  Future<Map<String, dynamic>> getRestaurantOrders() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.orderBase}/restaurant/orders'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        // Handle both formats: array or wrapped
        dynamic orders;
        if (data is List) {
          orders = data;
        } else if (data is Map && data['orders'] != null) {
          orders = data['orders'];
        } else {
          orders = [];
        }
        
        return {
          'success': true,
          'orders': orders,
          'message': 'Restaurant orders fetched successfully',
        };
      } else {
        return {
          'success': false,
          'message': 'Failed to fetch restaurant orders',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== GET USER'S ORDERS ==========
  // GET /order/
  // Requires: Authorization header
  // Returns: Array of user's orders or wrapped as { success: true, orders: [...] }
  Future<Map<String, dynamic>> getOrders() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.orderBase}/'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        // Handle both formats:
        // 1. Raw array: [...orders...]
        // 2. Wrapped: { success: true, orders: [...] }
        dynamic orders;
        if (data is List) {
          orders = data;
        } else if (data is Map && data['orders'] != null) {
          orders = data['orders'];
        } else {
          orders = [];
        }
        
        return {
          'success': true,
          'orders': orders,
          'message': 'Orders fetched successfully',
        };
      } else {
        return {
          'success': false,
          'message': 'Failed to fetch orders',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== GET SPECIFIC ORDER ==========
  // GET /order/{id}
  // Requires: Authorization header
  // Returns: Order object with items and payment details
  Future<Map<String, dynamic>> getOrder({required String orderId}) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.orderBase}/$orderId'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['orders'] ?? data;
        
      } else {
        return {
          'success': false,
          'message': 'Order not found',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== CHECKOUT - PHASE 1: CREATE ORDER FROM CART ==========
  // POST /order/checkout
  // Requires: Authorization header
  // Body: { address }
  // Returns: { message, order_id, total, order }
  Future<Map<String, dynamic>> checkout({required String address}) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.orderBase}/checkout'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode({'address': address}),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'order_id': data['order_id'],
          'total': data['total'],
          'order': data['order'],
          'message': data['message'] ?? 'Order created successfully',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Checkout failed',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== PROCESS PAYMENT - PHASE 2 ==========
  // POST /order/payment/process
  // Requires: Authorization header
  // Body: { order_id, amount, paymentType }
  // Returns: { message, order_id, payment_id, transactionId, order_status, payment_status }
  Future<Map<String, dynamic>> processPayment({
    required String orderId,
    required double amount,
    required String paymentType,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.orderBase}/payment/process'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode({
          'order_id': orderId,
          'amount': amount,
          'paymentType': paymentType,
        }),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'order_id': data['order_id'],
          'payment_id': data['payment_id'],
          'transactionId': data['transactionId'],
          'order_status': data['order_status'],
          'payment_status': data['payment_status'],
          'message': data['message'] ?? 'Payment processed successfully',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Payment processing failed',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== UPDATE ORDER STATUS ==========
  // PUT /order/{id}/status
  // Requires: Authorization header
  // Body: { status }
  // Returns: { message, order }
  Future<Map<String, dynamic>> updateOrderStatus({
    required String orderId,
    required String status,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('${ApiConfig.orderBase}/$orderId/status'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode({'status': status}),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'order': data['order'] ?? data,
          'message': data['message'] ?? 'Order status updated',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to update order status',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== DELETE ORDER ==========
  // DELETE /order/{id}
  // Requires: Authorization header
  // Returns: { message }
  Future<Map<String, dynamic>> deleteOrder({required String orderId}) async {
    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.orderBase}/$orderId'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'Order deleted successfully',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to delete order',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
}

// ============================================================================
// SEARCH SERVICE - Handle search operations
// ============================================================================

class SearchService {
  static final SearchService _instance = SearchService._internal();
  
  factory SearchService() {
    return _instance;
  }
  
  SearchService._internal();
  
  // ========== SEARCH DISHES AND RESTAURANTS (geo-based) ==========
  // GET /search?query=searchterm&lat=..&lng=..
  // Returns: { dishes: [], restaurants: [] }
  Future<Map<String, dynamic>> search({
    required String query,
    double? latitude,
    double? longitude,
    String? pincode, // deprecated
  }) async {
    try {
      if (latitude == null || longitude == null) {
        return {
          'success': false,
          'message': 'Location (lat/lng) is required for search.',
        };
      }

      final response = await http.get(
        Uri.parse(
            '${ApiConfig.searchBase}?query=$query&lat=$latitude&lng=$longitude'),
      ).timeout(ApiConfig.timeoutDuration);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'dishes': data['dishes'] ?? [],
          'restaurants': data['restaurants'] ?? [],
          'message': 'Search completed',
        };
      } else {
        return {
          'success': false,
          'message': 'No results found',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== GET SEARCH SUGGESTIONS ==========
  // GET /search/suggestions?query=searchterm
  // Returns: Array of suggestion strings
  Future<Map<String, dynamic>> getSearchSuggestions({required String query}) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.searchBase}/suggestions?query=$query'),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'suggestions': data['suggestions'] ?? [],
          'message': 'Suggestions fetched',
        };
      } else {
        return {
          'success': false,
          'message': 'No suggestions available',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
}

// ============================================================================
// UPLOAD SERVICE - Handle image uploads to ImageKit
// ============================================================================

class UploadService {
  static final UploadService _instance = UploadService._internal();
  
  factory UploadService() {
    return _instance;
  }
  
  UploadService._internal();
  
  late String _accessToken;
  
  void setAccessToken(String token) {
    _accessToken = token;
  }
  
  // ========== UPLOAD IMAGE ==========
  // POST /upload (multipart form-data)
  // Requires: 'image' field with file
  // Returns: { url }
  Future<Map<String, dynamic>> uploadImage({
    required List<int> imageBytes,
    required String fileName,
  }) async {
    try {
      
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConfig.uploadBase}/'),
      )
        ..files.add(http.MultipartFile.fromBytes(
          'image',
          imageBytes,
          filename: fileName,
        ));
      
      // Include auth token if available
      request.headers['Authorization'] = 'Bearer $_accessToken';
      
      final response = await request.send().timeout(ApiConfig.timeoutDuration);
      final responseData = await response.stream.bytesToString();
      
      
      final data = jsonDecode(responseData);
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        return {
          'success': true,
          'url': data['url'],
          'message': data['message'] ?? 'Image uploaded successfully',
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Failed to upload image',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Upload error: $e',
      };
    }
  }
}

// ============================================================================
// LOCATION SERVICE - Reverse geocode via backend helper
// ============================================================================

class LocationService {
  static final LocationService _instance = LocationService._internal();

  factory LocationService() {
    return _instance;
  }

  LocationService._internal();

  Future<Map<String, dynamic>> reverseGeocode({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final response = await http.get(
        Uri.parse(
            '${ApiConfig.locationBase}/reverse-geocode?lat=$latitude&lng=$longitude'),
      ).timeout(ApiConfig.timeoutDuration);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'address': data['address'],
          'raw': data['raw'],
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to reverse geocode',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
}

// ============================================================================
// KYC SERVICE - PAN verification via backend Setu integration
// ============================================================================

class KycService {
  static final KycService _instance = KycService._internal();

  factory KycService() {
    return _instance;
  }

  KycService._internal();

  late String _accessToken;

  void setAccessToken(String token) {
    _accessToken = token;
  }

  Future<Map<String, dynamic>> verifyPan({
    required String pan,
    required String reason,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.kycBase}/pan/verify'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode({
          'pan': pan,
          'consent': 'Y',
          'reason': reason,
        }),
      ).timeout(ApiConfig.timeoutDuration);

      // Check if response is JSON before parsing
      if (response.headers['content-type']?.contains('application/json') != true) {
        return {
          'success': false,
          'message': 'Server returned non-JSON response',
          'details': response.body.substring(0, 200),
        };
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {
          'success': true,
          'verificationStatus': data['verificationStatus'],
          'setuResponse': data['setuResponse'],
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'PAN verification failed',
          'details': data,
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error verifying PAN: $e',
      };
    }
  }
}

// ============================================================================
// REVIEW SERVICE - Handle review operations
// ============================================================================

class ReviewService {
  static final ReviewService _instance = ReviewService._internal();
  
  factory ReviewService() {
    return _instance;
  }
  
  ReviewService._internal();
  
  late String _accessToken;
  
  void setAccessToken(String token) {
    _accessToken = token;
  }
  
  // ========== GET RESTAURANT REVIEWS ==========
  // GET /reviews/restaurant/:restaurantId
  // Query params: limit, skip, sortBy, menuId
  Future<Map<String, dynamic>> getRestaurantReviews({
    required String restaurantId,
    int limit = 10,
    int skip = 0,
    String? menuId,
    String sortBy = 'trustScore',
  }) async {
    try {
      String url = '${ApiConfig.reviewBase}/restaurant/$restaurantId?limit=$limit&skip=$skip&sortBy=$sortBy';
      if (menuId != null) {
        url += '&menuId=$menuId';
      }
      
      final response = await http.get(
        Uri.parse(url),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'reviews': data['reviews'] ?? [],
          'total': data['total'] ?? 0,
          'averageRating': data['averageRating'] ?? 0.0,
          'totalReviews': data['totalReviews'] ?? 0,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to fetch reviews',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== GET MENU REVIEWS ==========
  // GET /reviews/menu/:menuId
  Future<Map<String, dynamic>> getMenuReviews({
    required String menuId,
    int limit = 10,
    int skip = 0,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.reviewBase}/menu/$menuId?limit=$limit&skip=$skip'),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'reviews': data['reviews'] ?? [],
          'total': data['total'] ?? 0,
          'averageRating': data['averageRating'] ?? 0.0,
          'totalReviews': data['totalReviews'] ?? 0,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to fetch reviews',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== GET MY REVIEWS ==========
  // GET /reviews/my-reviews
  Future<Map<String, dynamic>> getMyReviews({
    int limit = 20,
    int skip = 0,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.reviewBase}/my-reviews?limit=$limit&skip=$skip'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'reviews': data['reviews'] ?? [],
          'total': data['total'] ?? 0,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to fetch reviews',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== CREATE REVIEW ==========
  // POST /reviews
  Future<Map<String, dynamic>> createReview({
    required String orderId,
    required int rating,
    String? comment,
    String? menuId,
    String? deviceId,
  }) async {
    try {
      final body = {
        'orderId': orderId,
        'rating': rating,
      };
      if (comment != null) body['comment'] = comment;
      if (menuId != null) body['menuId'] = menuId;
      if (deviceId != null) body['deviceId'] = deviceId;
      
      final response = await http.post(
        Uri.parse('${ApiConfig.reviewBase}/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
          if (deviceId != null) 'x-device-id': deviceId,
        },
        body: jsonEncode(body),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'review': data['review'],
          'message': data['message'] ?? 'Review created successfully',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to create review',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== UPVOTE REVIEW ==========
  // POST /reviews/:reviewId/upvote
  Future<Map<String, dynamic>> upvoteReview(String reviewId) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.reviewBase}/$reviewId/upvote'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'upvotes': data['upvotes'] ?? 0,
          'hasUpvoted': data['hasUpvoted'] ?? false,
          'message': data['message'] ?? 'Review upvoted',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to upvote review',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== REPORT REVIEW ==========
  // POST /reviews/:reviewId/report
  Future<Map<String, dynamic>> reportReview(String reviewId, String reason) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.reviewBase}/$reviewId/report'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode({'reason': reason}),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'Review reported successfully',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to report review',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== GET REVIEW BY ORDER ==========
  // GET /reviews/order/:orderId
  Future<Map<String, dynamic>> getReviewByOrder(String orderId) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.reviewBase}/order/$orderId'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'exists': data['exists'] ?? false,
          'review': data['review'],
          'canReview': data['canReview'] ?? false,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to fetch review',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== UPDATE REVIEW ==========
  // PUT /reviews/:reviewId
  Future<Map<String, dynamic>> updateReview({
    required String reviewId,
    int? rating,
    String? comment,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (rating != null) body['rating'] = rating;
      if (comment != null) body['comment'] = comment;
      
      final response = await http.put(
        Uri.parse('${ApiConfig.reviewBase}/$reviewId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode(body),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'review': data['review'],
          'message': data['message'] ?? 'Review updated successfully',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to update review',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== DELETE REVIEW ==========
  // DELETE /reviews/:reviewId
  Future<Map<String, dynamic>> deleteReview(String reviewId) async {
    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.reviewBase}/$reviewId'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'Review deleted successfully',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to delete review',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
}

// ============================================================================
// ADMIN SERVICE - Handle admin operations
// ============================================================================

class AdminService {
  static final AdminService _instance = AdminService._internal();
  
  factory AdminService() {
    return _instance;
  }
  
  AdminService._internal();
  
  late String _accessToken;
  
  void setAccessToken(String token) {
    _accessToken = token;
  }
  
  // ========== GET DATABASE STATS ==========
  Future<Map<String, dynamic>> getDatabaseStats() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.adminBase}/stats'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'statistics': data['statistics'] ?? {},
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to fetch stats',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== GET ALL USERS ==========
  Future<Map<String, dynamic>> getAllUsers() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.adminBase}/users'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'users': data['users'] ?? [],
          'totalUsers': data['totalUsers'] ?? 0,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to fetch users',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== GET ALL RESTAURANTS ==========
  Future<Map<String, dynamic>> getAllRestaurants() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.adminBase}/restaurants'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'restaurants': data['restaurants'] ?? [],
          'totalRestaurants': data['totalRestaurants'] ?? 0,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to fetch restaurants',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== GET ALL ORDERS ==========
  Future<Map<String, dynamic>> getAllOrders() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.adminBase}/orders'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'orders': data['orders'] ?? [],
          'totalOrders': data['totalOrders'] ?? 0,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to fetch orders',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== GET ALL REVIEWS ==========
  Future<Map<String, dynamic>> getAllReviews({
    int limit = 50,
    int skip = 0,
    String filter = 'all',
  }) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.adminBase}/reviews?limit=$limit&skip=$skip&filter=$filter'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'reviews': data['reviews'] ?? [],
          'totalReviews': data['totalReviews'] ?? 0,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to fetch reviews',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== DELETE REVIEW ==========
  Future<Map<String, dynamic>> deleteReview(String reviewId) async {
    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.adminBase}/review/$reviewId'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'Review deleted successfully',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to delete review',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== TOGGLE REVIEW VISIBILITY ==========
  Future<Map<String, dynamic>> toggleReviewVisibility(String reviewId, bool isHidden) async {
    try {
      final response = await http.put(
        Uri.parse('${ApiConfig.adminBase}/review/$reviewId/visibility'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode({'isHidden': isHidden}),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'review': data['review'],
          'message': data['message'] ?? 'Review visibility updated',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to update review visibility',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== MARK REVIEW FAKE STATUS ==========
  Future<Map<String, dynamic>> markReviewFakeStatus({
    required String reviewId,
    required bool isFake,
    double? fakeReviewProbability,
  }) async {
    try {
      final body = <String, dynamic>{'isFake': isFake};
      if (fakeReviewProbability != null) {
        body['fakeReviewProbability'] = fakeReviewProbability;
      }
      
      final response = await http.put(
        Uri.parse('${ApiConfig.adminBase}/review/$reviewId/fake-status'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode(body),
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'review': data['review'],
          'message': data['message'] ?? 'Review fake status updated',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to update review fake status',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== GET ADMIN ACTIVITY LOGS ==========
  Future<Map<String, dynamic>> getActivityLogs({
    int limit = 100,
    int skip = 0,
    String? adminId,
    String? action,
  }) async {
    try {
      String url = '${ApiConfig.adminBase}/activity-logs?limit=$limit&skip=$skip';
      if (adminId != null) url += '&adminId=$adminId';
      if (action != null) url += '&action=$action';
      
      final response = await http.get(
        Uri.parse(url),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'logs': data['logs'] ?? [],
          'totalLogs': data['totalLogs'] ?? 0,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to fetch activity logs',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== DELETE USER ==========
  Future<Map<String, dynamic>> deleteUser(String userId) async {
    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.adminBase}/user/$userId'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'User deleted successfully',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to delete user',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // ========== DELETE RESTAURANT ==========
  Future<Map<String, dynamic>> deleteRestaurant(String restaurantId) async {
    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.adminBase}/restaurant/$restaurantId'),
        headers: {'Authorization': 'Bearer $_accessToken'},
      ).timeout(ApiConfig.timeoutDuration);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'Restaurant deleted successfully',
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to delete restaurant',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
}

// ============================================================================
// MAIN API SERVICE CLASS - Initialize and manage all services
// ============================================================================

class CravioApiService {
  static final CravioApiService _instance = CravioApiService._internal();
  
  factory CravioApiService() {
    return _instance;
  }
  
  CravioApiService._internal();
  
  late AuthService _authService;
  late UserService _userService;
  late RestaurantService _restaurantService;
  late MenuService _menuService;
  late CartService _cartService;
  late OrderService _orderService;
  late SearchService _searchService;
  late UploadService _uploadService;
  late LocationService _locationService;
  late KycService _kycService;
  late ReviewService _reviewService;
  late AdminService _adminService;
  
  Future<void> initialize(SharedPreferences? prefs) async {
    _authService = AuthService();
    await _authService.initialize(prefs);
    
    _userService = UserService();
    _restaurantService = RestaurantService();
    _menuService = MenuService();
    _cartService = CartService();
    _orderService = OrderService();
    _searchService = SearchService();
    _uploadService = UploadService();
    _locationService = LocationService();
    _kycService = KycService();
    _reviewService = ReviewService();
    _adminService = AdminService();
    
    // Set access token for all services
    if (_authService.accessToken != null) {
      _updateAccessTokens(_authService.accessToken!);
    }
  }
  
  void _updateAccessTokens(String token) {
    _userService.setAccessToken(token);
    _restaurantService.setAccessToken(token);
    _menuService.setAccessToken(token);
    _cartService.setAccessToken(token);
    _orderService.setAccessToken(token);
    _uploadService.setAccessToken(token);
    _kycService.setAccessToken(token);
    _reviewService.setAccessToken(token);
    _adminService.setAccessToken(token);
  }

  /// Public method to update access tokens in all services
  /// Called by SessionProvider after login/signup
  void updateAccessTokens(String token) {
    _updateAccessTokens(token);
  }
  
  // Getters for all services
  AuthService get auth => _authService;
  UserService get user => _userService;
  RestaurantService get restaurant => _restaurantService;
  MenuService get menu => _menuService;
  CartService get cart => _cartService;
  OrderService get order => _orderService;
  SearchService get search => _searchService;
  UploadService get upload => _uploadService;
  LocationService get location => _locationService;
  KycService get kyc => _kycService;
  ReviewService get review => _reviewService;
  AdminService get admin => _adminService;
}

// ============================================================================
// END OF FILE
// ============================================================================
