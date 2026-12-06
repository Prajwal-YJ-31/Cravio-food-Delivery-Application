import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import '../providers/session_provider.dart';
import '../services/api_service.dart';
import '../utils/data_helpers.dart';
import '../utils/location_service.dart' as location_utils;
import 'add_menu_screen.dart';

class RestaurantProfileScreen extends StatefulWidget {
  const RestaurantProfileScreen({super.key});

  @override
  State<RestaurantProfileScreen> createState() =>
      _RestaurantProfileScreenState();
}

class _RestaurantProfileScreenState extends State<RestaurantProfileScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _restaurant;
  List<dynamic> _menus = [];
  String? _error;
  bool _isEditing = false;
  bool _isSaving = false;

  late TextEditingController _nameController;
  late TextEditingController _addressController;
  bool _dineIn = false;

  Uint8List? _webImage;
  File? _selectedImage;
  final ImagePicker _imagePicker = ImagePicker();
  final location_utils.LocationService _locationService = location_utils.LocationService();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _addressController = TextEditingController();
    _loadRestaurantData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _loadRestaurantData() async {
    try {
      final apiService = CravioApiService();
      final sessionProvider = Provider.of<SessionProvider>(context, listen: false);
      
      final result = await apiService.restaurant.getOwnRestaurant();

      if (result['success'] == true && result['restaurant'] != null) {
        final restaurant = result['restaurant'];
        final restaurantId = DataHelpers.getString(restaurant, '_id');
        
        setState(() {
          _restaurant = restaurant;
          _nameController.text = DataHelpers.getString(restaurant, 'name');
          _addressController.text = DataHelpers.getString(restaurant, 'address');
          _dineIn = restaurant['dineIn'] ?? false;
          _isLoading = false;
        });

        // Cache restaurant data to SessionProvider
        await sessionProvider.cacheRestaurantData(restaurantId, restaurant);

        // Load menus
        _loadMenus();
      } else {
        setState(() {
          _error = result['message'] ?? 'Failed to load restaurant';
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

  Future<void> _loadMenus() async {
    try {
      final apiService = CravioApiService();
      final result = await apiService.menu
          .getMenusByRestaurant(restaurantId: DataHelpers.getString(_restaurant, '_id'));

      if (result['success'] == true && result['menus'] != null) {
        setState(() {
          _menus = result['menus'];
        });
      }
    } catch (e) {
      //print('Error loading menus: $e');
    }
  }

  Future<void> _pickImage() async {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Select Image Source',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Camera'),
              onTap: () {
                Navigator.pop(context);
                _captureImage();
              },
            ),
            ListTile(
              leading: const Icon(Icons.image),
              title: const Text('Gallery'),
              onTap: () {
                Navigator.pop(context);
                _selectImageFromGallery();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _captureImage() async {
    final XFile? image = await _imagePicker.pickImage(
      source: ImageSource.camera,
      imageQuality: 80,
    );
    if (!mounted) return;
    if (image == null) return;

    if (kIsWeb) {
      final bytes = await image.readAsBytes();
      setState(() {
        _webImage = bytes;
        _selectedImage = null;
      });
    } else {
      setState(() {
        _selectedImage = File(image.path);
        _webImage = null;
      });
    }
  }

  Future<void> _selectImageFromGallery() async {
    final XFile? image = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (!mounted) return;
    if (image == null) return;

    if (kIsWeb) {
      final bytes = await image.readAsBytes();
      setState(() {
        _webImage = bytes;
        _selectedImage = null;
      });
    } else {
      setState(() {
        _selectedImage = File(image.path);
        _webImage = null;
      });
    }
  }
  

  Future<void> _updateRestaurant() async {
    if (_nameController.text.isEmpty ||
        _addressController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all fields')),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final apiService = CravioApiService();
      
      String? photoUrl;
      if (_selectedImage != null || (kIsWeb && _webImage != null)) {
        Uint8List imageBytes;
        String fileName;
        if(kIsWeb && _webImage != null){
          imageBytes = _webImage!;
          fileName = 'restaurant_${DataHelpers.getString(_restaurant, '_id')}.png';
        } else {
          imageBytes = await _selectedImage!.readAsBytes();
          fileName = 'restaurant_${DataHelpers.getString(_restaurant, '_id')}${_selectedImage!.path.split('/').last}';
        }

        final uploadResult = await apiService.upload.uploadImage(
          imageBytes: imageBytes,
          fileName: fileName,
        );

        if (uploadResult['success'] == true) {
          photoUrl = uploadResult['url'];
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(uploadResult['message'] ?? 'Upload failed'),
                backgroundColor: Colors.red,
              ),
            );
          }
          setState(() {
            _isSaving = false;
          });
          return;
        }
      }

      final result = await apiService.restaurant.updateRestaurant(
        restaurantId: DataHelpers.getString(_restaurant, '_id'),
        name: _nameController.text,
        address: _addressController.text,
        dineIn: _dineIn,
        photo: photoUrl,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        setState(() {
          _isEditing = false;
          _isSaving = false;
          _selectedImage = null;
          _webImage = null;
          _restaurant = result['restaurant'];
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Restaurant updated successfully')),
        );
      } else {
        setState(() {
          _isSaving = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Failed to update'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _autoDetectAddress() async {
    try {
      setState(() => _isSaving = true);

      final position = await _locationService.getCurrentPosition();
      final apiService = CravioApiService();
      final reverseResult = await apiService.location.reverseGeocode(
        latitude: position.latitude,
        longitude: position.longitude,
      );

      if (reverseResult['success'] == true && reverseResult['address'] != null) {
        setState(() {
          _addressController.text = reverseResult['address'];
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Address auto-detected successfully')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to auto-detect address'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error detecting address: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteRestaurant() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Restaurant'),
        content: const Text(
          'Are you sure you want to delete your restaurant? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);

              try {
                final apiService = CravioApiService();
                final result = await apiService.restaurant.deleteRestaurant(
                  restaurantId: _restaurant!['_id'],
                );

                if (!mounted) return;

                if (result['success'] == true) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Restaurant deleted successfully'),
                    ),
                  );

                  Navigator.of(context).pushNamedAndRemoveUntil(
                    '/owner-home',
                    (route) => false,
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(result['message'] ?? 'Failed to delete'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null) {
      // Check if error indicates no restaurant exists
      if (_error!.contains('not found') || _error!.contains('No restaurant') || _error!.contains('restaurant not found')) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.restaurant,
                size: 80,
                color: Colors.grey,
              ),
              const SizedBox(height: 20),
              const Text(
                'No Restaurant Found',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Create your restaurant to start managing your business',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pushNamed('/pan-verify');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Create Restaurant',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        );
      } else {
        return Center(
          child: Text(_error!),
        );
      }
    }

    return SingleChildScrollView(
      child: Column(
        children: [
          // Restaurant header
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.teal, Colors.teal.shade700],
              ),
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                      ),
                      child: kIsWeb
                          ? (_webImage != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(60),
                                  child: Image.memory(
                                    _webImage!,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : (DataHelpers.getString(_restaurant, 'photo').isNotEmpty
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(60),
                                      child: Image.network(
                                        DataHelpers.getString(_restaurant, 'photo'),
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) => Icon(
                                          Icons.storefront,
                                          size: 60,
                                          color: Colors.teal[600],
                                        ),
                                      ),
                                    )
                                  : Icon(
                                      Icons.storefront,
                                      size: 60,
                                      color: Colors.teal[600],
                                    )))
                          : (_selectedImage != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(60),
                                  child: Image.file(
                                    _selectedImage!,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : (DataHelpers.getString(_restaurant, 'photo').isNotEmpty
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(60),
                                      child: Image.network(
                                        DataHelpers.getString(_restaurant, 'photo'),
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) => Icon(
                                          Icons.storefront,
                                          size: 60,
                                          color: Colors.teal[600],
                                        ),
                                      ),
                                    )
                                  : Icon(
                                      Icons.storefront,
                                      size: 60,
                                      color: Colors.teal[600],
                                    ))),
                    ),
                    if (_isEditing)
                      GestureDetector(
                        onTap: _pickImage,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.teal,
                            border: Border.all(
                              color: Colors.white,
                              width: 2,
                            ),
                          ),
                          padding: const EdgeInsets.all(8),
                          child: const Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  DataHelpers.getString(_restaurant, 'name', defaultValue: 'Restaurant'),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
            
              ],
            ),
          ),
          // Restaurant details
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Edit button
                if (!_isEditing)
                  Align(
                    alignment: Alignment.topRight,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        setState(() {
                          _isEditing = true;
                        });
                      },
                      icon: const Icon(Icons.edit),
                      label: const Text('Edit', style:const TextStyle(color: Colors.white)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                      ),
                    ),
                  )
                else
                  Align(
                    alignment: Alignment.topRight,
                    child: TextButton(
                      onPressed: () {
                        setState(() {
                          _isEditing = false;
                          _selectedImage = null;
                          _webImage = null;
                        });
                        _loadRestaurantData();
                      },
                      child: const Text(
                        'Cancel',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  ),
                const SizedBox(height: 20),
                // Name
                const Text(
                  'Restaurant Name',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _nameController,
                  readOnly: !_isEditing,
                  decoration: InputDecoration(
                    hintText: 'Restaurant name',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    filled: !_isEditing,
                    fillColor: !_isEditing ? Colors.grey[100] : null,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide:
                          BorderSide(color: Colors.grey[300]!, width: 1),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(
                        color: Colors.teal,
                        width: 2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Address
                const Text(
                  'Address',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _addressController,
                  readOnly: !_isEditing,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Restaurant address',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    filled: !_isEditing,
                    fillColor: !_isEditing ? Colors.grey[100] : null,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide:
                          BorderSide(color: Colors.grey[300]!, width: 1),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(
                        color: Colors.teal,
                        width: 2,
                      ),
                    ),
                  ),
                ),
                if (_isEditing) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _isSaving ? null : _autoDetectAddress,
                      icon: const Icon(Icons.my_location, size: 16),
                      label: const Text('Auto-detect Address'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.teal,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                // Fine Dine Option
                Row(
                  children: [
                    const Text(
                      'Fine Dining',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey,
                      ),
                    ),
                    const Spacer(),
                    Switch(
                      value: _dineIn,
                      onChanged: _isEditing ? (value) {
                        setState(() => _dineIn = value);
                      } : null,
                      activeColor: Colors.teal,
                    ),
                  ],
                ),
                if (_isEditing)
                  Column(
                    children: [
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _updateRestaurant,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.teal,
                            disabledBackgroundColor: Colors.grey[300],
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor:
                                        AlwaysStoppedAnimation<Color>(
                                          Colors.white,
                                        ),
                                  ),
                                )
                              : const Text(
                                  'Save Changes',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 30),
                // Menu section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Menu Items (${_menus.length})',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () async {
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AddMenuScreen(
                              restaurantId: DataHelpers.getString(_restaurant, '_id'),
                            ),
                          ),
                        );

                        if (result == true) {
                          _loadMenus();
                        }
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Add', style: const TextStyle(color: Colors.white)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_menus.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.fastfood_outlined,
                          size: 60,
                          color: Colors.grey[300],
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'No menu items yet',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Add your first menu item',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  SizedBox(
                    height: 180,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _menus.length,
                      itemBuilder: (context, index) {
                        final menu = _menus[index];
                        return Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: _buildMenuCard(menu),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 30),
                // Delete restaurant button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _deleteRestaurant,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal[700],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Delete Restaurant',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuCard(dynamic menu) {
    final menuId = DataHelpers.getString(menu, '_id');
    final menuName = DataHelpers.getString(menu, 'name', defaultValue: 'Menu Item');
    final menuPrice = menu['price']?.toString() ?? '0';
    final menuPhoto = DataHelpers.getString(menu, 'photo');
    DataHelpers.getString(menu, 'details', defaultValue: 'No details');

    return GestureDetector(
      onTap: () => _showMenuEditDialog(menu),
      child: Container(
        width: 150,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              blurRadius: 8,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Menu image with edit/delete buttons overlay
            Stack(
              children: [
                Container(
                  width: double.infinity,
                  height: 100,
                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(12),
                      topRight: Radius.circular(12),
                    ),
                    color: Colors.grey,
                  ),
                  child: menuPhoto.isNotEmpty
                      ? Image.network(
                          menuPhoto,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(Icons.fastfood, color: Colors.white, size: 30),
                        )
                      : const Icon(Icons.fastfood, color: Colors.white, size: 30),
                ),
                // Edit button
                Positioned(
                  top: 4,
                  right: 4,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Color.fromARGB(2, 33, 149, 243),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.edit, color: Color.fromARGB(255, 34, 30, 30), size: 16),
                      onPressed: () => _showMenuEditDialog(menu),
                      constraints: const BoxConstraints.tightFor(width: 32, height: 32),
                      padding: EdgeInsets.zero,
                      tooltip: 'Edit menu',
                    ),
                  ),
                ),
                // Delete button
                Positioned(
                  bottom: 4,
                  right: 4,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Color.fromARGB(255, 66, 62, 62),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.white, size: 16),
                      onPressed: () => _showDeleteMenuDialog(menuId, menuName),
                      constraints: const BoxConstraints.tightFor(width: 32, height: 32),
                      padding: EdgeInsets.zero,
                      tooltip: 'Delete menu',
                    ),
                  ),
                ),
              ],
            ),
            // Menu info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        menuName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      '₹$menuPrice',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showMenuEditDialog(dynamic menu) async {
    final menuId = DataHelpers.getString(menu, '_id');
    final menuName = DataHelpers.getString(menu, 'name', defaultValue: '');
    final menuPrice = menu['price']?.toString() ?? '0';
    final menuDetails = DataHelpers.getString(menu, 'details', defaultValue: '');
    final menuPhoto = DataHelpers.getString(menu, 'photo');

    final nameController = TextEditingController(text: menuName);
    final priceController = TextEditingController(text: menuPrice);
    final detailsController = TextEditingController(text: menuDetails);
    Uint8List? webSelectedMenuImage;
    File? selectedMenuImage;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [

                const Text(
                  'Edit Menu Item',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                // Menu image preview with edit option
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    GestureDetector(
                      onTap: () async {
                          final XFile? image = await _imagePicker.pickImage(
                            source: ImageSource.gallery,
                          );
                          if (!mounted || image == null) return;

                          if (kIsWeb) {
                            final bytes = await image.readAsBytes();
                            setModalState(() {
                              webSelectedMenuImage = bytes;
                              selectedMenuImage = null;
                            });
                          } else {
                            setModalState(() {
                              selectedMenuImage = File(image.path);
                              webSelectedMenuImage = null;
                            });
                          }
                        },
                      child: Container(
                        width: double.infinity,
                        height: 150,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: Colors.grey[200],
                        ),
                        child: selectedMenuImage != null || (kIsWeb && webSelectedMenuImage != null)
                            ? kIsWeb
                                ? Image.memory(
                                    webSelectedMenuImage!,
                                    fit: BoxFit.cover,
                                  )
                                : Image.file(
                                    selectedMenuImage!,
                                    fit: BoxFit.cover,
                                  )
                            : (menuPhoto.isNotEmpty
                                ? Image.network(
                                    menuPhoto,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) =>
                                        const Icon(Icons.fastfood, color: Colors.grey, size: 50),
                                  )
                                : const Icon(Icons.fastfood, color: Colors.grey, size: 50)),
                      ),
                    ),
                    Container(
                      decoration: const BoxDecoration(
                        color: Colors.blue,
                        shape: BoxShape.circle,
                      ),
                      padding: const EdgeInsets.all(8),
                      margin: const EdgeInsets.all(8),
                      child: const Icon(
                        Icons.camera_alt,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ],
                ),
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Menu Name',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Price',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    prefixText: '₹ ',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: detailsController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Details',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                    onPressed: () async {
                    Navigator.pop(context);
                    final photoData = kIsWeb ? webSelectedMenuImage : selectedMenuImage;
                    await _updateMenuInAPI(
                      menuId,
                      nameController.text,
                      int.tryParse(priceController.text) ?? 0,
                      detailsController.text,
                      photoData,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                  ),
                  child: const Text(
                    'Save Changes',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _updateMenuInAPI(
    String menuId,
    String name,
    int price,
    String details,
    dynamic photoData,
  ) async {
    try {
      final apiService = CravioApiService();
      String? photoUrl;

      // Upload image if selecteBytes
      if (photoData != null) {
        final Uint8List imageBytes;
        final String fileName;
        if (kIsWeb && photoData is Uint8List) {
          imageBytes = photoData;
          fileName = 'menu_${DateTime.now().millisecondsSinceEpoch}.png';
        } else if (photoData is File) {
          final bytes = await photoData.readAsBytes();
          imageBytes = bytes;
          fileName = photoData.path.split('/').last;
        } else {
          // unsupported photo type
          imageBytes = Uint8List(0);
          fileName = 'menu_${DateTime.now().millisecondsSinceEpoch}.png';
        }

        final uploadResult = await apiService.upload.uploadImage(
          imageBytes: imageBytes,
          fileName: fileName,
        );

        if (uploadResult['success'] == true) {
          photoUrl = uploadResult['url'];
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(uploadResult['message'] ?? 'Image upload failed'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }
      }

      final response = await apiService.menu.updateMenu(
        menuId: menuId,
        name: name,
        price: price.toDouble(),
        details: details,
        photo: photoUrl,
      );

      if (response['success'] == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Menu updated successfully')),
          );
        }
        _loadMenus();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: ${response['message'] ?? 'Update failed'}')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating menu: $e')),
        );
      }
    }
  }

  Future<void> _showDeleteMenuDialog(String menuId, String menuName) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Menu Item'),
        content: Text('Are you sure you want to delete "$menuName"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _deleteMenuInAPI(menuId);
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteMenuInAPI(String menuId) async {
    try {
      final apiService = CravioApiService();
      final sessionProvider = Provider.of<SessionProvider>(context, listen: false);
      
      
      final response = await apiService.menu.deleteMenu(menuId: menuId);

      if (response['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Menu deleted successfully')),
        );
        _loadMenus();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${response['message'] ?? 'Delete failed'}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error deleting menu: $e')),
      );
    }
  }
}
