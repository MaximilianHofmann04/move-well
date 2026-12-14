import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'models.dart';

class ApiException implements Exception {
  final int status;
  final String message;

  /// Bei status 0 (Backend nicht erreichbar) die Adresse, für eine übersetzte Meldung.
  final String? url;
  ApiException(this.status, this.message, {this.url});
  @override
  String toString() => message;
}

abstract class ApiClient {
  /// Sprache der Texte in den Antworten (`lang`, specs/05-api.md): `de` oder `en`.
  abstract String language;

  /// Anmelde-Token (specs/05-api.md, Abschnitt 3b), wird als `Authorization: Bearer` gesendet.
  abstract String? token;

  /// Wird aufgerufen, wenn das Backend das Token ablehnt (401), z. B. weil es abgelaufen ist.
  abstract void Function()? onUnauthorized;

  Future<(Account, String)> register(String username, String password);
  Future<(Account, String)> login(String username, String password);
  Future<void> logout();
  Future<Account> me();
  Future<void> deleteAccount();

  /// Mit [exerciseId] ein freies Training mit dieser Übung (R-17, specs/01-rules.md).
  Future<SessionView> startSession({required bool consent, String? exerciseId});

  /// Übungsbibliothek für den Katalog (specs/02-dialog.md, Abschnitt 2d).
  Future<List<Exercise>> exercises();

  /// Liest die Sitzung neu, z. B. nach einem Sprachwechsel.
  Future<SessionView> session(String sessionId);
  Future<SessionView> answer(String sessionId, String questionId, Object value);
  Future<SessionView> choose(String sessionId, List<String> exerciseIds);
  Future<Catalog> catalog();
  Future<SessionView> feedback(String sessionId, String exerciseId, String rating, {bool newSymptoms = false});
  Future<(Reply, SessionView)> message(String sessionId, String text);
  /// KI-Chat (specs/02-dialog.md, Abschnitt 2f). Der Verlauf liegt nur in der App.
  Future<AiReply> aiChat(List<AiMessage> messages);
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
  @override
  String language = 'de';
  @override
  String? token;
  @override
  void Function()? onUnauthorized;
  final http.Client _http;
  HttpApiClient({String? baseUrl, http.Client? client})
      : baseUrl = baseUrl ?? defaultBaseUrl(),
        _http = client ?? http.Client();

  Future<dynamic> _send(String method, String path, [Object? body]) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: {'lang': language});
    final headers = {'Content-Type': 'application/json', if (token != null) 'Authorization': 'Bearer $token'};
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
      throw ApiException(0, 'Backend nicht erreichbar ($baseUrl).', url: baseUrl);
    }
    final decoded = r.body.isEmpty ? null : jsonDecode(utf8.decode(r.bodyBytes));
    if (r.statusCode == 401 && token != null && !path.startsWith('/api/auth/login')) onUnauthorized?.call();
    if (r.statusCode >= 400) {
      final msg = decoded is Map ? decoded['error']?.toString() : null;
      throw ApiException(r.statusCode, msg ?? 'Fehler ${r.statusCode}');
    }
    return decoded;
  }

  (Account, String) _loginResult(dynamic j) {
    final m = j as Map<String, dynamic>;
    return (Account.fromJson(m['account'] as Map<String, dynamic>), m['token'] as String);
  }

  @override
  Future<(Account, String)> register(String username, String password) async =>
      _loginResult(await _send('POST', '/api/auth/register', {'username': username, 'password': password}));

  @override
  Future<(Account, String)> login(String username, String password) async =>
      _loginResult(await _send('POST', '/api/auth/login', {'username': username, 'password': password}));

  @override
  Future<void> logout() async => _send('POST', '/api/auth/logout');

  @override
  Future<Account> me() async => Account.fromJson(await _send('GET', '/api/auth/me') as Map<String, dynamic>);

  @override
  Future<void> deleteAccount() async => _send('DELETE', '/api/auth/account');

  @override
  Future<SessionView> startSession({required bool consent, String? exerciseId}) async =>
      SessionView.fromJson(await _send('POST', '/api/sessions', {'consent': consent, 'exercise_id': ?exerciseId}));

  @override
  Future<List<Exercise>> exercises() async =>
      (await _send('GET', '/api/exercises') as List).map((e) => Exercise.fromJson(e as Map<String, dynamic>)).toList();

  @override
  Future<SessionView> session(String sessionId) async => SessionView.fromJson(await _send('GET', '/api/sessions/$sessionId'));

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
  Future<AiReply> aiChat(List<AiMessage> messages) async {
    final j = await _send('POST', '/api/chat', {'messages': [for (final m in messages) m.toJson()]}) as Map<String, dynamic>;
    return AiReply.fromJson(j['reply'] as Map<String, dynamic>);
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
