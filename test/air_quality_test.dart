import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:air_quality_app/models/air_quality.dart';
import 'package:air_quality_app/services/air_quality_service.dart';
import 'package:air_quality_app/utils/aqi_category.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

AirQualityService _serviceReturning(Map<String, dynamic> body) {
  return AirQualityService(
    token: 'dummy',
    client: MockClient((_) async => http.Response(jsonEncode(body), 200)),
  );
}

void main() {
  group('AirQuality.fromJson', () {
    test('membaca semua field', () {
      final aq = AirQuality.fromJson({
        'aqi': 57,
        'city': {'name': 'Jakarta'},
        'dominentpol': 'pm25',
        'iaqi': {
          'pm25': {'v': 57},
          'pm10': {'v': 30.5},
          't': {'v': 29},
          'h': {'v': 70},
        },
        'time': {'s': '2026-12-09 10:00:00'},
      });
      expect(aq.cityName, 'Jakarta');
      expect(aq.aqi, 57);
      expect(aq.dominantPollutantLabel, 'PM2.5');
      expect(aq.pm25, 57);
      expect(aq.pm10, 30.5);
      expect(aq.temperature, 29);
      expect(aq.humidity, 70);
      expect(aq.updatedAt, '2026-12-09 10:00:00');
    });

    test('aqi "-" dan iaqi kosong', () {
      final aq = AirQuality.fromJson({
        'aqi': '-',
        'city': {'name': 'X'},
      });
      expect(aq.aqi, isNull);
      expect(aq.pm25, isNull);
      expect(aq.humidity, isNull);
      expect(aq.dominantPollutantLabel, '-');
    });
  });

  group('AirQualityService', () {
    test('token kosong', () {
      final s = AirQualityService(token: '');
      expect(s.fetchByCity('jakarta'), throwsA(isA<AirQualityException>()));
    });

    test('status error "Unknown station"', () async {
      final s = _serviceReturning({'status': 'error', 'data': 'Unknown station'});
      await expectLater(
        s.fetchByCity('kotaxyz'),
        throwsA(predicate((e) => e.toString().contains('tidak ditemukan'))),
      );
    });

    test('aqi "-" dilempar sebagai exception', () async {
      final s = _serviceReturning({
        'status': 'ok',
        'data': {'aqi': '-', 'city': {'name': 'X'}},
      });
      await expectLater(
        s.fetchByCity('x'),
        throwsA(predicate((e) => e.toString().contains('tidak tersedia'))),
      );
    });

    test('tidak ada internet', () async {
      final s = AirQualityService(
        token: 'dummy',
        client: MockClient((_) async => throw const SocketException('offline')),
      );
      await expectLater(
        s.fetchByCity('x'),
        throwsA(predicate((e) => e.toString().contains('internet'))),
      );
    });

    test('timeout', () async {
      final s = AirQualityService(
        token: 'dummy',
        client: MockClient((_) => Completer<http.Response>().future),
      );
      await expectLater(
        s.fetchByCity('x').timeout(
          const Duration(seconds: 15),
          onTimeout: () => throw StateError('tidak timeout'),
        ),
        throwsA(predicate((e) => e.toString().contains('10 detik'))),
      );
    }, timeout: const Timeout(Duration(seconds: 20)));
  });

  test('kategori AQI', () {
    expect(AqiCategory.fromAqi(50).label, 'Baik');
    expect(AqiCategory.fromAqi(51).label, 'Sedang');
    expect(AqiCategory.fromAqi(150).label,
        'Tidak Sehat bagi Kelompok Sensitif');
    expect(AqiCategory.fromAqi(200).label, 'Tidak Sehat');
    expect(AqiCategory.fromAqi(300).label, 'Sangat Tidak Sehat');
    expect(AqiCategory.fromAqi(301).label, 'Berbahaya');
  });
}
