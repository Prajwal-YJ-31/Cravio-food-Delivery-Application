import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';

class AdminActivityLogsScreen extends StatefulWidget {
  const AdminActivityLogsScreen({Key? key}) : super(key: key);

  @override
  State<AdminActivityLogsScreen> createState() => _AdminActivityLogsScreenState();
}

class _AdminActivityLogsScreenState extends State<AdminActivityLogsScreen> {
  bool _isLoading = true;
  List<dynamic> _logs = [];
  String? _error;
  int _skip = 0;
  final int _limit = 50;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs({bool refresh = false}) async {
    if (refresh) {
      setState(() {
        _skip = 0;
        _logs = [];
        _hasMore = true;
      });
    }

    try {
      final apiService = CravioApiService();
      final result = await apiService.admin.getActivityLogs(
        limit: _limit,
        skip: _skip,
      );

      if (result['success'] == true) {
        setState(() {
          _logs.addAll(result['logs'] ?? []);
          _skip += _limit;
          _hasMore = (result['logs'] ?? []).length == _limit;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = result['message'] ?? 'Failed to load logs';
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
        title: const Text('Activity Logs'),
        backgroundColor: Colors.purple,
        elevation: 0,
      ),
      body: _isLoading && _logs.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _logs.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_error!),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => _loadLogs(refresh: true),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _logs.isEmpty
                  ? const Center(
                      child: Text('No activity logs found'),
                    )
                  : RefreshIndicator(
                      onRefresh: () => _loadLogs(refresh: true),
                      child: NotificationListener<ScrollNotification>(
                        onNotification: (notification) {
                          if (notification is ScrollEndNotification &&
                              notification.metrics.pixels >=
                                  notification.metrics.maxScrollExtent - 200) {
                            if (_hasMore && !_isLoading) {
                              _loadLogs();
                            }
                          }
                          return false;
                        },
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _logs.length + (_hasMore ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == _logs.length) {
                              return _hasMore
                                  ? const Padding(
                                      padding: EdgeInsets.all(16),
                                      child: Center(child: CircularProgressIndicator()),
                                    )
                                  : const SizedBox.shrink();
                            }
                            return _buildLogCard(_logs[index]);
                          },
                        ),
                      ),
                    ),
    );
  }

  Widget _buildLogCard(Map<String, dynamic> log) {
    final admin = log['admin'] ?? {};
    final action = log['action'] ?? 'unknown';
    final description = log['description'] ?? '';
    final targetType = log['targetType'] ?? '';
    final createdAt = log['createdAt'] != null
        ? DateTime.parse(log['createdAt'])
        : null;
    final metadata = log['metadata'] ?? {};

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getActionColor(action).withOpacity(0.1),
          child: Icon(
            _getActionIcon(action),
            color: _getActionColor(action),
          ),
        ),
        title: Text(
          _formatAction(action),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(description),
            if (admin['name'] != null)
              Text(
                'Admin: ${admin['name']}',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            if (targetType.isNotEmpty)
              Text(
                'Target: $targetType',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            if (createdAt != null)
              Text(
                DateFormat('MMM dd, yyyy • hh:mm a').format(createdAt),
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            if (metadata.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Metadata: ${metadata.toString()}',
                  style: const TextStyle(fontSize: 11),
                ),
              ),
            ],
          ],
        ),
        isThreeLine: true,
      ),
    );
  }

  String _formatAction(String action) {
    return action
        .split('_')
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }

  IconData _getActionIcon(String action) {
    if (action.contains('review')) {
      if (action.contains('delete')) return Icons.delete;
      if (action.contains('hide')) return Icons.visibility_off;
      if (action.contains('restore')) return Icons.restore;
      return Icons.reviews;
    }
    if (action.contains('user')) return Icons.person;
    if (action.contains('restaurant')) return Icons.restaurant;
    if (action.contains('order')) return Icons.shopping_bag;
    return Icons.info;
  }

  Color _getActionColor(String action) {
    if (action.contains('delete')) return Colors.red;
    if (action.contains('hide')) return Colors.orange;
    if (action.contains('restore') || action.contains('approved')) return Colors.green;
    return Colors.blue;
  }
}
