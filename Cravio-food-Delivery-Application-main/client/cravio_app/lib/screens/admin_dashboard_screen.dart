import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'admin_orders_screen.dart';
import 'admin_restaurants_screen.dart';
import 'admin_reviews_screen.dart';
import 'admin_users_screen.dart';
import 'admin_activity_logs_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({Key? key}) : super(key: key);

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _stats;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final apiService = CravioApiService();
      final result = await apiService.admin.getDatabaseStats();

      if (result['success'] == true) {
        setState(() {
          _stats = result['statistics'];
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = result['message'] ?? 'Failed to load stats';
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
        title: const Text('Admin Dashboard'),
        backgroundColor: Colors.teal,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_error!),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadStats,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadStats,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Stats cards
                        _buildStatsGrid(),
                        const SizedBox(height: 24),
                        // Management sections
                        _buildManagementSection(),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildStatsGrid() {
    final stats = _stats ?? {};
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _buildStatCard(
          'Users',
          stats['totalUsers']?.toString() ?? '0',
          Icons.people,
          Colors.blue,
        ),
        _buildStatCard(
          'Restaurants',
          stats['totalRestaurants']?.toString() ?? '0',
          Icons.restaurant,
          Colors.orange,
        ),
        _buildStatCard(
          'Orders',
          stats['totalOrders']?.toString() ?? '0',
          Icons.shopping_bag,
          Colors.green,
        ),
        _buildStatCard(
          'Revenue',
          '₹${(stats['totalRevenue'] ?? 0).toStringAsFixed(0)}',
          Icons.attach_money,
          Colors.purple,
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildManagementSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Management',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        _buildManagementCard(
          'Orders',
          'Manage all orders',
          Icons.shopping_bag,
          Colors.green,
          () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const AdminOrdersScreen(),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        _buildManagementCard(
          'Users',
          'Manage all users',
          Icons.people,
          Colors.blue,
          () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const AdminUsersScreen(),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        _buildManagementCard(
          'Restaurants',
          'Manage restaurants',
          Icons.restaurant,
          Colors.orange,
          () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const AdminRestaurantsScreen(),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        _buildManagementCard(
          'Reviews',
          'Manage reviews & AI analysis',
          Icons.reviews,
          Colors.blue,
          () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const AdminReviewsScreen(),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        _buildManagementCard(
          'Activity Logs',
          'View admin activity history',
          Icons.history,
          Colors.purple,
          () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const AdminActivityLogsScreen(),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildManagementCard(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }
}
