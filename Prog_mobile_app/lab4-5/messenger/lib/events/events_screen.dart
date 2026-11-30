import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'event.dart';
import 'events_cubit.dart';
import 'events_repository.dart';

String _fmt(DateTime? d) {
  if (d == null) return '—';
  String two(int n) => n.toString().padLeft(2, '0');
  final l = d.toLocal();
  return '${two(l.day)}.${two(l.month)}.${l.year} ${two(l.hour)}:${two(l.minute)}';
}

String _date(String? iso) => _fmt(DateTime.tryParse(iso ?? ''));

class EventsScreen extends StatelessWidget {
  const EventsScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (c) => EventsCubit(c.read<EventsRepository>())..load(),
    child: const _EventsView(),
  );
}

class _EventsView extends StatefulWidget {
  const _EventsView();

  @override
  State<_EventsView> createState() => _EventsViewState();
}

class _EventsViewState extends State<_EventsView> {
  bool _favOnly = false;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<EventsCubit>();
    return Scaffold(
      appBar: AppBar(
        title: Text(_favOnly ? 'Избранное' : 'Космические события'),
        actions: [
          IconButton(
            icon: Icon(_favOnly ? Icons.star : Icons.star_border),
            onPressed: () => setState(() => _favOnly = !_favOnly),
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: cubit.load),
        ],
      ),
      body: _favOnly
          ? BlocBuilder<FavoritesCubit, List<Event>>(
              builder: (_, favs) => favs.isEmpty
                  ? const Center(child: Text('В избранном пусто'))
                  : _EventList(favs),
            )
          : BlocBuilder<EventsCubit, Load<List<Event>>>(
              builder: (_, state) => switch (state) {
                Initial() ||
                Loading() => const Center(child: CircularProgressIndicator()),
                Success(:final data) => _EventList(data),
                Failure(:final message) => _ErrorView(
                  message,
                  onRetry: cubit.load,
                  onCached: cubit.showCached,
                ),
                Offline(data: null) => _ErrorView(
                  'Сохранённых данных нет',
                  onRetry: cubit.load,
                ),
                Offline(:final data, :final updated) => Column(
                  children: [
                    Container(
                      width: double.infinity,
                      color: Colors.orange.shade100,
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        'Сервис недоступен. Показаны сохранённые данные\nОбновлено: ${_fmt(updated)}',
                      ),
                    ),
                    Expanded(child: _EventList(data!)),
                  ],
                ),
              },
            ),
    );
  }
}

class _EventList extends StatelessWidget {
  const _EventList(this.events);

  final List<Event> events;

  @override
  Widget build(BuildContext context) {
    final favs = context.watch<FavoritesCubit>();
    return ListView.builder(
      itemCount: events.length,
      itemBuilder: (context, i) {
        final e = events[i];
        return ListTile(
          leading: SizedBox(
            width: 56,
            height: 56,
            child: _Image(e.thumbnailUrl),
          ),
          title: Text(e.name),
          subtitle: Text('${dash(e.type)}\n${_date(e.date)}'),
          isThreeLine: true,
          trailing: IconButton(
            icon: Icon(favs.contains(e.id) ? Icons.star : Icons.star_border),
            onPressed: () => favs.toggle(e),
          ),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => EventDetailScreen(event: e)),
          ),
        );
      },
    );
  }
}

class EventDetailScreen extends StatelessWidget {
  const EventDetailScreen({super.key, required this.event});

  final Event event;

  @override
  Widget build(BuildContext context) {
    final favs = context.watch<FavoritesCubit>();
    return BlocProvider(
      create: (c) => EventCubit(c.read<EventsRepository>(), event.id)..load(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(event.name),
          actions: [
            IconButton(
              icon: Icon(
                favs.contains(event.id) ? Icons.star : Icons.star_border,
              ),
              onPressed: () => favs.toggle(event),
            ),
          ],
        ),
        body: BlocBuilder<EventCubit, Load<Event>>(
          builder: (context, state) => switch (state) {
            Success(:final data) => ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SizedBox(height: 220, child: _Image(data.imageUrl)),
                const SizedBox(height: 16),
                Text(data.name, style: Theme.of(context).textTheme.titleLarge),
                for (final (label, value) in [
                  ('Тип', dash(data.type)),
                  ('Дата', _date(data.date)),
                  ('Точность даты', dash(data.datePrecision)),
                  ('Место', dash(data.location)),
                  ('Длительность', dash(data.duration)),
                  (
                    'Трансляция идёт',
                    data.webcastLive == null
                        ? '—'
                        : (data.webcastLive! ? 'да' : 'нет'),
                  ),
                  ('Обновлено', _date(data.lastUpdated)),
                  ('Описание', dash(data.description)),
                ])
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(label),
                    subtitle: Text(value),
                  ),
              ],
            ),
            Failure(:final message) => _ErrorView(
              message,
              onRetry: context.read<EventCubit>().load,
            ),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      ),
    );
  }
}

class _Image extends StatelessWidget {
  const _Image(this.url);

  final String? url;

  @override
  Widget build(BuildContext context) => url == null
      ? const Icon(Icons.image_not_supported_outlined)
      : CachedNetworkImage(
          imageUrl: url!,
          fit: BoxFit.cover,
          placeholder: (_, _) =>
              const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          errorWidget: (_, _, _) => const Icon(Icons.broken_image_outlined),
        );
}

class _ErrorView extends StatelessWidget {
  const _ErrorView(this.message, {required this.onRetry, this.onCached});

  final String message;
  final VoidCallback onRetry;
  final VoidCallback? onCached;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off, size: 48),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: const Text('Повторить')),
          if (onCached != null)
            TextButton(
              onPressed: onCached,
              child: const Text(
                'Сервис недоступен — открыть сохранённые данные',
              ),
            ),
        ],
      ),
    ),
  );
}
