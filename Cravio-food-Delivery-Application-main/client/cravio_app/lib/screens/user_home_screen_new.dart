import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../providers/user_data_provider.dart';
import '../providers/session_provider.dart';
import '../providers/notification_provider.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../utils/data_helpers.dart';
import '../widgets/notification_modal.dart';
import 'search_results_screen.dart';
import 'menu_detail_screen.dart';
import 'restaurant_detail_screen.dart';
import 'user_order_detail_screen.dart';

class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({super.key});

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _searchSuggestions = [];
  List<dynamic> _latestMenuItems = [];
  List<dynamic> _restaurantsByLocation = [];
  bool _locationCheckCompleted = false;

  // Banner images for auto-sliding
  final List<String> _bannerImages = [
    'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?ixlib=rb-4.0.3&auto=format&fit=crop&w=1600&q=80',
    'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?ixlib=rb-4.0.3&auto=format&fit=crop&w=1600&q=80',
    'https://images.unsplash.com/photo-1565958011703-44f9829ba187?ixlib=rb-4.0.3&auto=format&fit=crop&w=1600&q=80',
    'https://images.unsplash.com/photo-1482049016688-2d3e1b311543?ixlib=rb-4.0.3&auto=format&fit=crop&w=1600&q=80',
  ];

  int _currentBannerIndex = 0;
  int _currentNavIndex = 0;
  final GlobalKey _searchFieldKey = GlobalKey();
  OverlayEntry? _searchOverlayEntry;
  late Timer _bannerTimer;
  late PageController _bannerPageController;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    // Initialize banner page controller
    _bannerPageController = PageController(viewportFraction: 1.0);

    // Initialize animation controller
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    // Start fade in animation
    _fadeController.forward();

    // Start auto-sliding timer for banner
    _startBannerTimer();

    // Load home data after a delay to ensure provider data is ready
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _loadHomeData();
        _initializeNotifications();
      }
    });
  }

  void _initializeNotifications() {
    final sessionProvider = context.read<SessionProvider>();
    final notificationProvider = context.read<NotificationProvider>();
    final user = sessionProvider.user;
    final accessToken = sessionProvider.accessToken;

    if (user != null && accessToken != null) {
      final notificationService = NotificationService();

      // Set callback to handle review prompt notifications
      notificationService.setReviewPromptCallback((orderId) {
        // Navigate to order detail screen when notification is tapped
        if (mounted) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => UserOrderDetailScreen(orderId: orderId),
            ),
          );
        }
      });

      // Set callback to handle all notifications
      notificationService.setNotificationCallback((data) {
        // Add notification to provider
        notificationProvider.handleSocketNotification(data);
      });

      // Initialize notification service
      notificationService.initialize(user.id, accessToken);
    }
  }

  void _startBannerTimer() {
    _bannerTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (_bannerPageController.hasClients) {
        final nextPage = (_currentBannerIndex + 1) % _bannerImages.length;
        _bannerPageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  // trending carousel removed (replaced by grid) — no timer needed

  void _removeSearchOverlay() {
    if (_searchOverlayEntry != null) {
      _searchOverlayEntry!.remove();
      _searchOverlayEntry = null;
    }
  }

  void _updateSearchOverlay() {
    // remove existing
    _removeSearchOverlay();

    if (_searchSuggestions.isEmpty) return;

    final renderBox = _searchFieldKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    final size = renderBox.size;
    final offset = renderBox.localToGlobal(Offset.zero);

    _searchOverlayEntry = OverlayEntry(
      builder: (context) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: _removeSearchOverlay,
                behavior: HitTestBehavior.translucent,
                child: Container(color: Colors.transparent),
              ),
            ),
            Positioned(
              left: offset.dx,
              top: offset.dy + size.height + 6,
              width: size.width,
              child: Material(
                elevation: 12,
                borderRadius: BorderRadius.circular(12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 300),
                  child: ListView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    itemCount: _searchSuggestions.length,
                    itemBuilder: (context, index) {
                      final suggestion = _searchSuggestions[index];
                      return ListTile(
                        dense: true,
                        leading: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.teal.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(Icons.search, size: 18, color: Colors.teal.shade700),
                        ),
                        title: Text(
                          suggestion.toString(),
                          style: TextStyle(color: Colors.teal.shade800),
                        ),
                        onTap: () {
                          _searchController.text = suggestion.toString();
                          _removeSearchOverlay();
                          _performSearch();
                        },
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    Overlay.of(context)?.insert(_searchOverlayEntry!);
  }

  Future<void> _loadHomeData() async {
    // Prevent multiple location checks
    if (_locationCheckCompleted) return;
    _locationCheckCompleted = true;

    // Add a small delay to ensure location data is properly loaded
    await Future.delayed(const Duration(milliseconds: 200));

    final userDataProvider = context.read<UserDataProvider>();

    if (!userDataProvider.hasLocation()) {
      ////print('No location found in UserHomeScreen, redirecting to location setup');
          final success = await userDataProvider.detectAndSetLocation(context);
    }

   // ////print('Location found, loading menu items and restaurants');
    _loadMenuItems();
    _loadRestaurantsByLocation();
  }

  Future<void> _loadMenuItems() async {
    try {
      final userDataProvider = context.read<UserDataProvider>();
      final latitude = userDataProvider.userLatitude;
      final longitude = userDataProvider.userLongitude;

      if (latitude == null || longitude == null) return;

      final apiService = CravioApiService();
      final result = await apiService.menu.getMenusByLocation(
        latitude: latitude,
        longitude: longitude,
      );

      if (result['success'] == true && result['menus'] != null) {
        if(result['menus'].isEmpty) {
          setState(() {
            _latestMenuItems = [];
          });
          return;
        }
        setState(() {
          _latestMenuItems = (result['menus'] as List).take(4).toList();
        });
      }
    } catch (e) {
      ////print('Error loading menus: $e');
    }
  }

  Future<void> _loadRestaurantsByLocation() async {
    try {
      final userDataProvider = context.read<UserDataProvider>();
      final latitude = userDataProvider.userLatitude;
      final longitude = userDataProvider.userLongitude;

      if (latitude == null || longitude == null) return;

      final apiService = CravioApiService();
      final result = await apiService.restaurant.getRestaurantsByLocation(
        latitude: latitude,
        longitude: longitude,
      );

      if (result['success'] == true && result['restaurants'] != null) {
        if(result['restaurants'].isEmpty) {
          setState(() {
            _restaurantsByLocation = [];
          });
          return;
        }
        setState(() {
          _restaurantsByLocation = result['restaurants'];
        });
      }
    } catch (e) {
      ////print('Error loading restaurants: $e');
    }
  }

  Future<void> _onSearchInputChange(String query) async {
    if (query.isEmpty) {
      setState(() {
        _searchSuggestions = [];
      });
      return;
    }

    try {
      final apiService = CravioApiService();
      final result = await apiService.search.getSearchSuggestions(query: query);

      if (result['success'] == true) {
        setState(() {
          _searchSuggestions = result['suggestions'];
        });
        // update overlay
        WidgetsBinding.instance.addPostFrameCallback((_) => _updateSearchOverlay());
      }
    } catch (e) {
      ////print('Error fetching suggestions: $e');
    }
    if (query.isEmpty) {
      // ensure overlay removed when no query
      WidgetsBinding.instance.addPostFrameCallback((_) => _removeSearchOverlay());
    }
  }

  Future<void> _performSearch() async {
    if (_searchController.text.isEmpty) return;

    final userDataProvider = context.read<UserDataProvider>();
    final latitude = userDataProvider.userLatitude;
    final longitude = userDataProvider.userLongitude;

    if (latitude == null || longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please set your location first'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(10)),
          ),
        ),
      );
      return;
    }

    try {
      final apiService = CravioApiService();
      final result = await apiService.search.search(
        query: _searchController.text,
        latitude: latitude,
        longitude: longitude,
      );

      if (result['success'] == true) {
        if (mounted) {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (context) => SearchResultsScreen(
              query: _searchController.text,
              dishes: result['dishes'] ?? [],
              restaurants: result['restaurants'] ?? [],
            ),
          );
        }
      }
    } catch (e) {
      ////print('Error searching: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Search error: $e'),
          behavior: SnackBarBehavior.floating,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(10)),
          ),
        ),
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _removeSearchOverlay());
  }

  @override
  void dispose() {
    _searchController.dispose();
    _bannerTimer.cancel();
    // trending timer removed
    _bannerPageController.dispose();
    // trending controller removed
    _fadeController.dispose();
    _removeSearchOverlay();
    // Disconnect notification service
    NotificationService().disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: _fadeAnimation,
        builder: (context, child) {
          return Opacity(
            opacity: _fadeAnimation.value,
            child: Consumer<UserDataProvider>(
              builder: (context, userDataProvider, _) {
                return CustomScrollView(
                  slivers: [
                    // App Bar with Search
                    SliverAppBar(
                      expandedHeight: 10.0,
                      floating: false,
                      pinned: false,
                      automaticallyImplyLeading: false,
                      flexibleSpace: FlexibleSpaceBar(
                        background: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Colors.teal.shade800,
                                Colors.teal.shade600,
                                Colors.teal.shade400,
                              ],
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Logo and notification icon row
                                Row(
                                  children: [
                                    // Logo
                                    Container(
                                      height: 82,
                                      width: 120,
                                      alignment: Alignment.centerLeft,
                                      child: const Text(
                                        'Cravio',
                                        style: TextStyle(
                                          fontSize: 26,
                                          fontWeight: FontWeight.w900,
                                          color: Colors.white,
                                          letterSpacing: 2,
                                          fontFamily: 'Sans',
                                          fontStyle: FontStyle.normal,
                                        ),
                                      ),
                                    ),

                                    // Notification Icon
                                    Consumer<NotificationProvider>(
                                      builder: (context, notificationProvider, child) {
                                        final unreadCount = notificationProvider.unreadCount;
                                        return Stack(
                                          children: [
                                            IconButton(
                                              onPressed: () {
                                                showModalBottomSheet(
                                                  context: context,
                                                  isScrollControlled: true,
                                                  backgroundColor: Colors.transparent,
                                                  builder: (context) => const NotificationModal(),
                                                );
                                              },
                                              icon: const Icon(
                                                Icons.notifications_outlined,
                                                color: Colors.white,
                                                size: 24,
                                              ),
                                            ),
                                            if (unreadCount > 0)
                                              Positioned(
                                                right: 8,
                                                top: 8,
                                                child: Container(
                                                  padding: const EdgeInsets.all(2),
                                                  decoration: BoxDecoration(
                                                    color: Colors.red,
                                                    borderRadius: BorderRadius.circular(10),
                                                  ),
                                                  constraints: const BoxConstraints(
                                                    minWidth: 16,
                                                    minHeight: 16,
                                                  ),
                                                  child: Text(
                                                    unreadCount > 99 ? '99+' : unreadCount.toString(),
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                    textAlign: TextAlign.center,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      bottom: PreferredSize(
                        preferredSize: const Size.fromHeight(60),
                        child: Container(
                          transform: Matrix4.translationValues(0, 10, 0),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Container(
                            key: _searchFieldKey,
                            child: Material(
                              elevation: 8,
                              borderRadius: BorderRadius.circular(15),
                              shadowColor: Colors.teal.withOpacity(0.3),
                              child: TextField(
                                controller: _searchController,
                                autofocus: false,
                                onChanged: _onSearchInputChange,
                                onSubmitted: (_) => _performSearch(),
                                decoration: InputDecoration(
                                  hintText: 'Search restaurants, dishes...',
                                  hintStyle: TextStyle(color: Colors.teal.shade400),
                                  prefixIcon: Icon(Icons.search, color: Colors.teal.shade600),
                                  suffixIcon: _searchController.text.isNotEmpty
                                      ? IconButton(
                                        icon: Icon(Icons.clear, color: Colors.teal.shade600),
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() => _searchSuggestions = []);
                                        },
                                      )
                                      : null,
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(15),
                                    borderSide: BorderSide.none,
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 16,
                                  ),
                                ),
                                style: TextStyle(
                                  color: Colors.teal.shade800,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // User Location Info
                    SliverToBoxAdapter(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 500),
                        child: userDataProvider.hasLocation()
                            ? InkWell(
                          onTap: () async {
                            final shouldChange = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Change location?'),
                                content: const Text('Do you want to change your location?'),
                                actions: [
                                  TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('No')),
                                  TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Yes')),
                                ],
                              ),
                            );

                            if (shouldChange == true) {
                              // ignore: use_build_context_synchronously
                              //await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LocationSetupScreen()));
                              // after returning, reload data and dismiss overlay
                               final success = await userDataProvider.detectAndSetLocation(context);
                               
                              _loadHomeData();
                              WidgetsBinding.instance.addPostFrameCallback((_) => _removeSearchOverlay());
                            }
                          },
                          child: Padding(
                            // add extra top spacing so the Location doesn't sit under the search field
                            padding: const EdgeInsets.fromLTRB(30, 20, 30, 5),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.teal.shade100,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    Icons.location_on,
                                    color: Colors.teal.shade700,
                                    size: 10,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Flexible(
                                  child: Text(
                                    userDataProvider.userAddress ??  'Location detected',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color.fromARGB(255, 102, 105, 105),
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                            : const SizedBox.shrink(),
                      ),
                    ),

                    // Search suggestions are shown in an Overlay attached to the search field


                    // Banner Section
                    SliverToBoxAdapter(
                      child: Container(
                        height: 160,
                        margin: const EdgeInsets.symmetric(vertical: 10),
                        child: Stack(
                          children: [
                            PageView.builder(
                              controller: _bannerPageController,
                              onPageChanged: (index) {
                                setState(() {
                                  _currentBannerIndex = index;
                                });
                              },
                              itemCount: _bannerImages.length,
                              itemBuilder: (context, index) {
                                return AnimatedBuilder(
                                  animation: _bannerPageController,
                                  builder: (context, child) {
                                    double value = 1.0;
                                    if (_bannerPageController.position.haveDimensions) {
                                      value = _bannerPageController.page! - index;
                                      value = (1 - (value.abs() * 0.08)).clamp(0.0, 1.0);
                                    }
                                    return Transform.scale(
                                      scale: value,
                                      child: child,
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 20),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(16),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(16),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(0.06),
                                              blurRadius: 12,
                                              offset: const Offset(0, 6),
                                            ),
                                          ],
                                        ),
                                        child: Image.network(
                                          _bannerImages[index],
                                          height: 160,
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                          loadingBuilder: (context, child, loadingProgress) {
                                            if (loadingProgress == null) return child;
                                            return Container(
                                              color: Colors.teal.shade50,
                                              child: Center(
                                                child: CircularProgressIndicator(
                                                  value: loadingProgress.expectedTotalBytes != null
                                                      ? loadingProgress.cumulativeBytesLoaded /
                                                      loadingProgress.expectedTotalBytes!
                                                      : null,
                                                  color: Colors.teal.shade600,
                                                ),
                                              ),
                                            );
                                          },
                                          errorBuilder: (context, error, stackTrace) {
                                            return Container(
                                              color: Colors.teal.shade100,
                                              child: Center(
                                                child: Column(
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  children: [
                                                    Icon(
                                                      Icons.restaurant,
                                                      size: 60,
                                                      color: Colors.teal.shade300,
                                                    ),
                                                    const SizedBox(height: 10),
                                                    Text(
                                                      'Food Banner',
                                                      style: TextStyle(
                                                        color: Colors.teal.shade400,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),

                            // Banner Indicators
                            Positioned(
                              bottom: 10,
                              left: 0,
                              right: 0,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(
                                  _bannerImages.length,
                                      (index) => AnimatedContainer(
                                    duration: const Duration(milliseconds: 300),
                                    width: index == _currentBannerIndex ? 20 : 8,
                                    height: 8,
                                    margin: const EdgeInsets.symmetric(horizontal: 4),
                                    decoration: BoxDecoration(
                                      color: index == _currentBannerIndex
                                          ? Colors.white
                                          : Colors.white.withOpacity(0.6),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Trending Near You Section
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(25, 20, 25, 15),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '🔥 Trending Near You',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: Colors.teal.shade800,
                                letterSpacing: 0.5,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.teal.shade400,
                                    Colors.teal.shade600,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Trending Items as List
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        child: _latestMenuItems.isEmpty
                            ? Container(
                          height: 200,
                          decoration: BoxDecoration(
                            color: Colors.teal.shade50,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.teal.shade200, width: 1),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.no_meals,
                                size: 56,
                                color: Colors.teal.shade400,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No Menus Available',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.teal.shade800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Near your area',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.teal.shade600,
                                ),
                              ),
                              const SizedBox(height: 12),
                              GestureDetector(
                                onTap: () async {
                                  final shouldChange = await showDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: const Text('Change Location?'),
                                      content: const Text('Would you like to change your location to find menus?'),
                                      actions: [
                                        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('No')),
                                        TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Yes')),
                                      ],
                                    ),
                                  );

                                  if (shouldChange == true) {
                                    // ignore: use_build_context_synchronously
                                    await userDataProvider.detectAndSetLocation(context);
                                    _loadHomeData();
                                    WidgetsBinding.instance.addPostFrameCallback((_) => _removeSearchOverlay());
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [Colors.teal.shade600, Colors.teal.shade400],
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.location_on, size: 16, color: Colors.white),
                                      SizedBox(width: 6),
                                      Text(
                                        'Change Location',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                            : LayoutBuilder(
  builder: (context, constraints) {
    final itemWidth = (constraints.maxWidth - 8) / 2; // 8 = spacing

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: List.generate(
        _latestMenuItems.length.clamp(0, 4),
        (index) {
          final menu = _latestMenuItems[index];
          final menuId = DataHelpers.getString(menu, '_id');

          return SizedBox(
            width: itemWidth,
            child: GestureDetector(
              key: ValueKey(menuId),
              onTap: () {
                if (menuId.isNotEmpty) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          MenuDetailScreen(menuId: menuId),
                    ),
                  );
                }
              },
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.teal.withOpacity(0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // IMAGE
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(14),
                      ),
                      child: Container(
                        height: 80,
                        width: double.infinity,
                        color: Colors.teal.shade50,
                        child:
                            DataHelpers.getString(menu, 'photo')
                                    .isNotEmpty
                                ? Image.network(
                                    DataHelpers.getString(
                                        menu, 'photo'),
                                    fit: BoxFit.cover,
                                  )
                                : Icon(
                                    Icons.fastfood,
                                    size: 36,
                                    color: Colors.teal.shade300,
                                  ),
                      ),
                    ),

                    // TEXT
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            DataHelpers.getString(menu, 'name',
                                defaultValue: 'Item'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.teal.shade800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '₹${DataHelpers.getDouble(menu, 'price', defaultValue: 0.0).toStringAsFixed(0)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.teal.shade700,
                                ),
                              ),
                              Row(
                                children: const [
                                  Icon(Icons.star_rounded,
                                      size: 14,
                                      color: Colors.amber),
                                  SizedBox(width: 2),
                                  Text('4.5',
                                      style:
                                          TextStyle(fontSize: 11)),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  },
),

                      ),
                    ),

                    // Premium Restaurants Section
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(30, 10, 30, 15),
                        child: Text(
                          '🍽️ Premium Restaurants',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Colors.teal.shade800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),

                    // Restaurants List
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      sliver: _restaurantsByLocation.isEmpty
                          ? SliverToBoxAdapter(
                        child: Container(
                          height: 250,
                          margin: const EdgeInsets.symmetric(vertical: 20),
                          decoration: BoxDecoration(
                            color: Colors.teal.shade50,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.teal.shade200, width: 1),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.restaurant_menu,
                                size: 56,
                                color: Colors.teal.shade400,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No Restaurants Available',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.teal.shade800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Near your area',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.teal.shade600,
                                ),
                              ),
                              const SizedBox(height: 12),
                              GestureDetector(
                                onTap: () async {
                                  final shouldChange = await showDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: const Text('Change Location?'),
                                      content: const Text('Would you like to change your location to find restaurants?'),
                                      actions: [
                                        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('No')),
                                        TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Yes')),
                                      ],
                                    ),
                                  );

                                  if (shouldChange == true) {
                                    // ignore: use_build_context_synchronously
                                    await userDataProvider.detectAndSetLocation(context);
                                    _loadHomeData();
                                    WidgetsBinding.instance.addPostFrameCallback((_) => _removeSearchOverlay());
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [Colors.teal.shade600, Colors.teal.shade400],
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.location_on, size: 16, color: Colors.white),
                                      SizedBox(width: 6),
                                      Text(
                                        'Change Location',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                          : SliverList(
                        delegate: SliverChildBuilderDelegate(
                              (context, index) {
                            final restaurant = _restaurantsByLocation[index];
                            return AnimatedContainer(
                              duration: Duration(milliseconds: 300 + (index * 100)),
                              curve: Curves.easeOut,
                              margin: const EdgeInsets.only(bottom: 15),
                              child: GestureDetector(
                                onTap: () {
                                  Navigator.of(context).push(
                                    PageRouteBuilder(
                                      pageBuilder: (context, animation, secondaryAnimation) =>
                                          RestaurantDetailScreen(
                                            restaurantId: restaurant['_id'],
                                          ),
                                      transitionsBuilder: (context, animation, secondaryAnimation, child) {
                                        return SlideTransition(
                                          position: Tween<Offset>(
                                            begin: const Offset(0, 0.5),
                                            end: Offset.zero,
                                          ).animate(animation),
                                          child: child,
                                        );
                                      },
                                    ),
                                  );
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20),
                                    color: Colors.white,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.teal.withOpacity(0.1),
                                        blurRadius: 15,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  child: Stack(
                                    children: [
                                      Row(
                                        children: [
                                          // Restaurant image
                                          Container(
                                            width: 120,
                                            height: 120,
                                            decoration: BoxDecoration(
                                              borderRadius: const BorderRadius.only(
                                                topLeft: Radius.circular(20),
                                                bottomLeft: Radius.circular(20),
                                              ),
                                              color: Colors.teal.shade50,
                                            ),
                                            child: ClipRRect(
                                              borderRadius: const BorderRadius.only(
                                                topLeft: Radius.circular(20),
                                                bottomLeft: Radius.circular(20),
                                              ),
                                                child: DataHelpers.getString(restaurant, 'photo').isNotEmpty
                                                    ? Image.network(
                                                  DataHelpers.getString(restaurant, 'photo'),
                                                  fit: BoxFit.cover,
                                                  loadingBuilder: (context, child, loadingProgress) {
                                                    if (loadingProgress == null) return child;
                                                    return Center(
                                                      child: CircularProgressIndicator(
                                                        color: Colors.teal.shade600,
                                                      ),
                                                    );
                                                  },
                                                  errorBuilder: (context, error, stackTrace) =>
                                                      Icon(
                                                        Icons.restaurant,
                                                        size: 36,
                                                        color: Colors.teal.shade300,
                                                      ),
                                                )
                                                    : Icon(
                                                  Icons.restaurant,
                                                  size: 36,
                                                  color: Colors.teal.shade300,
                                                ),
                                            ),
                                          ),

                                          // Restaurant info
                                          Expanded(
                                            child: Padding(
                                              padding: const EdgeInsets.all(15),
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    DataHelpers.getString(restaurant, 'name', defaultValue: 'Restaurant'),
                                                    style: TextStyle(
                                                      fontSize: 16,
                                                      fontWeight: FontWeight.w800,
                                                      color: Colors.teal.shade800,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 6),
                                                  Text(
                                                    DataHelpers.getString(restaurant, 'address', defaultValue: 'Address'),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: Colors.teal.shade600,
                                                      fontWeight: FontWeight.w500,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 8),
                                                  Row(
                                                    children: [
                                                      Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                        decoration: BoxDecoration(
                                                          color: Colors.teal.shade50,
                                                          borderRadius: BorderRadius.circular(6),
                                                        ),
                                                        child: Row(
                                                          children: [
                                                            Icon(
                                                              Icons.location_on,
                                                              size: 12,
                                                              color: Colors.teal.shade700,
                                                            ),
                                                            const SizedBox(width: 4),
                                                            Text(
                                                              restaurant['dineIn'] == true ? 'Fine Dining' : 'Delivery Only',
                                                              style: TextStyle(
                                                                fontSize: 11,
                                                                color: Colors.teal.shade700,
                                                                fontWeight: FontWeight.w600,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      const Spacer(),
                                                      Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                        decoration: BoxDecoration(
                                                          gradient: LinearGradient(
                                                            colors: [
                                                              Colors.teal.shade400,
                                                              Colors.teal.shade600,
                                                            ],
                                                          ),
                                                          borderRadius: BorderRadius.circular(6),
                                                        ),
                                                        child: const Row(
                                                          children: [
                                                            Icon(
                                                              Icons.star,
                                                              size: 12,
                                                              color: Colors.white,
                                                            ),
                                                            SizedBox(width: 4),
                                                            Text(
                                                              '4.5',
                                                              style: TextStyle(
                                                                fontSize: 11,
                                                                color: Colors.white,
                                                                fontWeight: FontWeight.w600,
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

                                      // Premium Badge
                                      if (index % 3 == 0)
                                        Positioned(
                                          top: 10,
                                          right: 10,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [
                                                  Colors.amber.shade600,
                                                  Colors.orange.shade600,
                                                ],
                                              ),
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: const Text(
                                              'PREMIUM',
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: Colors.white,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 1,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                          childCount: _restaurantsByLocation.length,
                        ),
                      ),
                    ),
                    // Bottom padding
                    const SliverToBoxAdapter(
                      child: SizedBox(height: 100),
                    ),
              ],
                );
              },
            ),
          );
        },
      ),
      // Modern floating Bottom Navigation Bar
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Container(
          height: 70,
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.teal.withOpacity(0.12),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
            borderRadius: BorderRadius.circular(20),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BottomNavigationBar(
              type: BottomNavigationBarType.fixed,
              currentIndex: _currentNavIndex,
              showSelectedLabels: false,
              showUnselectedLabels: false,
              selectedItemColor: Colors.white,
              unselectedItemColor: Colors.teal.shade400,
              backgroundColor: Colors.white,
              elevation: 0,
              onTap: (index) {
                setState(() => _currentNavIndex = index);
                switch (index) {
                  case 0:
                    break;
                  case 1:
                    Navigator.of(context).pushNamed('/profile').then((_) {
                      if (mounted) setState(() => _currentNavIndex = 0);
                    });
                    break;
                  case 2:
                    Navigator.of(context).pushNamed('/orders').then((_) {
                      if (mounted) setState(() => _currentNavIndex = 0);
                    });
                    break;
                  case 3:
                    Navigator.of(context).pushNamed('/cart').then((_) {
                      if (mounted) setState(() => _currentNavIndex = 0);
                    });
                    break;
                }
              },
              items: <BottomNavigationBarItem>[
                BottomNavigationBarItem(
                  icon: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: _currentNavIndex == 0
                        ? BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.teal.shade600, Colors.teal.shade400],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          )
                        : BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.teal.shade200, width: 1.5),
                          ),
                    child: Icon(
                      Icons.home_filled,
                      color: _currentNavIndex == 0 ? Colors.white : Colors.teal.shade600,
                      size: 22,
                    ),
                  ),
                  label: 'Home',
                ),
                BottomNavigationBarItem(
                  icon: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: _currentNavIndex == 1
                        ? BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.teal.shade600, Colors.teal.shade400],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          )
                        : BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.teal.shade200, width: 1.5),
                          ),
                    child: Icon(
                      Icons.person_outline,
                      color: _currentNavIndex == 1 ? Colors.white : Colors.teal.shade600,
                      size: 22,
                    ),
                  ),
                  label: 'Profile',
                ),
                BottomNavigationBarItem(
                  icon: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: _currentNavIndex == 2
                        ? BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.teal.shade600, Colors.teal.shade400],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          )
                        : BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.teal.shade200, width: 1.5),
                          ),
                    child: Icon(
                      Icons.receipt_long_outlined,
                      color: _currentNavIndex == 2 ? Colors.white : Colors.teal.shade600,
                      size: 22,
                    ),
                  ),
                  label: 'Orders',
                ),
                BottomNavigationBarItem(
                  icon: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: _currentNavIndex == 3
                        ? BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.teal.shade600, Colors.teal.shade400],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          )
                        : BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.teal.shade200, width: 1.5),
                          ),
                    child: Icon(
                      Icons.shopping_cart_outlined,
                      color: _currentNavIndex == 3 ? Colors.white : Colors.teal.shade600,
                      size: 22,
                    ),
                  ),
                  label: 'Cart',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}