import 'dart:io';
import 'package:url_launcher/url_launcher.dart';

Future<void> openNavigation(double lat, double lng) async {
  Uri uri;

  if (Platform.isAndroid) {
    // Google Maps navigation
    uri = Uri.parse('google.navigation:q=$lat,$lng&mode=d');
  } else if (Platform.isIOS) {
    // Apple Maps navigation
    uri = Uri.parse('http://maps.apple.com/?daddr=$lat,$lng&dirflg=d');
  } else {
    // Web fallback
    uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng',
    );
  }

  try {
    await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
  } catch (e) {
    throw 'Could not open Maps';
  }
}
