import 'package:shared_preferences/shared_preferences.dart';

/// [KRITERIA 3 - LOCAL STORAGE: SharedPreferences]
/// Menyimpan data sederhana berbentuk key-value: "kota terakhir yang dicari".
class PrefsService {
  static const String _lastCityKey = 'last_city';

  /// Simpan kota terakhir yang berhasil dicari.
  Future<void> saveLastCity(String city) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastCityKey, city);
  }

  /// Ambil kota terakhir; null jika belum pernah mencari.
  Future<String?> getLastCity() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastCityKey);
  }
}
