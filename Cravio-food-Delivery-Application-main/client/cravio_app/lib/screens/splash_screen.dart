import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../providers/session_provider.dart';
import '../providers/user_data_provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    final sessionProvider = context.read<SessionProvider>();
    await sessionProvider.initializeSession();

    // Initialize UserDataProvider early to load location data
    final userDataProvider = context.read<UserDataProvider>();
    await userDataProvider.initialize(context);

    if (!mounted) return;

    if (sessionProvider.isAuthenticated) {
      if (sessionProvider.isAdmin) {
        Navigator.of(context).pushReplacementNamed('/admin-dashboard');
      } else if (sessionProvider.isRestaurantOwner) {
        Navigator.of(context).pushReplacementNamed('/owner-home');
      } else {
        // On web, skip location checks and go directly to user home
        if (kIsWeb) {
          Navigator.of(context).pushReplacementNamed('/user-home');
        } else {
          Navigator.of(context).pushReplacementNamed('/user-home');
        }
      }
    } else {
      Navigator.of(context).pushReplacementNamed('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Image.asset(
          'assets/images/logo.png',
          width: 160,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
