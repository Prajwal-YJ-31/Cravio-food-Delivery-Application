class ReviewModel {
  final String id;
  final String orderId;
  final String userId;
  final String restaurantId;
  final String? menuId;
  final int rating;
  final String? comment;
  final double trustScore;
  final double confidence;
  final bool isFake;
  final double fakeReviewProbability;
  final int upvotes;
  final int reports;
  final bool isHidden;
  final OwnerReply? ownerReply;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Map<String, dynamic>? user;
  final Map<String, dynamic>? restaurant;
  final Map<String, dynamic>? menu;

  ReviewModel({
    required this.id,
    required this.orderId,
    required this.userId,
    required this.restaurantId,
    this.menuId,
    required this.rating,
    this.comment,
    this.trustScore = 0.5,
    this.confidence = 0.5,
    this.isFake = false,
    this.fakeReviewProbability = 0.0,
    this.upvotes = 0,
    this.reports = 0,
    this.isHidden = false,
    this.ownerReply,
    required this.createdAt,
    required this.updatedAt,
    this.user,
    this.restaurant,
    this.menu,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    return ReviewModel(
      id: json['_id'] ?? json['id'] ?? '',
      orderId: json['order'] is String ? json['order'] : json['order']?['_id'] ?? '',
      userId: json['user'] is String ? json['user'] : json['user']?['_id'] ?? '',
      restaurantId: json['restaurant'] is String ? json['restaurant'] : json['restaurant']?['_id'] ?? '',
      menuId: json['menu'] is String ? json['menu'] : json['menu']?['_id'],
      rating: json['rating'] ?? 0,
      comment: json['comment'],
      trustScore: (json['trustScore'] ?? 0.5).toDouble(),
      confidence: (json['confidence'] ?? 0.5).toDouble(),
      isFake: json['isFake'] ?? false,
      fakeReviewProbability: (json['fakeReviewProbability'] ?? 0.0).toDouble(),
      upvotes: json['upvotes'] ?? 0,
      reports: json['reports'] ?? 0,
      isHidden: json['isHidden'] ?? false,
      ownerReply: json['ownerReply'] != null ? OwnerReply.fromJson(json['ownerReply']) : null,
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : DateTime.now(),
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt']) : DateTime.now(),
      user: json['user'] is Map ? json['user'] : null,
      restaurant: json['restaurant'] is Map ? json['restaurant'] : null,
      menu: json['menu'] is Map ? json['menu'] : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'order': orderId,
      'user': userId,
      'restaurant': restaurantId,
      'menu': menuId,
      'rating': rating,
      'comment': comment,
      'trustScore': trustScore,
      'confidence': confidence,
      'isFake': isFake,
      'fakeReviewProbability': fakeReviewProbability,
      'upvotes': upvotes,
      'reports': reports,
      'isHidden': isHidden,
      'ownerReply': ownerReply?.toJson(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}

class OwnerReply {
  final String reply;
  final DateTime repliedAt;
  final String repliedBy;

  OwnerReply({
    required this.reply,
    required this.repliedAt,
    required this.repliedBy,
  });

  factory OwnerReply.fromJson(Map<String, dynamic> json) {
    return OwnerReply(
      reply: json['reply'] ?? '',
      repliedAt: json['repliedAt'] != null ? DateTime.parse(json['repliedAt']) : DateTime.now(),
      repliedBy: json['repliedBy'] is String ? json['repliedBy'] : json['repliedBy']?['_id'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'reply': reply,
      'repliedAt': repliedAt.toIso8601String(),
      'repliedBy': repliedBy,
    };
  }
}
