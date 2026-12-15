import 'dart:async';
import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_state.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();
  static final instance = ApiClient._();

  static const _defaultBaseUrl = 'https://pokit-backend.onrender.com';
  // Render 무료 서버가 깨어나는 시간 + AI 응답 시간 고려
  static const _timeout = Duration(seconds: 60);

  String get _baseUrl {
    try {
      final url = dotenv.env['API_BASE_URL'];
      if (url != null && url.isNotEmpty) return url;
    } catch (_) {}
    return _defaultBaseUrl;
  }

  /// 로그인 상태인지 (토큰이 있는지)
  bool get isLoggedIn =>
      supabaseReady && Supabase.instance.client.auth.currentSession != null;

  Map<String, String> _headers({bool json = true}) {
    final headers = <String, String>{};
    if (json) headers['Content-Type'] = 'application/json';
    if (supabaseReady) {
      final token = Supabase.instance.client.auth.currentSession?.accessToken;
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final q = query?.map((k, v) => MapEntry(k, v.toString()));
    return Uri.parse(
      '$_baseUrl$path',
    ).replace(queryParameters: q == null || q.isEmpty ? null : q);
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => http.get(_uri(path, query), headers: _headers(json: false)));

  /// body를 안 넘기면 본문 없이 보냄
  Future<dynamic> post(String path, {Object? body}) => _send(
    () => body == null
        ? http.post(_uri(path), headers: _headers(json: false))
        : http.post(_uri(path), headers: _headers(), body: jsonEncode(body)),
  );

  Future<dynamic> put(String path, {Object? body}) => _send(
    () =>
        http.put(_uri(path), headers: _headers(), body: jsonEncode(body ?? {})),
  );

  Future<dynamic> patch(String path, {Object? body}) => _send(
    () => http.patch(
      _uri(path),
      headers: _headers(),
      body: jsonEncode(body ?? {}),
    ),
  );

  Future<dynamic> delete(String path) =>
      _send(() => http.delete(_uri(path), headers: _headers(json: false)));

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    final http.Response res;
    try {
      res = await request().timeout(_timeout);
    } on TimeoutException {
      throw ApiException(0, '서버 응답이 늦어요. 잠시 후 다시 시도해 주세요.');
    } catch (_) {
      throw ApiException(0, '네트워크 오류가 발생했어요.');
    }

    if (res.statusCode == 204 || res.bodyBytes.isEmpty) return null;

    dynamic data;
    try {
      data = jsonDecode(utf8.decode(res.bodyBytes)); // 한글 깨짐 방지
    } catch (_) {
      data = null; // 서버가 깨어나는 중이면 HTML이 올 수 있음
    }

    if (res.statusCode >= 200 && res.statusCode < 300) return data;

    final detail = data is Map ? data['detail'] : null;
    throw ApiException(
      res.statusCode,
      detail is String ? detail : _defaultMessage(res.statusCode),
    );
  }

  String _defaultMessage(int code) => switch (code) {
    401 => '로그인이 필요해요.',
    404 => '존재하지 않는 항목입니다.',
    409 => '요청을 처리할 수 없는 상태예요.',
    422 => '입력값을 확인해 주세요.',
    _ => '서버 오류가 발생했어요. 잠시 후 다시 시도해 주세요.',
  };
}

final api = ApiClient.instance;
