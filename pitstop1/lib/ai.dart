import 'pit_online.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

Future<Map<String,dynamic>> askBackend(String route, Map<String,dynamic> payload) async {
  const base = String.fromEnvironment('PITSTOP_API', defaultValue:'http://127.0.0.1:8000');
  try {
    final response = await (pitAndroid ? pitPost(route, jsonEncode(payload), 60) : http.post(Uri.parse('$base/$route'),
        headers: {'Content-Type':'application/json','X-PitStop':'local'},
        body: jsonEncode(payload)).timeout(const Duration(seconds:60)));
    final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String,dynamic>;
    if (response.statusCode != 200) {
      return {'error':data['detail']?.toString() ?? 'Please retry.'};
    }
    return data;
   } on PitLoginError {
    return {'error':'Please sign in again to use PitStop AI.'};
  } catch (_) {
    if (pitAndroid) return {'error':'Cannot reach PitStop AI. Check your internet and sign-in, then retry.'};
    return {'error':'Check PitStop backend at $base/health and retry.'};
  }
}
