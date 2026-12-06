import 'package:flutter/material.dart';
import '../utils/data_helpers.dart';
import 'menu_detail_screen.dart';
import 'restaurant_detail_screen.dart';

class SearchResultsScreen extends StatefulWidget {
  final String query;
  final List<dynamic> dishes;
  final List<dynamic> restaurants;

  const SearchResultsScreen({
    Key? key,
    required this.query,
    required this.dishes,
    required this.restaurants,
  }) : super(key: key);

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  int _selectedTab = 0; // 0 = All, 1 = Dishes, 2 = Restaurants

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      maxChildSize: 0.9,
      minChildSize: 0.5,
      initialChildSize: 0.85,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                padding: const EdgeInsets.only(top: 12),
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              // Header
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Search Results for "${widget.query}"',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Tab selector
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.all(4),
                      child: Row(
                        children: [
                          _buildTabButton(0, 'All'),
                          _buildTabButton(
                            1,
                            'Dishes (${widget.dishes.length})',
                          ),
                          _buildTabButton(
                            2,
                            'Restaurants (${widget.restaurants.length})',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Results list
              Expanded(
                child: _selectedTab == 0
                    ? _buildAllResults(scrollController)
                    : _selectedTab == 1
                        ? _buildDishesList(scrollController)
                        : _buildRestaurantsList(scrollController),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTabButton(int index, String label) {
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: _selectedTab == index
              ? BoxDecoration(
                  color: Colors.teal,
                  borderRadius: BorderRadius.circular(6),
                )
              : null,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _selectedTab == index ? Colors.white : Colors.black,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAllResults(ScrollController scrollController) {
    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      children: [
        if (widget.dishes.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Dishes',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ...widget.dishes.map((dish) => _buildDishCard(dish)).toList(),
          const SizedBox(height: 16),
        ],
        if (widget.restaurants.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Restaurants',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ...widget.restaurants
              .map((restaurant) => _buildRestaurantCard(restaurant))
              .toList(),
        ],
        if (widget.dishes.isEmpty && widget.restaurants.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Text('No results found'),
            ),
          ),
      ],
    );
  }

  Widget _buildDishesList(ScrollController scrollController) {
    return widget.dishes.isEmpty
        ? const Center(child: Text('No dishes found'))
        : ListView(
            controller: scrollController,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: widget.dishes.map((dish) => _buildDishCard(dish)).toList(),
          );
  }

  Widget _buildRestaurantsList(ScrollController scrollController) {
    return widget.restaurants.isEmpty
        ? const Center(child: Text('No restaurants found'))
        : ListView(
            controller: scrollController,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: widget.restaurants
                .map((restaurant) => _buildRestaurantCard(restaurant))
                .toList(),
          );
  }

  Widget _buildDishCard(dynamic dish) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => MenuDetailScreen(menuId: DataHelpers.getString(dish, '_id')),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: Colors.white,
          border: Border.all(color: const Color(0xFFEEEEEE)),
        ),
        child: Row(
          children: [
            // Dish image
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(10),
                  bottomLeft: Radius.circular(10),
                ),
                color: Color(0xFFEEEEEE),
              ),
              child: DataHelpers.getString(dish, 'photo').isNotEmpty
                  ? Image.network(
                      DataHelpers.getString(dish, 'photo'),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const Icon(Icons.fastfood),
                    )
                  : const Icon(Icons.fastfood),
            ),
            // Dish info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DataHelpers.getString(dish, 'name', defaultValue: 'Dish'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (DataHelpers.getString(dish, 'description').isNotEmpty)
                      Text(
                        DataHelpers.getString(dish, 'description'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      '₹${DataHelpers.getDouble(dish, 'price', defaultValue: 0.0).toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 13,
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

  Widget _buildRestaurantCard(dynamic restaurant) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                RestaurantDetailScreen(restaurantId: DataHelpers.getString(restaurant, '_id')),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: Colors.white,
          border: Border.all(color: const Color(0xFFEEEEEE)),
        ),
        child: Row(
          children: [
            // Restaurant image
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(10),
                  bottomLeft: Radius.circular(10),
                ),
                color: Color(0xFFEEEEEE),
              ),
              child: DataHelpers.getString(restaurant, 'photo').isNotEmpty
                  ? Image.network(
                      DataHelpers.getString(restaurant, 'photo'),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const Icon(Icons.restaurant),
                    )
                  : const Icon(Icons.restaurant),
            ),
            // Restaurant info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DataHelpers.getString(restaurant, 'name', defaultValue: 'Restaurant'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DataHelpers.getString(restaurant, 'address'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 6),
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
