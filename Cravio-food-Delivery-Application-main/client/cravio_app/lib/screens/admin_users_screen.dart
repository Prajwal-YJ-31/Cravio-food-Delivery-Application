import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/user_model.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({Key? key}) : super(key: key);

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  bool _isLoading = true;
  List<dynamic> _users = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    try {
      final apiService = CravioApiService();
      final result = await apiService.admin.getAllUsers();

      if (result['success'] == true) {
        setState(() {
          _users = result['users'] ?? [];
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = result['message'] ?? 'Failed to load users';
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

  Future<void> _deleteUser(String userId, String userName) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete User'),
        content: Text('Are you sure you want to delete "$userName"? This action will be logged.'),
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
        final result = await apiService.admin.deleteUser(userId);

        if (result['success'] == true) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('User deleted successfully'),
                backgroundColor: Colors.green,
              ),
            );
            _loadUsers();
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(result['message'] ?? 'Failed to delete user'),
                backgroundColor: Colors.red,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Users'),
        backgroundColor: Colors.blue,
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
                        onPressed: _loadUsers,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _users.isEmpty
                  ? const Center(
                      child: Text('No users found'),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadUsers,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _users.length,
                        itemBuilder: (context, index) {
                          final user = _users[index];
                          return _buildUserCard(user);
                        },
                      ),
                    ),
    );
  }

  Widget _buildUserCard(Map<String, dynamic> user) {
    final userModel = UserModel.fromJson(user);
    final role = userModel.role;
    final isVerified = userModel.isVerified;
    final phoneVerified = userModel.phoneVerified;
    final userLabel = userModel.userLabel;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getRoleColor(role).withOpacity(0.1),
          child: Icon(
            _getRoleIcon(role),
            color: _getRoleColor(role),
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                userModel.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            if (isVerified)
              Icon(Icons.verified, size: 16, color: Colors.green[700]),
            if (phoneVerified)
              Icon(Icons.phone_android, size: 16, color: Colors.blue[700]),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(userModel.email),
            if (userModel.phone != null) Text('Phone: ${userModel.phone}'),
            Row(
              children: [
                Chip(
                  label: Text(role, style: const TextStyle(fontSize: 10)),
                  backgroundColor: _getRoleColor(role).withOpacity(0.1),
                  labelStyle: TextStyle(color: _getRoleColor(role)),
                ),
                if (userLabel != null) ...[
                  const SizedBox(width: 4),
                  Chip(
                    label: Text(
                      userLabel == 'verified' ? 'Verified' : 
                      userLabel == 'frequent_customer' ? 'Frequent' :
                      userLabel == 'new_user' ? 'New' : userLabel,
                      style: const TextStyle(fontSize: 10),
                    ),
                    backgroundColor: Colors.teal[100],
                    labelStyle: TextStyle(color: Colors.teal[700]),
                  ),
                ],
              ],
            ),
          ],
        ),
        trailing: role != 'Admin'
            ? IconButton(
                icon: Icon(Icons.delete, color: Colors.red[700]),
                onPressed: () => _deleteUser(userModel.id, userModel.name),
              )
            : null,
      ),
    );
  }

  IconData _getRoleIcon(String role) {
    switch (role) {
      case 'Admin':
        return Icons.admin_panel_settings;
      case 'Restaurant Owner':
        return Icons.restaurant;
      default:
        return Icons.person;
    }
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'Admin':
        return Colors.purple;
      case 'Restaurant Owner':
        return Colors.orange;
      default:
        return Colors.blue;
    }
  }
}
