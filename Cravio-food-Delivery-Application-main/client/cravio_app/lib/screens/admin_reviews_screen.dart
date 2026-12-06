import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../utils/data_helpers.dart';

class AdminReviewsScreen extends StatefulWidget {
  const AdminReviewsScreen({Key? key}) : super(key: key);

  @override
  State<AdminReviewsScreen> createState() => _AdminReviewsScreenState();
}

class _AdminReviewsScreenState extends State<AdminReviewsScreen> {
  bool _isLoading = true;
  List<dynamic> _reviews = [];
  String? _error;
  String _filter = 'all';
  int _skip = 0;
  final int _limit = 20;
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
      final result = await apiService.admin.getAllReviews(
        limit: _limit,
        skip: _skip,
        filter: _filter,
      );

      if (result['success'] == true) {
        setState(() {
          _reviews.addAll(result['reviews'] ?? []);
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
        title: const Text('Manage Reviews'),
        backgroundColor: Colors.blue,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              setState(() {
                _filter = value;
              });
              _loadReviews(refresh: true);
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'all', child: Text('All Reviews')),
              const PopupMenuItem(value: 'fake', child: Text('Fake Reviews')),
              const PopupMenuItem(value: 'hidden', child: Text('Hidden Reviews')),
              const PopupMenuItem(value: 'reported', child: Text('Reported Reviews')),
            ],
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Icon(Icons.filter_list),
            ),
          ),
        ],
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
              : _reviews.isEmpty
                  ? const Center(
                      child: Text('No reviews found'),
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
                          padding: const EdgeInsets.all(16),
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
                            return _buildReviewCard(_reviews[index]);
                          },
                        ),
                      ),
                    ),
    );
  }

  Widget _buildReviewCard(Map<String, dynamic> review) {
    final user = review['user'] ?? {};
    final restaurant = review['restaurant'] ?? {};
    final menu = review['menu'];
    final rating = review['rating'] ?? 0;
    final comment = review['comment'];
    final trustScore = (review['trustScore'] ?? 0.5).toDouble();
    final confidence = (review['confidence'] ?? 0.5).toDouble();
    final isFake = review['isFake'] ?? false;
    final fakeProb = (review['fakeReviewProbability'] ?? 0.0).toDouble();
    final isHidden = review['isHidden'] ?? false;
    final reports = review['reports'] ?? 0;
    final upvotes = review['upvotes'] ?? 0;
    final createdAt = review['createdAt'] != null
        ? DateTime.parse(review['createdAt'])
        : null;
    final aiAnalysis = review['aiAnalysis'] ?? {};

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      child: ExpansionTile(
        initiallyExpanded: false,
        title: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user['name'] ?? 'Anonymous',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    restaurant['name'] ?? 'Restaurant',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Row(
              children: List.generate(5, (index) {
                return Icon(
                  index < rating ? Icons.star : Icons.star_border,
                  color: Colors.amber,
                  size: 16,
                );
              }),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (comment != null && comment.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  comment.length > 100 ? '${comment.substring(0, 100)}...' : comment,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                if (isFake)
                  Chip(
                    label: const Text('FAKE', style: TextStyle(fontSize: 10)),
                    backgroundColor: Colors.red[100],
                    labelStyle: TextStyle(color: Colors.red[700], fontWeight: FontWeight.bold),
                  ),
                if (isHidden)
                  Chip(
                    label: const Text('HIDDEN', style: TextStyle(fontSize: 10)),
                    backgroundColor: Colors.orange[100],
                    labelStyle: TextStyle(color: Colors.orange[700], fontWeight: FontWeight.bold),
                  ),
                if (reports > 0)
                  Chip(
                    label: Text('$reports REPORTS', style: const TextStyle(fontSize: 10)),
                    backgroundColor: Colors.purple[100],
                    labelStyle: TextStyle(color: Colors.purple[700], fontWeight: FontWeight.bold),
                  ),
              ],
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // AI Analysis Details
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
                          Icon(Icons.psychology, size: 20, color: Colors.blue[700]),
                          const SizedBox(width: 8),
                          const Text(
                            'AI Analysis',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildMetricRow('Trust Score', '${(trustScore * 100).toStringAsFixed(1)}%', trustScore),
                      _buildMetricRow('Confidence', '${(confidence * 100).toStringAsFixed(1)}%', confidence),
                      _buildMetricRow('Fake Probability', '${(fakeProb * 100).toStringAsFixed(1)}%', (1 - fakeProb).toDouble()),
                      if (aiAnalysis['modelVersion'] != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            'Model Version: ${aiAnalysis['modelVersion']}',
                            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Review Details
                _buildDetailRow('Restaurant', restaurant['name'] ?? 'N/A'),
                if (menu != null) _buildDetailRow('Menu Item', menu['name'] ?? 'N/A'),
                _buildDetailRow('Rating', '$rating/5'),
                _buildDetailRow('Upvotes', upvotes.toString()),
                _buildDetailRow('Reports', reports.toString()),
                if (createdAt != null)
                  _buildDetailRow('Date', DateFormat('MMM dd, yyyy • hh:mm a').format(createdAt)),
                // Full comment
                if (comment != null && comment.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Full Comment:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(comment),
                ],
                const SizedBox(height: 16),
                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _toggleVisibility(review),
                        icon: Icon(isHidden ? Icons.visibility : Icons.visibility_off),
                        label: Text(isHidden ? 'Show' : 'Hide'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.orange,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _markFakeStatus(review),
                        icon: Icon(isFake ? Icons.verified : Icons.cancel),
                        label: Text(isFake ? 'Mark Genuine' : 'Mark Fake'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: isFake ? Colors.green : Colors.red,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.delete),
                      color: Colors.red[700],
                      onPressed: () => _deleteReview(review),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricRow(String label, String value, double progress) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontSize: 13)),
              Text(
                value,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: progress,
            backgroundColor: Colors.grey[200],
            valueColor: AlwaysStoppedAnimation<Color>(
              progress > 0.7 ? Colors.green : progress > 0.4 ? Colors.orange : Colors.red,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.grey[700],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleVisibility(Map<String, dynamic> review) async {
    try {
      final apiService = CravioApiService();
      final result = await apiService.admin.toggleReviewVisibility(
        review['_id'] ?? review['id'],
        !(review['isHidden'] ?? false),
      );

      if (result['success'] == true) {
        _loadReviews(refresh: true);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'Review visibility updated'),
              backgroundColor: Colors.green,
            ),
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

  Future<void> _markFakeStatus(Map<String, dynamic> review) async {
    final isFake = review['isFake'] ?? false;
    final fakeProb = (review['fakeReviewProbability'] ?? 0.0).toDouble();

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isFake ? 'Mark as Genuine' : 'Mark as Fake'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(isFake
                ? 'Are you sure this review is genuine?'
                : 'Are you sure this review is fake?'),
            const SizedBox(height: 16),
            TextField(
              decoration: InputDecoration(
                labelText: 'Fake Probability (0-1)',
                hintText: fakeProb.toStringAsFixed(2),
              ),
              keyboardType: TextInputType.number,
              controller: TextEditingController(
                text: fakeProb.toStringAsFixed(2),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context, {
                'isFake': !isFake,
                'fakeReviewProbability': fakeProb,
              });
            },
            child: Text(
              'Confirm',
              style: TextStyle(color: isFake ? Colors.green[700] : Colors.red[700]),
            ),
          ),
        ],
      ),
    );

    if (result != null) {
      try {
        final apiService = CravioApiService();
        final apiResult = await apiService.admin.markReviewFakeStatus(
          reviewId: review['_id'] ?? review['id'],
          isFake: result['isFake'],
          fakeReviewProbability: result['fakeReviewProbability'],
        );

        if (apiResult['success'] == true) {
          _loadReviews(refresh: true);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(apiResult['message'] ?? 'Review status updated'),
                backgroundColor: Colors.green,
              ),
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
  }

  Future<void> _deleteReview(Map<String, dynamic> review) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Review'),
        content: const Text('Are you sure you want to delete this review? This action will be logged.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Delete',
              style: TextStyle(color: Colors.red[700]),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final apiService = CravioApiService();
        final result = await apiService.admin.deleteReview(review['_id'] ?? review['id']);

        if (result['success'] == true) {
          _loadReviews(refresh: true);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Review deleted successfully'),
                backgroundColor: Colors.green,
              ),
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
  }
}
