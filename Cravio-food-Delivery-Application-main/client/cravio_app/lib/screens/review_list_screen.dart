import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/review_model.dart';
import 'package:intl/intl.dart';

class ReviewListScreen extends StatefulWidget {
  final String? restaurantId;
  final String? menuId;
  final String title;

  const ReviewListScreen({
    Key? key,
    this.restaurantId,
    this.menuId,
    required this.title,
  }) : super(key: key);

  @override
  State<ReviewListScreen> createState() => _ReviewListScreenState();
}

class _ReviewListScreenState extends State<ReviewListScreen> {
  bool _isLoading = true;
  List<dynamic> _reviews = [];
  double _averageRating = 0.0;
  int _totalReviews = 0;
  String? _error;
  int _skip = 0;
  final int _limit = 10;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _loadReviews();
  }

  Future<void> _loadReviews({bool refresh = false}) async {
    if (refresh) {
      setState(() {
        _skip = 0;
        _reviews = [];
        _hasMore = true;
      });
    }

    try {
      final apiService = CravioApiService();
      Map<String, dynamic> result;

      if (widget.menuId != null) {
        result = await apiService.review.getMenuReviews(
          menuId: widget.menuId!,
          limit: _limit,
          skip: _skip,
        );
      } else if (widget.restaurantId != null) {
        result = await apiService.review.getRestaurantReviews(
          restaurantId: widget.restaurantId!,
          limit: _limit,
          skip: _skip,
        );
      } else {
        setState(() {
          _error = 'No restaurant or menu ID provided';
          _isLoading = false;
        });
        return;
      }

      if (result['success'] == true) {
        setState(() {
          _reviews.addAll(result['reviews'] ?? []);
          _averageRating = result['averageRating'] ?? 0.0;
          _totalReviews = result['totalReviews'] ?? 0;
          _skip += _limit;
          _hasMore = (result['reviews'] ?? []).length == _limit;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = result['message'] ?? 'Failed to load reviews';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Error: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        elevation: 0,
      ),
      body: _isLoading && _reviews.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _reviews.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_error!),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => _loadReviews(refresh: true),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    // Summary card
                    if (_totalReviews > 0)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        color: Colors.teal[50],
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.star, color: Colors.amber, size: 32),
                                const SizedBox(width: 8),
                                Text(
                                  _averageRating.toStringAsFixed(1),
                                  style: const TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Based on $_totalReviews ${_totalReviews == 1 ? 'review' : 'reviews'}',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[700],
                              ),
                            ),
                          ],
                        ),
                      ),
                    // Reviews list
                    Expanded(
                      child: _reviews.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.reviews, size: 64, color: Colors.grey[400]),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No reviews yet',
                                    style: TextStyle(
                                      fontSize: 18,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: () => _loadReviews(refresh: true),
                              child: NotificationListener<ScrollNotification>(
                                onNotification: (notification) {
                                  if (notification is ScrollEndNotification &&
                                      notification.metrics.pixels >=
                                          notification.metrics.maxScrollExtent - 200) {
                                    if (_hasMore && !_isLoading) {
                                      _loadReviews();
                                    }
                                  }
                                  return false;
                                },
                                child: ListView.builder(
                                  itemCount: _reviews.length + (_hasMore ? 1 : 0),
                                  itemBuilder: (context, index) {
                                    if (index == _reviews.length) {
                                      return _hasMore
                                          ? const Padding(
                                              padding: EdgeInsets.all(16),
                                              child: Center(child: CircularProgressIndicator()),
                                            )
                                          : const SizedBox.shrink();
                                    }

                                    final review = _reviews[index];
                                    return _buildReviewCard(review);
                                  },
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildReviewCard(Map<String, dynamic> review) {
    final user = review['user'] ?? {};
    final rating = review['rating'] ?? 0;
    final comment = review['comment'];
    final trustScore = (review['trustScore'] ?? 0.5).toDouble();
    final createdAt = review['createdAt'] != null
        ? DateTime.parse(review['createdAt'])
        : null;
    final upvotes = review['upvotes'] ?? 0;
    final ownerReply = review['ownerReply'];

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User info and rating
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: Colors.teal[100],
                  child: user['photo'] != null
                      ? ClipOval(
                          child: Image.network(
                            user['photo'],
                            width: 40,
                            height: 40,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Icon(Icons.person, color: Colors.teal[700]),
                          ),
                        )
                      : Icon(Icons.person, color: Colors.teal[700]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              user['name'] ?? 'Anonymous',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          if (user['isVerified'] == true)
                            Icon(Icons.verified, size: 16, color: Colors.green[700]),
                        ],
                      ),
                      if (createdAt != null)
                        Text(
                          DateFormat('MMM dd, yyyy').format(createdAt),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                    ],
                  ),
                ),
                // Rating stars
                Row(
                  children: List.generate(5, (index) {
                    return Icon(
                      index < rating ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                      size: 20,
                    );
                  }),
                ),
              ],
            ),
            // Trust score badge
            if (trustScore > 0.7)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.verified_user, size: 14, color: Colors.green[700]),
                    const SizedBox(width: 4),
                    Text(
                      'High Trust Score',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.green[700],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            // Comment
            if (comment != null && comment.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                comment,
                style: const TextStyle(fontSize: 14),
              ),
            ],
            // Owner reply
            if (ownerReply != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.business, size: 16, color: Colors.blue[700]),
                        const SizedBox(width: 4),
                        Text(
                          'Restaurant Owner',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue[700],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ownerReply['reply'] ?? '',
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              ),
            ],
            // Actions
            const SizedBox(height: 12),
            Row(
              children: [
                IconButton(
                  icon: Icon(Icons.thumb_up_outlined, size: 20),
                  onPressed: () => _upvoteReview(review['_id'] ?? review['id']),
                  tooltip: 'Upvote',
                ),
                Text(
                  upvotes > 0 ? upvotes.toString() : '',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: Icon(Icons.flag_outlined, size: 20),
                  onPressed: () => _reportReview(review['_id'] ?? review['id']),
                  tooltip: 'Report',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _upvoteReview(String reviewId) async {
    try {
      final apiService = CravioApiService();
      final result = await apiService.review.upvoteReview(reviewId);
      
      if (result['success'] == true) {
        _loadReviews(refresh: true);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(result['message'] ?? 'Failed to upvote')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _reportReview(String reviewId) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report Review'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Spam'),
              onTap: () => Navigator.pop(context, 'spam'),
            ),
            ListTile(
              title: const Text('Inappropriate'),
              onTap: () => Navigator.pop(context, 'inappropriate'),
            ),
            ListTile(
              title: const Text('Fake'),
              onTap: () => Navigator.pop(context, 'fake'),
            ),
            ListTile(
              title: const Text('Other'),
              onTap: () => Navigator.pop(context, 'other'),
            ),
          ],
        ),
      ),
    );

    if (reason != null) {
      try {
        final apiService = CravioApiService();
        final result = await apiService.review.reportReview(reviewId, reason);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'Review reported'),
              backgroundColor: result['success'] == true ? Colors.green : Colors.red,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      }
    }
  }
}
