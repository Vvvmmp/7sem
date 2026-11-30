import 'package:flutter_bloc/flutter_bloc.dart';

import 'event.dart';
import 'events_api.dart';
import 'events_repository.dart';

sealed class Load<T> {
  const Load();
}

class Initial<T> extends Load<T> {
  const Initial();
}

class Loading<T> extends Load<T> {
  const Loading();
}

class Success<T> extends Load<T> {
  const Success(this.data);
  final T data;
}

class Failure<T> extends Load<T> {
  const Failure(this.message);
  final String message;
}

class Offline<T> extends Load<T> {
  const Offline(this.data, this.updated);
  final T? data;
  final DateTime? updated;
}

String _message(Object e) => e is AppError ? e.message : 'Что-то пошло не так';

class EventsCubit extends Cubit<Load<List<Event>>> {
  EventsCubit(this._repo) : super(const Initial());

  final EventsRepository _repo;

  Future<void> load() async {
    emit(const Loading());
    try {
      emit(Success(await _repo.fetchEvents()));
    } catch (e) {
      emit(Failure(_message(e)));
    }
  }

  void showCached() => emit(Offline(_repo.cachedEvents(), _repo.cacheTime()));
}

class EventCubit extends Cubit<Load<Event>> {
  EventCubit(this._repo, this.id) : super(const Initial());

  final EventsRepository _repo;
  final int id;

  Future<void> load() async {
    emit(const Loading());
    try {
      emit(Success(await _repo.fetchEvent(id)));
    } catch (e) {
      emit(Failure(_message(e)));
    }
  }
}

class FavoritesCubit extends Cubit<List<Event>> {
  FavoritesCubit(this._repo) : super(_repo.favorites());

  final EventsRepository _repo;

  bool contains(int id) => state.any((e) => e.id == id);

  Future<void> toggle(Event event) async {
    await _repo.toggleFavorite(event);
    emit(_repo.favorites());
  }
}
