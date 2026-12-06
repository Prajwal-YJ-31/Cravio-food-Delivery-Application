import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/session_provider.dart';
import 'providers/restaurant_provider.dart';
import 'providers/user_data_provider.dart';
import 'providers/notification_provider.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/restaurant_create_screen.dart';
import 'screens/user_home_screen_new.dart';
import 'screens/owner_home_screen_new.dart';
import 'screens/owner_profile_screen.dart';
import 'screens/restaurant_profile_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/orders_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/add_menu_screen.dart';
import 'screens/pan_verification_screen.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/my_reviews_screen.dart';
import 'screens/user_order_detail_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => SessionProvider(),
          lazy: false,
        ),
        ChangeNotifierProvider(create: (_) => RestaurantProvider()),
        ChangeNotifierProvider(create: (_) => UserDataProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
      ],
      child: MaterialApp(
        title: 'Cravio - Food Delivery',
        theme: ThemeData(
          primarySwatch: Colors.orange,
          useMaterial3: true,
        ),
        home: const _AppWrapper(),
        routes: {
          '/splash': (context) => const SplashScreen(),
          '/login': (context) => const LoginScreen(),
          '/signup': (context) => const SignupScreen(),
          '/pan-verify': (context) => const PanVerificationScreen(),
          '/user-home': (context) => const UserHomeScreen(),
          '/owner-home': (context) => const OwnerHomeScreenNew(),
          '/restaurant-create': (context) => const RestaurantCreateScreen(),
          '/profile': (context) => const ProfileScreen(),
          '/owner-profile': (context) => const OwnerProfileScreen(),
          '/restaurant-profile': (context) => const RestaurantProfileScreen(),
          '/orders': (context) => const OrdersScreen(),
          '/menu-add': (context) => const AddMenuScreen(),
          '/cart': (context) => const CartScreen(),
          '/admin-dashboard': (context) => const AdminDashboardScreen(),
          '/my-reviews': (context) => const MyReviewsScreen(),
          '/reviews': (context) => const MyReviewsScreen(),
          '/order_detail': (context) => UserOrderDetailScreen(orderId: ModalRoute.of(context)!.settings.arguments as String),
        },
      ),
    );
  }
}

class _AppWrapper extends StatelessWidget {
  const _AppWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: context.read<SessionProvider>().initializeSession(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Text('Error: ${snapshot.error}'),
            ),
          );
        }
        return const SplashScreen();
      },
    );
  }
}
