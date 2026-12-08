import 'package:flutter/material.dart';

/// Kategori AQI berdasarkan standar US EPA (dipakai oleh WAQI).
class AqiCategory {
  final String label;
  final Color color; // warna latar kartu
  final Color onColor; // warna teks di atas latar
  final String advice; // saran singkat

  const AqiCategory({
    required this.label,
    required this.color,
    required this.onColor,
    required this.advice,
  });

  /// Menentukan kategori dari nilai AQI.
  static AqiCategory fromAqi(int aqi) {
    if (aqi <= 50) return good;
    if (aqi <= 100) return moderate;
    if (aqi <= 150) return sensitive;
    if (aqi <= 200) return unhealthy;
    if (aqi <= 300) return veryUnhealthy;
    return hazardous;
  }

  static const good = AqiCategory(
    label: 'Baik',
    color: Color(0xFF009966), // hijau
    onColor: Colors.white,
    advice: 'Kualitas udara bagus. Nikmati aktivitas di luar ruangan!',
  );

  static const moderate = AqiCategory(
    label: 'Sedang',
    color: Color(0xFFFFDE33), // kuning
    onColor: Colors.black87,
    advice: 'Udara cukup baik. Orang yang sangat sensitif sebaiknya '
        'mengurangi aktivitas berat di luar.',
  );

  static const sensitive = AqiCategory(
    label: 'Tidak Sehat bagi Kelompok Sensitif',
    color: Color(0xFFFF9933), // oranye
    onColor: Colors.black87,
    advice: 'Anak-anak, lansia, dan penderita penyakit pernapasan '
        'sebaiknya membatasi aktivitas di luar.',
  );

  static const unhealthy = AqiCategory(
    label: 'Tidak Sehat',
    color: Color(0xFFCC0033), // merah
    onColor: Colors.white,
    advice: 'Semua orang sebaiknya mengurangi aktivitas di luar '
        'dan memakai masker.',
  );

  static const veryUnhealthy = AqiCategory(
    label: 'Sangat Tidak Sehat',
    color: Color(0xFF660099), // ungu
    onColor: Colors.white,
    advice: 'Hindari aktivitas di luar ruangan. Tutup jendela dan '
        'gunakan masker N95 jika harus keluar.',
  );

  static const hazardous = AqiCategory(
    label: 'Berbahaya',
    color: Color(0xFF7E0023), // maroon
    onColor: Colors.white,
    advice: 'Kondisi darurat kesehatan. Tetap di dalam ruangan '
        'dan hindari semua aktivitas di luar.',
  );
}
