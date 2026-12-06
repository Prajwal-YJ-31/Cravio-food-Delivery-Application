import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/session_provider.dart';
import '../services/api_service.dart';
import 'order_detail_screen.dart';//m
import 'owner_profile_screen.dart';
import 'restaurant_profile_screen.dart';

class OwnerHomeScreenNew extends StatefulWidget {
  const OwnerHomeScreenNew({Key? key}) : super(key: key);

  @override
  State<OwnerHomeScreenNew> createState() => _OwnerHomeScreenNewState();
}

class _OwnerHomeScreenNewState extends State<OwnerHomeScreenNew> {
  int _selectedTabIndex = 0;
  bool _isLoading = true;
  List<dynamic> _orders = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRestaurantOrders();
  }

  Future<void> _loadRestaurantOrders() async {
    try {
      final apiService = CravioApiService();
      final result = await apiService.order.getRestaurantOrders();

      if (result['success'] == true && result['orders'] != null) {
        setState(() {
          _orders = result['orders'].reversed.toList();
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = result['message'] ?? 'Failed to load orders';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _refreshOrders() {
    setState(() => _isLoading = true);
    _loadRestaurantOrders();
  }

  // FIXED: backend status support
  String _getStatusLabel(String status) {
    switch (status) {
      case 'payment_done':
        return 'Payment Done';
      case 'order_accepted':
        return 'Order Accepted';
      case 'out_for_delivery':
        return 'Out for Delivery';
      case 'delivered':
        return 'Delivered';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'payment_done':
        return Colors.orange;
      case 'order_accepted':
        return Colors.blue;
      case 'out_for_delivery':
        return Colors.purple;
      case 'delivered':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cravio - Restaurant Owner', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.teal,
        actions: [
          TextButton(
            onPressed: _showLogoutDialog,
            child: const Text('Logout', style: TextStyle(color: Colors.white)),
          )
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedTabIndex,
        onTap: (i) => setState(() => _selectedTabIndex = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
          BottomNavigationBarItem(icon: Icon(Icons.store), label: 'Restaurant'),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_selectedTabIndex == 1) return const OwnerProfileScreen();
    if (_selectedTabIndex == 2) return const RestaurantProfileScreen();
    return _buildHomeTab();
  }

  Widget _buildHomeTab() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.store,
              size: 60,
              color: Colors.teal[400],
            ),
            const SizedBox(height: 16),
            const Text(
              'No Restaurant Found',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Create a restaurant first to see orders',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Color.fromARGB(255, 255, 255, 255)),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                // Navigate to restaurant tab
                setState(() => _selectedTabIndex = 2);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
              ),
              child: const Text('Go to Restaurant', style: TextStyle(color: Color.fromARGB(254, 255, 255, 255)),),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => _refreshOrders(),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.teal, Colors.teal.shade700],
              ),
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Welcome Back!',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'You have ${_orders.length} orders',
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
        
      Expanded(
        child: _orders.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.receipt_outlined,
                          size: 80,
                          color: Colors.grey[300],
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'No orders yet',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Orders will appear here',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _orders.length,
        itemBuilder: (context, index) {
          final order = _orders[index];
          final items = order['items'] as List<dynamic>;
          final status = order['status'] ?? '';
          final total = order['total'] ?? 0;
          final orderId = (order['_id'] ?? '').toString();

          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            color: Colors.white,
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // HEADER
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Order #${orderId.length >= 8 ? orderId.substring(0, 8) : orderId}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Chip(
                        label: Text(_getStatusLabel(status)),
                        backgroundColor:
                            _getStatusColor(status).withOpacity(0.15),
                        labelStyle: TextStyle(
                          color: _getStatusColor(status),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // CUSTOMER
                  Text(
                    'Customer ID: ${order['user']}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),

                  const SizedBox(height: 12),

                  // ITEMS (FIXED)
                  ...items.map((item) {
                    final menu = item['menu'];
                    return Text(
                      '${menu['name']} x ${item['quantity']}',
                      style: const TextStyle(fontSize: 14),
                    );
                  }),

                  const Divider(height: 24),

                  // TOTAL
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total'),
                      Text(
                        '₹$total',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                  if (!['delivered', 'cancelled']
                                  .contains(status.toLowerCase()))
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: () => _showStatusUpdateDialog(
                                      orderId,
                                      status,
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.blue,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: const Text(
                                      'Update Status',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  ),
                                ),
                ],
              ),
            ),
          );
        },
      ),
      ),
  ]
  ) );
  
  }
    

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              context.read<SessionProvider>().logout();
              Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
            },
            child: const Text('Logout', style: TextStyle(color: Colors.teal)),
          ),
        ],
      ),
    );
  }


  Future<void> _showStatusUpdateDialog(String orderId, String currentStatus) async {
    final List<String> availableStatuses = _getNextStatuses(currentStatus);
    String? selectedStatus = availableStatuses.isNotEmpty ? availableStatuses[0] : null;

    if (selectedStatus == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This order status cannot be updated')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Update Order Status'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Current Status: ',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              Text(
                _getStatusLabel(currentStatus),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: _getStatusColor(currentStatus),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Update to:',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 8),
              DropdownButton<String>(
                value: selectedStatus,
                isExpanded: true,
                items: availableStatuses.map((status) {
                  return DropdownMenuItem(
                    value: status,
                    child: Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: _getStatusColor(status),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(_getStatusLabel(status)),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    selectedStatus = value;
                  });
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: selectedStatus != null
                  ? () => _updateOrderStatus(orderId, selectedStatus!)
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
              ),
              child: const Text(
                'Update',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateOrderStatus(String orderId, String newStatus) async {
    Navigator.pop(context);

    try {
      final apiService = CravioApiService();
      final result = await apiService.order.updateOrderStatus(
        orderId: orderId,
        status: newStatus,
      );

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Order status updated to ${_getStatusLabel(newStatus)}',
            ),
            backgroundColor: Colors.green,
          ),
        );
        _refreshOrders();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${result['message'] ?? 'Failed to update status'}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  List<String> _getNextStatuses(String currentStatus) {
    // Based on order model status enum:
    // 'created', 'payment_done', 'order_accepted', 'out_for_delivery', 'delivered', 'cancelled'
    // Returns available statuses that can transition from current status
    // (Excluding 'created' and 'payment_done' from options)
    final Map<String, List<String>> statusTransitions = {
      'created': ['cancelled'],
      'payment_done': ['order_accepted', 'cancelled'],
      'order_accepted': ['out_for_delivery', 'cancelled'],
      'out_for_delivery': ['delivered'],
      'delivered': [], // Terminal state
      'cancelled': [], // Terminal state
    };

    return statusTransitions[currentStatus.toLowerCase()] ?? [];
  }
}
