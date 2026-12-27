class Trip {
  final String destination;
  final DateTime arrival;
  final DateTime started;
  final List<String> contacts;
  final String code;
  final double? destLat;
  final double? destLng;
  String status; // active, safe, sos, missed

  Trip({
    required this.destination,
    required this.arrival,
    required this.started,
    required this.contacts,
    this.code = '',
    this.destLat,
    this.destLng,
    this.status = 'active',
  });

  Map<String, dynamic> toJson() => {
    'destination': destination,
    'arrival': arrival.toIso8601String(),
    'started': started.toIso8601String(),
    'contacts': contacts,
    'code': code,
    if (destLat != null) 'destLat': destLat,
    if (destLng != null) 'destLng': destLng,
    'status': status,
  };

  factory Trip.fromJson(Map<String, dynamic> j) => Trip(
    destination: j['destination'] as String,
    arrival: DateTime.parse(j['arrival'] as String),
    started: DateTime.parse(j['started'] as String),
    contacts: List<String>.from(j['contacts'] as List),
    code: (j['code'] as String?) ?? '',
    destLat: (j['destLat'] as num?)?.toDouble(),
    destLng: (j['destLng'] as num?)?.toDouble(),
    status: j['status'] as String,
  );
}
