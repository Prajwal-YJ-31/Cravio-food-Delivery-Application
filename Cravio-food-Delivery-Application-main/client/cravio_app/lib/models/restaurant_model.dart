/// RestaurantModel - Matches backend restaurant schema
/// Fields: name, address, owner (userId), geo fields, pan verification, photo, timestamps
class RestaurantModel {
  final String id;
  final String name;
  final String address;
  final String? pincode; // legacy/optional
  final String owner; // User ID of the restaurant owner
  final String? photo;
  final double? latitude;
  final double? longitude;
  final String? geohash;
  final bool dineIn;
  final String? pan;
  final Map<String, dynamic>? panVerification;
  final DateTime createdAt;
  final DateTime updatedAt;

  RestaurantModel({
    required this.id,
    required this.name,
    required this.address,
    this.pincode,
    required this.owner,
    this.photo,
    this.latitude,
    this.longitude,
    this.geohash,
    this.dineIn = false,
    this.pan,
    this.panVerification,
    required this.createdAt,
    required this.updatedAt,
  });

  factory RestaurantModel.fromJson(Map<String, dynamic> json) {
    return RestaurantModel(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      address: json['address'] ?? '',
      pincode: json['pincode'],
      owner: json['owner'] ?? json['ownerId'] ?? '',
      photo: json['photo'],
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      geohash: json['geohash'],
      dineIn: json['dineIn'] ?? false,
      pan: json['pan'],
      panVerification: json['panVerification'] as Map<String, dynamic>?,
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
      'address': address,
      'pincode': pincode,
      'owner': owner,
      'photo': photo,
      'latitude': latitude,
      'longitude': longitude,
      'geohash': geohash,
      'dineIn': dineIn,
      'pan': pan,
      'panVerification': panVerification,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  RestaurantModel copyWith({
    String? id,
    String? name,
    String? address,
    String? pincode,
    String? owner,
    String? photo,
    double? latitude,
    double? longitude,
    String? geohash,
    bool? dineIn,
    String? pan,
    Map<String, dynamic>? panVerification,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return RestaurantModel(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      pincode: pincode ?? this.pincode,
      owner: owner ?? this.owner,
      photo: photo ?? this.photo,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      geohash: geohash ?? this.geohash,
      dineIn: dineIn ?? this.dineIn,
      pan: pan ?? this.pan,
      panVerification: panVerification ?? this.panVerification,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
