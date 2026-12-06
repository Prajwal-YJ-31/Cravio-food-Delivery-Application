class UserModel {
  final String id;
  final String name;
  final String email;
  final String role; // 'User' or 'Owner'
  final String? address;
  final String? photo;
  final String? phone;
  final bool phoneVerified;
  final bool isVerified;
  final String? userLabel; // 'verified', 'frequent_customer', null
  final DateTime createdAt;
  final DateTime updatedAt;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.address,
    this.photo,
    this.phone,
    this.phoneVerified = false,
    this.isVerified = false,
    this.userLabel,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      role: json['role'] ?? 'User',
      address: json['address'],
      photo: json['photo'],
      phone: json['phone'],
      phoneVerified: json['phoneVerified'] ?? false,
      isVerified: json['isVerified'] ?? false,
      userLabel: json['userLabel'],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'name': name,
      'email': email,
      'role': role,
      'address': address,
      'photo': photo,
      'phone': phone,
      'phoneVerified': phoneVerified,
      'isVerified': isVerified,
      'userLabel': userLabel,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? role,
    String? address,
    String? photo,
    String? phone,
    bool? phoneVerified,
    bool? isVerified,
    String? userLabel,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      address: address ?? this.address,
      photo: photo ?? this.photo,
      phone: phone ?? this.phone,
      phoneVerified: phoneVerified ?? this.phoneVerified,
      isVerified: isVerified ?? this.isVerified,
      userLabel: userLabel ?? this.userLabel,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
