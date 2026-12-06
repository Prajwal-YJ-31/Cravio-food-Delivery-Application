import 'user_model.dart';

class SessionModel {
  final UserModel? user;
  final String? accessToken;
  final String? refreshToken;
  final bool isAuthenticated;
  final String? errorMessage;
  

  SessionModel({
    this.user,
    this.accessToken,
    this.refreshToken,
    this.isAuthenticated = false,

    this.errorMessage,
  });

  factory SessionModel.initial() {
    return SessionModel(
      user: null,
      accessToken: null,
      refreshToken: null,
      isAuthenticated: false,
      errorMessage: null,
    );
  }

  SessionModel copyWith({
    UserModel? user,
    String? accessToken,
    String? refreshToken,
    bool? isAuthenticated,
    String? errorMessage,
  }) {
    return SessionModel(
      user: user ?? this.user,
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  // Helper to check if owner
  bool get isRestaurantOwner => user?.role == 'Restaurant Owner';
  bool get isRegularUser => user?.role == 'User';
  bool get isAdmin => user?.role == 'Admin';
}
