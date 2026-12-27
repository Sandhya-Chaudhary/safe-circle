import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class Place {
  final String name;
  final LatLng point;
  const Place(this.name, this.point);
}

// Searches OpenStreetMap for a place name. Returns up to 5 matches,
// nearest to [near] first. Returns an empty list if nothing is found or on error.
Future<List<Place>> searchPlaces(String query, {LatLng? near}) async {
  try {
    final params = {'q': query, 'format': 'jsonv2', 'limit': '8'};
    if (near != null) {
      // prefer results around the traveller (about 3 degrees, roughly 300 km)
      params['viewbox'] =
          '${near.longitude - 3},${near.latitude + 3},${near.longitude + 3},${near.latitude - 3}';
    }
    final uri = Uri.https('nominatim.openstreetmap.org', '/search', params);
    final res = await http
        .get(uri, headers: {'User-Agent': 'SafeCircleApp/1.0'})
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) return [];

    final list = jsonDecode(res.body) as List;
    final places = list.map((e) {
      final m = e as Map<String, dynamic>;
      return Place(
        m['display_name'] as String,
        LatLng(double.parse(m['lat'] as String), double.parse(m['lon'] as String)),
      );
    }).toList();

    if (near != null) {
      const d = Distance();
      places.sort((a, b) => d.distance(near, a.point).compareTo(d.distance(near, b.point)));
    }
    return places.take(5).toList();
  } catch (_) {
    return [];
  }
}