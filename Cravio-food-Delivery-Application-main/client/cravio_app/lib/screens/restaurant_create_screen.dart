import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../providers/user_data_provider.dart';

class RestaurantCreateScreen extends StatefulWidget {
  const RestaurantCreateScreen({Key? key, this.verifiedPan}) : super(key: key);

  final String? verifiedPan;

  @override
  State<RestaurantCreateScreen> createState() => _RestaurantCreateScreenState();
}

class _RestaurantCreateScreenState extends State<RestaurantCreateScreen> {
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _panController = TextEditingController();
  bool _isLoading = false;
  bool _dineIn = false;

  double? _latitude;
  double? _longitude;

  @override
  void initState() {
    super.initState();
    _panController.text = widget.verifiedPan ?? '';
    _loadUserLocation();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _panController.dispose();
    super.dispose();
  }

  Future<void> _loadUserLocation() async {
    setState(() => _isLoading = true);
    try {
      final userDataProvider = context.read<UserDataProvider>();
      final success = await userDataProvider.detectAndSetLocation(context);
      if (!success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to detect location. Please try again.')),
        );
        return;
      }
      // Use the location data that was set during user onboarding
      _latitude = userDataProvider.userLatitude;
      _longitude = userDataProvider.userLongitude;

      // Use the address that was resolved during location setup
      if (userDataProvider.userAddress != null && userDataProvider.userAddress!.isNotEmpty) {
        _addressController.text = userDataProvider.userAddress!;
      } else if (_latitude != null && _longitude != null) {
        // Fallback to coordinate-based address
        _addressController.text = 'Location at ${_latitude!.toStringAsFixed(4)}, ${_longitude!.toStringAsFixed(4)}';
      }
    } catch (e) {
      print('Error loading user location: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error loading location data'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }


  Future<void> _handleCreateRestaurant() async {
    if (_nameController.text.isEmpty ||
        _addressController.text.isEmpty ||
        _panController.text.isEmpty ||
        _latitude == null ||
        _longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields and allow location')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final apiService = CravioApiService();
      final result = await apiService.restaurant.createRestaurant(
        name: _nameController.text.trim(),
        address: _addressController.text.trim(),
        latitude: _latitude!,
        longitude: _longitude!,
        dineIn: _dineIn,
        pan: _panController.text.trim(),
      );

      if (!mounted) return;

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Restaurant created successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted) {
          Navigator.of(context).pushNamedAndRemoveUntil(
            '/owner-home',
            (route) => false,
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['message'] ?? 'Failed to create restaurant',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if ((_panController.text.isEmpty) && args != null && args['pan'] != null) {
      _panController.text = args['pan'];
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Restaurant'),
        elevation: 0,
        backgroundColor: const Color(0xFF4BA6A6),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading ? null : _loadUserLocation,
            tooltip: 'Refresh location data',
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            const Text(
              'Complete your restaurant setup',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.left,
            ),
            const SizedBox(height: 8),
            Text(
              'Using your verified location from setup. PAN is carried forward from verification.',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _nameController,
              enabled: !_isLoading,
              decoration: InputDecoration(
                labelText: 'Restaurant Name *',
                prefixIcon: const Icon(Icons.restaurant),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _addressController,
              enabled: !_isLoading,
              decoration: InputDecoration(
                labelText: 'Full Address *',
                prefixIcon: const Icon(Icons.location_on),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              minLines: 2,
              maxLines: 3,
            ),
            const SizedBox(height: 12),
            
            const SizedBox(height: 12),
            TextField(
              controller: _panController,
              enabled: false,
              decoration: InputDecoration(
                labelText: 'Verified PAN',
                prefixIcon: const Icon(Icons.verified),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              title: const Text('Dine-in available'),
              value: _dineIn,
              onChanged: _isLoading
                  ? null
                  : (val) {
                      setState(() => _dineIn = val);
                    },
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isLoading ? null : _handleCreateRestaurant,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text(
                      'Create Restaurant',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _isLoading
                  ? null
                  : () {
                      Navigator.of(context).pushNamedAndRemoveUntil(
                        '/owner-home',
                        (route) => false,
                      );
                    },
              child: const Text(
                'Back to Home',
                style: TextStyle(
                  color: Colors.teal,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
