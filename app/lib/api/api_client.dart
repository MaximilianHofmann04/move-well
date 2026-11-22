import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'models.dart';

class ApiException implements Exception {
  final int status;
  final String message;
  ApiException(this.status, this.message);
  @override
  String toString() => message;
}

abstract class ApiClient {
  Future<SessionView> startSession({required bool consent, String? profileId});
  Future<SessionView> answer(String sessionId, String questionId, Object value);
  Future<SessionView> choose(String sessionId, List<String> exerciseIds);
  Future<Catalog> catalog();
  Future<SessionView> feedback(String sessionId, String exerciseId, String rating, {bool newSymptoms = false});
  Future<(Reply, SessionView)> message(String sessionId, String text);
  Future<Map<String, dynamic>?> profile(String profileId);
  Future<bool> deleteProfile(String profileId);
}

/// Basis-URL: --dart-define=API_BASE_URL=..., sonst localhost bzw. 10.0.2.2 im Android-Emulator.
String defaultBaseUrl() {
  const fromEnv = String.fromEnvironment('API_BASE_URL');
  if (fromEnv.isNotEmpty) return fromEnv;
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) return 'http://10.0.2.2:8080';
  return 'http://localhost:8080';
}

class HttpApiClient implements ApiClient {
  final String baseUrl;
  final http.Client _http;
  HttpApiClient({String? baseUrl, http.Client? client})
      : baseUrl = baseUrl ?? defaultBaseUrl(),
        _http = client ?? http.Client();

  Future<dynamic> _send(String method, String path, [Object? body]) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = {'Content-Type': 'application/json'};
    late http.Response r;
    try {
      switch (method) {
        case 'GET':
          r = await _http.get(uri, headers: headers);
        case 'DELETE':
          r = await _http.delete(uri, headers: headers);
        default:
          r = await _http.post(uri, headers: headers, body: jsonEncode(body ?? {}));
      }
    } catch (e) {
      throw ApiException(0, 'Backend nicht erreichbar ($baseUrl).');
    }
    final decoded = r.body.isEmpty ? null : jsonDecode(utf8.decode(r.bodyBytes));
    if (r.statusCode >= 400) {
      final msg = decoded is Map ? decoded['error']?.toString() : null;
      throw ApiException(r.statusCode, msg ?? 'Fehler ${r.statusCode}');
    }
    return decoded;
  }

  @override
  Future<SessionView> startSession({required bool consent, String? profileId}) async =>
      SessionView.fromJson(await _send('POST', '/api/sessions', {'consent': consent, 'profile_id': profileId ?? ''}));

  @override
  Future<SessionView> answer(String sessionId, String questionId, Object value) async => SessionView.fromJson(
      await _send('POST', '/api/sessions/$sessionId/answer', {'question_id': questionId, 'value': value}));

  @override
  Future<SessionView> choose(String sessionId, List<String> exerciseIds) async =>
      SessionView.fromJson(await _send('POST', '/api/sessions/$sessionId/choose', {'exercise_ids': exerciseIds}));

  @override
  Future<Catalog> catalog() async => Catalog.fromJson(await _send('GET', '/api/catalog') as Map<String, dynamic>);

  @override
  Future<SessionView> feedback(String sessionId, String exerciseId, String rating, {bool newSymptoms = false}) async =>
      SessionView.fromJson(await _send('POST', '/api/sessions/$sessionId/feedback',
          {'exercise_id': exerciseId, 'rating': rating, 'new_symptoms': newSymptoms}));

  @override
  Future<(Reply, SessionView)> message(String sessionId, String text) async {
    final j = await _send('POST', '/api/sessions/$sessionId/message', {'text': text}) as Map<String, dynamic>;
    return (Reply.fromJson(j['reply']), SessionView.fromJson(j['session']));
  }

  @override
  Future<Map<String, dynamic>?> profile(String profileId) async {
    try {
      return await _send('GET', '/api/profiles/$profileId') as Map<String, dynamic>;
    } on ApiException catch (e) {
      if (e.status == 404) return null;
      rethrow;
    }
  }

  @override
  Future<bool> deleteProfile(String profileId) async =>
      (await _send('DELETE', '/api/profiles/$profileId') as Map<String, dynamic>)['deleted'] == true;
}
