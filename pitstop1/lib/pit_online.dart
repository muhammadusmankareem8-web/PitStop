import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:http/http.dart' as http;

bool get pitAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

class PitLoginError implements Exception {
  const PitLoginError();
}

// Firebase token goes only to this HTTPS origin. No API secret in the APK.
Future<http.Response> pitPost(String path, String body, int seconds) async {
  if (!const {'chat','bill','warning','workshops','local-repairs'}.contains(path)) {
    throw ArgumentError('Unknown backend route');
  }
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) throw const PitLoginError();
  for (var attempt = 0; attempt < 2; attempt++) {
    final token = await user.getIdToken(attempt == 1).timeout(const Duration(seconds: 15));
    if (token == null || token.isEmpty || FirebaseAuth.instance.currentUser?.uid != user.uid) {
      throw const PitLoginError();
    }
    final client = http.Client();
    try {
      final req = http.Request('POST', Uri.https('pit-stop-backend.vercel.app', '/$path'))
        ..followRedirects = false
        ..headers.addAll({'Authorization': 'Bearer $token', 'Content-Type': 'application/json; charset=utf-8'})
        ..body = body;
      final stream = await client.send(req).timeout(Duration(seconds: seconds));
      final res = await http.Response.fromStream(stream).timeout(const Duration(seconds: 15));
      if (res.statusCode != 401 || attempt == 1) return res;
    } finally {
      client.close();
    }
  }
  throw const PitLoginError();
}
