/// Safely extract nested values from dynamic data
class DataHelpers {
  /// Get a string value safely, with fallback
  static String getString(dynamic obj, String key, {String defaultValue = ''}) {
    try {
      if (obj == null) return defaultValue;
      if (obj.containsKey(key)) {
        return obj[key]?.toString() ?? defaultValue;
      }
      return defaultValue;
    } catch (e) {
      return defaultValue;
    }
  }

  /// Get a numeric value safely
  static num getNumber(dynamic obj, String key, {num defaultValue = 0}) {
    try {
      if (obj == null) return defaultValue;
      if (obj is Map && obj.containsKey(key)) {
        final value = obj[key];
        if (value is num) return value;
        if (value is String) return num.tryParse(value) ?? defaultValue;
        return defaultValue;
      }
      return defaultValue;
    } catch (e) {
      return defaultValue;
    }
  }

  /// Get an int value safely
  static int getInt(dynamic obj, String key, {int defaultValue = 0}) {
    return getNumber(obj, key, defaultValue: defaultValue).toInt();
  }

  /// Get a double value safely
  static double getDouble(dynamic obj, String key, {double defaultValue = 0.0}) {
    return getNumber(obj, key, defaultValue: defaultValue).toDouble();
  }

  /// Get a nested value safely (e.g., "user.address" or "menuId.price")
  static dynamic getNested(dynamic obj, String path, {dynamic defaultValue}) {
    try {
      if (obj == null) return defaultValue;
      
      final keys = path.split('.');
      dynamic current = obj;
      
      for (final key in keys) {
        if (current is Map && current.containsKey(key)) {
          current = current[key];
        } else {
          return defaultValue;
        }
      }
      return current ?? defaultValue;
    } catch (e) {
      return defaultValue;
    }
  }

  /// Get nested string safely
  static String getNestedString(dynamic obj, String path, {String defaultValue = ''}) {
    final value = getNested(obj, path, defaultValue: defaultValue);
    return value?.toString() ?? defaultValue;
  }

  /// Get nested number safely
  static num getNestedNumber(dynamic obj, String path, {num defaultValue = 0}) {
    final value = getNested(obj, path, defaultValue: defaultValue);
    if (value is num) return value;
    if (value is String) return num.tryParse(value) ?? defaultValue;
    return defaultValue;
  }

  /// Get nested double safely
  static double getNestedDouble(dynamic obj, String path, {double defaultValue = 0.0}) {
    return getNestedNumber(obj, path, defaultValue: defaultValue).toDouble();
  }

  /// Get list safely
  static List<dynamic> getList(dynamic obj, String key, {List<dynamic> defaultValue = const []}) {
    try {
      if (obj == null) return defaultValue;
      if (obj is Map && obj.containsKey(key)) {
        final value = obj[key];
        if (value is List) return value;
        return defaultValue;
      }
      return defaultValue;
    } catch (e) {
      return defaultValue;
    }
  }

  /// Get map safely
  static Map<String, dynamic> getMap(dynamic obj, String key, {Map<String, dynamic>? defaultValue}) {
    try {
      if (obj == null) return defaultValue ?? {};
      if (obj is Map && obj.containsKey(key)) {
        final value = obj[key];
        if (value is Map) return Map<String, dynamic>.from(value);
        return defaultValue ?? {};
      }
      return defaultValue ?? {};
    } catch (e) {
      return defaultValue ?? {};
    }
  }

  /// Get bool safely
  static bool getBool(dynamic obj, String key, {bool defaultValue = false}) {
    try {
      if (obj == null) return defaultValue;
      if (obj is Map && obj.containsKey(key)) {
        final value = obj[key];
        if (value is bool) return value;
        if (value is String) return value.toLowerCase() == 'true';
        return defaultValue;
      }
      return defaultValue;
    } catch (e) {
      return defaultValue;
    }
  }
}
