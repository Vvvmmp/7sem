import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'event.dart';

class AppError implements Exception {
  const AppError(this.message);
  final String message;
}

class EventsApi {
  EventsApi([http.Client? client]) : _client = client ?? http.Client();

  static const _base = 'https://ll.thespacedevs.com/2.3.0';
  final http.Client _client;

  Future<Map<String, dynamic>> _get(String path) async {
    final http.Response res;
    try {
      res = await _client
          .get(Uri.parse('$_base$path'))
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw const AppError('Сервер не ответил вовремя (timeout)');
    } on SocketException {
      throw const AppError('Нет подключения к интернету');
    } on http.ClientException {
      throw const AppError('Нет подключения к интернету');
    }
    if (res.statusCode == 429)
      throw const AppError('Слишком много запросов (429). Попробуйте позже');
    if (res.statusCode >= 500)
      throw AppError('Ошибка сервера (${res.statusCode})');
    if (res.statusCode >= 400)
      throw AppError('Ошибка запроса (${res.statusCode})');
    if (res.body.isEmpty) throw const AppError('Сервер вернул пустой ответ');
    try {
      return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw const AppError('Не удалось прочитать ответ сервера');
    }
  }

  Future<List<Map<String, dynamic>>> fetchEvents() async {
    final data = await _get('/events/upcoming/?limit=20');
    final results = data['results'];
    if (results is! List)
      throw const AppError('Не удалось прочитать ответ сервера');
    if (results.isEmpty) throw const AppError('Сервер вернул пустой список');
    return results.cast<Map<String, dynamic>>();
  }

  Future<Event> fetchEvent(int id) async {
    final data = await _get('/events/$id/');
    try {
      return Event(data);
    } catch (_) {
      throw const AppError('Не удалось прочитать ответ сервера');
    }
  }
}
