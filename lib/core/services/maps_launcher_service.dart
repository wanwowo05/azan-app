import 'package:url_launcher/url_launcher.dart';

/// Privacy-preserving one-tap handoff to Google Maps without embedding
/// third-party map SDK trackers inside the app.
class MapsLauncherService {
  static Future<bool> openNearbyMasjids({
    required double latitude,
    required double longitude,
  }) {
    return _launchSearch(
      query: 'masjid near ${latitude.toStringAsFixed(4)},${longitude.toStringAsFixed(4)}',
    );
  }

  static Future<bool> openNearbyHalalFood({
    required double latitude,
    required double longitude,
  }) {
    return _launchSearch(
      query: 'halal restaurant near ${latitude.toStringAsFixed(4)},${longitude.toStringAsFixed(4)}',
    );
  }

  static Future<bool> _launchSearch({required String query}) async {
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': query,
    });
    if (await canLaunchUrl(uri)) {
      return launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    return false;
  }
}
