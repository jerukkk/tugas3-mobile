import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/air_quality.dart';

/// Exception dengan pesan yang ramah pengguna (langsung ditampilkan di UI).
class AirQualityException implements Exception {
  final String message;
  const AirQualityException(this.message);

  @override
  String toString() => message;
}

/// [KRITERIA 1 - REST API] Service untuk mengambil data AQI dari WAQI API
/// menggunakan package `http`.
class AirQualityService {
  /// Token TIDAK di-hardcode: dibaca saat build dari
  /// `flutter run --dart-define=WAQI_TOKEN=xxxx`.
  static const String envToken = String.fromEnvironment('WAQI_TOKEN');

  static const Duration timeout = Duration(seconds: 10);

  final http.Client _client;
  final String _token;

  /// [client] dan [token] bisa diganti saat unit test.
  AirQualityService({http.Client? client, String? token})
      : _client = client ?? http.Client(),
        _token = token ?? envToken;

  bool get hasToken => _token.trim().isNotEmpty;

  /// GET https://api.waqi.info/feed/{city}/?token={TOKEN}
  Future<AirQuality> fetchByCity(String city) async {
    final query = city.trim();

    if (!hasToken) {
      throw const AirQualityException(
        'Token WAQI belum diatur.\n'
        'Jalankan aplikasi dengan:\n'
        'flutter run --dart-define=WAQI_TOKEN=token_anda',
      );
    }
    if (query.isEmpty) {
      throw const AirQualityException('Nama kota tidak boleh kosong.');
    }

    final uri = Uri.parse(
      'https://api.waqi.info/feed/${Uri.encodeComponent(query)}/'
      '?token=${Uri.encodeQueryComponent(_token)}',
    );

    final http.Response response;
    try {
      // Timeout 10 detik supaya UI tidak menunggu selamanya.
      response = await _client.get(uri).timeout(timeout);
    } on TimeoutException {
      throw const AirQualityException(
        'Server terlalu lama merespons (lebih dari 10 detik). Coba lagi nanti.',
      );
    } on SocketException {
      throw const AirQualityException(
        'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
      );
    } on http.ClientException {
      throw const AirQualityException(
        'Gagal terhubung ke server. Periksa koneksi internet Anda.',
      );
    }

    if (response.statusCode != 200) {
      throw AirQualityException(
        'Server mengembalikan kode ${response.statusCode}. Coba lagi nanti.',
      );
    }

    final Map<String, dynamic> body;
    try {
      body = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw const AirQualityException('Format data dari server tidak valid.');
    }

    // Kasus khusus: WAQI tetap membalas HTTP 200 tetapi dengan status "error".
    if (body['status'] != 'ok') {
      throw AirQualityException(_errorMessage(body['data'], query));
    }

    final data = body['data'];
    if (data is! Map<String, dynamic>) {
      throw const AirQualityException('Data kualitas udara tidak ditemukan.');
    }

    final result = AirQuality.fromJson(data);

    // Kasus khusus: aqi berupa "-" artinya stasiun belum punya data.
    if (result.aqi == null) {
      throw AirQualityException(
        'Stasiun "${result.cityName}" ditemukan, tetapi data AQI '
        'sedang tidak tersedia.',
      );
    }
    return result;
  }

  /// Menerjemahkan pesan error WAQI ke pesan yang ramah pengguna.
  String _errorMessage(dynamic apiMessage, String city) {
    final msg = apiMessage?.toString() ?? '';
    final lower = msg.toLowerCase();
    if (lower.contains('unknown station')) {
      return 'Kota "$city" tidak ditemukan. Coba nama kota lain '
          '(gunakan nama dalam bahasa Inggris, misal "jakarta").';
    }
    if (lower.contains('invalid key')) {
      return 'Token WAQI tidak valid. Periksa kembali token Anda.';
    }
    if (lower.contains('over quota')) {
      return 'Batas permintaan API tercapai. Coba lagi beberapa saat lagi.';
    }
    return msg.isEmpty
        ? 'Terjadi kesalahan saat mengambil data.'
        : 'Terjadi kesalahan: $msg';
  }
}
