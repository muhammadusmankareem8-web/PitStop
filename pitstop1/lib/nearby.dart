import 'pit_online.dart';
import 'dart:async' show TimeoutException;
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

const defaultPoint = LatLng(30.6682, 73.1114); // Regression-test reference point

List<Map<String,dynamic>> readPlaces(List elements, LatLng point) {
  final places = <Map<String,dynamic>>[];
  final seen = <String>{};
  for (final el in elements.whereType<Map>()) {
    final tags = el['tags'];
    final center = el['center'] ?? el;
    if (tags is! Map || center is! Map ||
        center['lat'] is! num || center['lon'] is! num) continue;
    final p = LatLng((center['lat'] as num).toDouble(),(center['lon'] as num).toDouble());
    final km = Distance().as(LengthUnit.Meter,point,p)/1000;
    if (km > 10) continue;
    final bike = tags['shop']=='motorcycle_repair' || tags['service:motorcycle:repair']=='yes';
    final name = (tags['name:en'] ?? tags['name'] ?? tags['name:ur'] ??
        (bike ? 'Motorcycle repair' : 'Car repair')).toString();
    final id = "${el['type']}/${el['id']}";
    if (!seen.add(id)) continue;
    final address = ['addr:housenumber','addr:street','addr:suburb','addr:city']
        .map((key)=>tags[key]).whereType<String>().join(', ');
    final raw = (tags['phone'] ?? tags['contact:phone'] ?? '').toString().split(';').first;
    final number = raw.replaceAll(RegExp(r'[ ()-]'),'');
    places.add({
      'n':name,'id':id,'point':p,'k':km,'v':bike?'Motorcycle':'Car',
      'a':tags['addr:full'] ?? (address.isEmpty ? '${p.latitude.toStringAsFixed(5)}, ${p.longitude.toStringAsFixed(5)}' : address),
      'phone':RegExp(r'^\+?[0-9]{7,15}$').hasMatch(number)?number:null,
      'hours':tags['opening_hours'] ?? 'Hours unavailable',
    });
  }
  places.sort((a,b)=>(a['k'] as double).compareTo(b['k'] as double));
  return places.take(80).toList();
}

class MapSearchError implements Exception {
  final String message;
  const MapSearchError(this.message);
}

Future<List<Map<String,dynamic>>> nearby(LatLng point) async {
  const base = String.fromEnvironment('PITSTOP_API', defaultValue:'http://127.0.0.1:8000');
  if (!pitAndroid) {
    try {
    final local = await http.post(Uri.parse('$base/local-repairs'),
      headers:{'Content-Type':'application/json','X-PitStop':'local'},
      body:jsonEncode({'lat':point.latitude,'lon':point.longitude})).timeout(const Duration(seconds:3));
    if(local.statusCode==200){
      final rows=readPlaces(jsonDecode(utf8.decode(local.bodyBytes))['elements'] as List,point);
      if(rows.isNotEmpty){
        for(final w in rows){w['offline']=true;}
        return rows;
      }
    }
  } catch (_) {
    // Optional local index missing or unavailable. Continue to online search.
  }
  }
  try {
    final response = await (pitAndroid ? pitPost('workshops', jsonEncode({'lat':double.parse(point.latitude.toStringAsFixed(3)),
                       'lon':double.parse(point.longitude.toStringAsFixed(3))}), 32) : http.post(Uri.parse('$base/workshops'),
      headers:{'Content-Type':'application/json','X-PitStop':'local'},
      body:jsonEncode({'lat':double.parse(point.latitude.toStringAsFixed(3)),
                       'lon':double.parse(point.longitude.toStringAsFixed(3))}))
      .timeout(const Duration(seconds:32)));
    if(response.statusCode==404) {
      throw const MapSearchError('Workshop search is unavailable.');
    }
    final data=jsonDecode(utf8.decode(response.bodyBytes));
    if(response.statusCode!=200) {
      throw MapSearchError(data['detail']?.toString() ?? 'Workshop search failed.');
    }
    return readPlaces(data['elements'] as List,point);
  } on TimeoutException {
    throw const MapSearchError('Search timed out. Try Google Maps below.');
  } on http.ClientException {
    throw const MapSearchError('Cannot reach PitStop. Check your connection.');
  } on FormatException {
    throw const MapSearchError('Unexpected response from the map service.');
  }
}

Uri directions(LatLng point) => Uri.https('www.google.com','/maps/dir/',{
  'api':'1','destination':'${point.latitude},${point.longitude}','travelmode':'driving'});
