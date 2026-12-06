import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import '../utils/data_helpers.dart';
import 'menu_detail_screen.dart';
import 'mapsLauncher.dart';
import 'review_list_screen.dart';

class RestaurantDetailScreen extends StatefulWidget {
  final String restaurantId;

  const RestaurantDetailScreen({Key? key, required this.restaurantId})
      : super(key: key);

  @override
  State<RestaurantDetailScreen> createState() => _RestaurantDetailScreenState();
}

class _RestaurantDetailScreenState extends State<RestaurantDetailScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _restaurant;
  List<dynamic> _menus = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRestaurantDetails();
  }

  Future<void> _loadRestaurantDetails() async {
    try {
      final apiService = CravioApiService();
      final restaurantResult =
          await apiService.restaurant.getById(restaurantId: widget.restaurantId);

      if (restaurantResult['success'] == true &&
          restaurantResult['restaurant'] != null) {
        setState(() {
          _restaurant = restaurantResult['restaurant'];
        });

        // Load menus for this restaurant
        final menusResult = await apiService.menu
            .getMenusByRestaurant(restaurantId: widget.restaurantId);

        if (menusResult['success'] == true && menusResult['menus'] != null) {
          setState(() {
            _menus = menusResult['menus'];
            _isLoading = false;
          });
        } else {
          setState(() {
            _menus = [];
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _error = restaurantResult['message'] ?? 'Failed to load restaurant';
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
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Loading Restaurant...')),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Restaurant')),
        body: Center(
          child: Text(_error!),
        ),
      );
    }

    if (_restaurant == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Restaurant')),
        body: const Center(
          child: Text('Restaurant not found'),
        ),
      );
    }

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App bar with restaurant image
          SliverAppBar(
      pinned: true,
      backgroundColor: Colors.white,
      elevation: 1,
      title: Text(
        DataHelpers.getString(
          _restaurant,
          'name',
          defaultValue: 'Restaurant',
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Color.fromARGB(255, 41, 40, 40),
          fontWeight: FontWeight.w400,
        ),
      ),
      leading: Padding(
        padding: const EdgeInsets.all(8.0),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => Navigator.of(context).pop(),
          child: Container(
        
            child: const Icon(Icons.arrow_back, color: Colors.black),
          ),
        ),
      ),
    ),

    // 2️⃣ Image that slides up (no shrinking)
    SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: DataHelpers.getString(_restaurant, 'photo').isNotEmpty
                ? Image.network(
                    DataHelpers.getString(_restaurant, 'photo'),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.restaurant, size: 80),
                  )
                : const Icon(Icons.restaurant, size: 80),
          ),
        ),
      ),
    ),


          // Restaurant details
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Restaurant info
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Address',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    DataHelpers.getString(_restaurant, 'address', defaultValue: 'N/A'),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Fine Dining Info
                        Row(
                          children: [
                            Icon(
                              _restaurant?['dineIn'] == true ? Icons.restaurant_menu : Icons.fastfood,
                              size: 16,
                              color: Colors.teal,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _restaurant?['dineIn'] == true ? 'Fine Dining' : 'Quick Service (Delivery Only)',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        // Google Maps Link
                        InkWell(
                          onTap: () async {
                              final lat = _restaurant?['latitude'];
                              final lng = _restaurant?['longitude'];
                                try {
                                 openNavigation(lat, lng);
                                } catch (e) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Could not open Maps')),
                                  );
                                }
                              

                          },
                          child: const Row(
                            children: [
                              const Icon(Icons.map, size: 16, color: Colors.blue),
                              const SizedBox(width: 8),
                              const Text(
                                'Visit Restaurant Location',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.blue,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.open_in_new, size: 12, color: Colors.blue),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Reviews section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Reviews',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ReviewListScreen(
                                restaurantId: widget.restaurantId,
                                title: DataHelpers.getString(_restaurant, 'name', defaultValue: 'Reviews'),
                              ),
                            ),
                          );
                        },
                        child: const Text('View All'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  FutureBuilder<Map<String, dynamic>>(
                    future: _loadReviewSummary(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const SizedBox(
                          height: 100,
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      
                      if (snapshot.hasError || !snapshot.hasData || snapshot.data!['success'] != true) {
                        return const SizedBox.shrink();
                      }
                      
                      final data = snapshot.data!;
                      final avgRating = data['averageRating'] ?? 0.0;
                      final totalReviews = data['totalReviews'] ?? 0;
                      final topReviews = (data['reviews'] as List?)?.take(2).toList() ?? [];
                      
                      return Column(
                        children: [
                          // Rating summary
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.teal[50],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.star, color: Colors.amber, size: 32),
                                const SizedBox(width: 8),
                                Text(
                                  avgRating > 0 ? avgRating.toStringAsFixed(1) : 'N/A',
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '($totalReviews ${totalReviews == 1 ? 'review' : 'reviews'})',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey[700],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Top reviews preview
                          if (topReviews.isNotEmpty)
                            ...topReviews.map((review) => _buildReviewPreview(review)),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  // Menu items section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Menu (${_menus.length} items)',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_menus.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Text('No menu items available'),
                      ),
                    )
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.75,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                      ),
                      itemCount: _menus.length,
                      itemBuilder: (context, index) {
                        final menu = _menus[index];
                        return _buildMenuCard(menu);
                      },
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<Map<String, dynamic>> _loadReviewSummary() async {
    try {
      final apiService = CravioApiService();
      return await apiService.review.getRestaurantReviews(
        restaurantId: widget.restaurantId,
        limit: 2,
        skip: 0,
        sortBy: 'trustScore',
      );
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Widget _buildReviewPreview(Map<String, dynamic> review) {
    final user = review['user'] ?? {};
    final rating = review['rating'] ?? 0;
    final comment = review['comment'];
    
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: Colors.teal[100],
                child: Icon(Icons.person, size: 16, color: Colors.teal[700]),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  user['name'] ?? 'Anonymous',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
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
          if (comment != null && comment.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              comment.length > 100 ? '${comment.substring(0, 100)}...' : comment,
              style: const TextStyle(fontSize: 13),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMenuCard(dynamic menu) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => MenuDetailScreen(menuId: DataHelpers.getString(menu, '_id')),
          ),
        );
      },
      child: Container(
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
            // Menu image
            Container(
              width: double.infinity,
              height: 90,
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: const Color(0xFFEEEEEE),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: DataHelpers.getString(menu, 'photo').isNotEmpty
                    ? Image.network(
                        DataHelpers.getString(menu, 'photo'),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(Icons.fastfood, color: Colors.grey),
                      )
                    : const Icon(Icons.fastfood, color: Colors.grey),
              ),
            ),
            // Menu info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          DataHelpers.getString(menu, 'name', defaultValue: 'Menu Item'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            DataHelpers.getString(menu, 'details', defaultValue: ''),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '₹${DataHelpers.getDouble(menu, 'price', defaultValue: 0.0).toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange[100],
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.star, size: 12, color: Colors.orange),
                              SizedBox(width: 2),
                              Text(
                                '4.5',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.orange,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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
}
