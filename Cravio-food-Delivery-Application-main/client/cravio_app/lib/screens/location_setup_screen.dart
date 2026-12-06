<<<<<<< HEAD
=======
import 'package:cravio_app/providers/session_provider.dart';
>>>>>>> 1c2a01e8a5df573b5a1941544a0364c260c6b5ad
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../providers/user_data_provider.dart';
import 'user_home_screen_new.dart';
<<<<<<< HEAD
=======
import '../providers/session_provider.dart';
>>>>>>> 1c2a01e8a5df573b5a1941544a0364c260c6b5ad

class LocationSetupScreen extends StatefulWidget {
  const LocationSetupScreen({Key? key}) : super(key: key);

  @override
  State<LocationSetupScreen> createState() => _LocationSetupScreenState();
}

class _LocationSetupScreenState extends State<LocationSetupScreen> {
  bool _isLoading = false;

  Future<void> _detectLocation() async {
    setState(() => _isLoading = true);

    try {
      final userDataProvider = context.read<UserDataProvider>();
      //print('Starting location detection...');
      final success = await userDataProvider.detectAndSetLocation(context);
      //print('Location detection result: $success');

      if (success && mounted) {
<<<<<<< HEAD
        print('Location detected successfully, waiting for data to persist...');
        // Add a small delay to ensure data is properly saved before navigating
        await Future.delayed(const Duration(milliseconds: 200));

        print('Navigating to user home...');
        if (mounted) {
=======
        // Add a small delay to ensure data is properly saved before navigating
        await Future.delayed(const Duration(milliseconds: 200));
        final _session = context.read<SessionProvider>();
        if (mounted) {
          if(_session.isRestaurantOwner) {
            Navigator.of(context).pushReplacementNamed('/owner-home');
            return;
          }
          else{
>>>>>>> 1c2a01e8a5df573b5a1941544a0364c260c6b5ad
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const UserHomeScreen()),
          );
        }
<<<<<<< HEAD
      } else {
        print('Location detection failed or component unmounted');
=======
        }
      } else {
>>>>>>> 1c2a01e8a5df573b5a1941544a0364c260c6b5ad
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to detect location. Please try again.')),
          );
        }
      }
    } catch (e) {
<<<<<<< HEAD
      print('Error in location detection: $e');
=======
>>>>>>> 1c2a01e8a5df573b5a1941544a0364c260c6b5ad
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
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
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.location_on,
                size: 80,
                color: Colors.teal,
              ),
              const SizedBox(height: 24),
              const Text(
                'Set Your Location',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'We need your location to find restaurants and delivery options near you',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _detectLocation,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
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
                          kIsWeb ? 'Enable Location in Browser' : 'Detect My Location',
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
        ),
      ),
    );
  }
}