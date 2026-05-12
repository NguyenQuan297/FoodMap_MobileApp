import 'dart:convert';

import 'package:http/http.dart' as http;

class GeoCoords {
  final double latitude;
  final double longitude;
  final String? displayName;

  const GeoCoords(this.latitude, this.longitude, {this.displayName});

  @override
  String toString() =>
      '(${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)})';
}

class GeocodingService {
  GeocodingService._();

  static const String _userAgent = 'FoodMap/1.0 (com.foodmap.foodmap_app)';
  static const Duration _timeout = Duration(seconds: 8);

  static Future<GeoCoords?> geocode(String address) async {
    final String trimmed = address.trim();
    if (trimmed.isEmpty) return null;

    try {
      final Uri uri = Uri.https(
        'nominatim.openstreetmap.org',
        '/search',
        <String, String>{
          'q': trimmed,
          'format': 'json',
          'limit': '1',
          'addressdetails': '0',
          'countrycodes': 'vn',
          'accept-language': 'vi,en',
        },
      );

      final http.Response res = await http.get(
        uri,
        headers: <String, String>{
          'User-Agent': _userAgent,
          'Accept': 'application/json',
        },
      ).timeout(_timeout);

      if (res.statusCode != 200) return null;

      final dynamic decoded = json.decode(res.body);
      if (decoded is! List || decoded.isEmpty) return null;
      final Map<String, dynamic> first =
          (decoded.first as Map).cast<String, dynamic>();
      final double? lat = double.tryParse(first['lat']?.toString() ?? '');
      final double? lng = double.tryParse(first['lon']?.toString() ?? '');
      if (lat == null || lng == null) return null;

      return GeoCoords(
        lat,
        lng,
        displayName: first['display_name']?.toString(),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<String?> reverseGeocode(double lat, double lng) async {
    try {
      final Uri uri = Uri.https(
        'nominatim.openstreetmap.org',
        '/reverse',
        <String, String>{
          'lat': lat.toString(),
          'lon': lng.toString(),
          'format': 'json',
          'zoom': '18',
          'accept-language': 'vi,en',
        },
      );

      final http.Response res = await http.get(
        uri,
        headers: <String, String>{
          'User-Agent': _userAgent,
          'Accept': 'application/json',
        },
      ).timeout(_timeout);

      if (res.statusCode != 200) return null;

      final dynamic decoded = json.decode(res.body);
      if (decoded is! Map) return null;
      return decoded['display_name']?.toString();
    } catch (_) {
      return null;
    }
  }
}
