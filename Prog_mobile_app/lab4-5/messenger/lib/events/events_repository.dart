import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

import 'event.dart';
import 'events_api.dart';

class EventsRepository {
  EventsRepository(this._api);

  final EventsApi _api;
  Box<String> get _cache => Hive.box<String>('events_cache');
  Box<String> get _favorites => Hive.box<String>('favorites');

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox<String>('events_cache');
    await Hive.openBox<String>('favorites');
  }

  Future<List<Event>> fetchEvents() async {
    final raw = await _api.fetchEvents();
    final List<Event> events;
    try {
      events = raw.map(Event.new).toList();
    } catch (_) {
      throw const AppError('Не удалось прочитать ответ сервера');
    }
    await _cache.put('list', jsonEncode(raw));
    await _cache.put('updated', DateTime.now().toIso8601String());
    return events;
  }

  Future<Event> fetchEvent(int id) => _api.fetchEvent(id);

  List<Event>? cachedEvents() {
    final list = _cache.get('list');
    if (list == null) return null;
    return (jsonDecode(list) as List)
        .map((e) => Event(e as Map<String, dynamic>))
        .toList();
  }

  DateTime? cacheTime() => DateTime.tryParse(_cache.get('updated') ?? '');

  List<Event> favorites() => _favorites.values
      .map((e) => Event(jsonDecode(e) as Map<String, dynamic>))
      .toList();

  Future<void> toggleFavorite(Event event) => _favorites.containsKey(event.id)
      ? _favorites.delete(event.id)
      : _favorites.put(event.id, jsonEncode(event.json));
}
