class Event {
  Event(this.json) : id = json['id'] as int, name = json['name'] as String;

  final Map<String, dynamic> json;
  final int id;
  final String name;

  Map<String, dynamic>? _map(String key) => json[key] as Map<String, dynamic>?;

  String? get imageUrl => _map('image')?['image_url'] as String?;
  String? get thumbnailUrl =>
      _map('image')?['thumbnail_url'] as String? ?? imageUrl;
  String? get type => _map('type')?['name'] as String?;
  String? get date => json['date'] as String?;
  String? get location => json['location'] as String?;
  String? get description => json['description'] as String?;
  String? get duration => json['duration'] as String?;
  String? get datePrecision => _map('date_precision')?['name'] as String?;
  bool? get webcastLive => json['webcast_live'] as bool?;
  String? get lastUpdated => json['last_updated'] as String?;
}

String dash(Object? value) =>
    value == null || '$value'.isEmpty ? '—' : '$value';
