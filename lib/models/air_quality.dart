/// Model data kualitas udara hasil parsing JSON dari WAQI API.
///
/// [KRITERIA 1 - REST API] Model ini mengubah JSON response menjadi objek Dart.
/// Contoh bagian `data` dari response:
/// {
///   "aqi": 57,
///   "city": {"name": "Jakarta"},
///   "dominentpol": "pm25",
///   "iaqi": {"pm25": {"v": 57}, "pm10": {"v": 30}, "t": {"v": 29}, "h": {"v": 70}},
///   "time": {"s": "2026-12-09 10:00:00"}
/// }
class AirQuality {
  final String cityName;

  /// Nilai AQI. Null jika API mengirim "-" (data stasiun sedang tidak ada).
  final int? aqi;
  final String? dominantPollutant;
  final double? pm25;
  final double? pm10;
  final double? temperature;
  final double? humidity;
  final String? updatedAt;

  const AirQuality({
    required this.cityName,
    required this.aqi,
    this.dominantPollutant,
    this.pm25,
    this.pm10,
    this.temperature,
    this.humidity,
    this.updatedAt,
  });

  /// Parsing dari objek `data` pada response WAQI.
  factory AirQuality.fromJson(Map<String, dynamic> json) {
    // iaqi bisa tidak ada sama sekali, jadi pakai map kosong sebagai default.
    final iaqi = json['iaqi'] is Map<String, dynamic>
        ? json['iaqi'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final city = json['city'] is Map<String, dynamic>
        ? json['city'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final time = json['time'] is Map<String, dynamic>
        ? json['time'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final dominant = json['dominentpol']; // ejaan "dominentpol" memang dari API

    return AirQuality(
      cityName: (city['name'] as String?) ?? 'Tidak diketahui',
      aqi: _parseAqi(json['aqi']),
      dominantPollutant:
          (dominant is String && dominant.isNotEmpty) ? dominant : null,
      pm25: _readIaqi(iaqi, 'pm25'),
      pm10: _readIaqi(iaqi, 'pm10'),
      temperature: _readIaqi(iaqi, 't'),
      humidity: _readIaqi(iaqi, 'h'),
      updatedAt: time['s'] as String?,
    );
  }

  /// Kasus khusus: aqi bisa berupa angka, string angka, atau "-" (bukan angka).
  static int? _parseAqi(dynamic value) {
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value.trim());
    return null; // termasuk "-" atau null
  }

  /// Kasus khusus: field iaqi (pm25, pm10, t, h) boleh tidak ada.
  static double? _readIaqi(Map<String, dynamic> iaqi, String key) {
    final entry = iaqi[key];
    if (entry is Map && entry['v'] is num) {
      return (entry['v'] as num).toDouble();
    }
    return null;
  }

  /// Nama polutan dominan yang lebih mudah dibaca.
  String get dominantPollutantLabel {
    switch (dominantPollutant) {
      case 'pm25':
        return 'PM2.5';
      case 'pm10':
        return 'PM10';
      case 'o3':
        return 'Ozon (O₃)';
      case 'no2':
        return 'NO₂';
      case 'so2':
        return 'SO₂';
      case 'co':
        return 'CO';
      case null:
        return '-';
      default:
        return dominantPollutant!.toUpperCase();
    }
  }
}
