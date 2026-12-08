import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Satu baris riwayat pencarian di tabel SQLite.
class HistoryEntry {
  final int id;
  final String city;
  final int aqi;
  final DateTime searchedAt;

  const HistoryEntry({
    required this.id,
    required this.city,
    required this.aqi,
    required this.searchedAt,
  });

  factory HistoryEntry.fromMap(Map<String, Object?> map) => HistoryEntry(
        id: map['id'] as int,
        city: map['city'] as String,
        aqi: map['aqi'] as int,
        searchedAt:
            DateTime.fromMillisecondsSinceEpoch(map['searched_at'] as int),
      );
}

/// [KRITERIA 3 - LOCAL STORAGE: SQLite]
/// Menyimpan riwayat pencarian (id, nama kota, nilai AQI, waktu pencarian)
/// menggunakan package `sqflite`.
class HistoryDatabase {
  // Singleton: cukup satu koneksi database untuk seluruh aplikasi.
  HistoryDatabase._();
  static final HistoryDatabase instance = HistoryDatabase._();

  static const String _table = 'history';
  Database? _db;

  Future<Database> get database async {
    return _db ??= await _open();
  }

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'air_quality.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        // UNIQUE + COLLATE NOCASE: "Jakarta" dan "jakarta" dianggap kota sama,
        // sehingga tidak ada data duplikat.
        await db.execute('''
          CREATE TABLE $_table (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            city TEXT NOT NULL UNIQUE COLLATE NOCASE,
            aqi INTEGER NOT NULL,
            searched_at INTEGER NOT NULL
          )
        ''');
      },
    );
  }

  /// Simpan pencarian. Jika kota sudah ada -> UPDATE aqi & waktu saja,
  /// jika belum ada -> INSERT baris baru.
  Future<void> upsert(String city, int aqi) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final updated = await db.update(
      _table,
      {'aqi': aqi, 'searched_at': now},
      where: 'city = ?',
      whereArgs: [city],
    );
    if (updated == 0) {
      await db.insert(_table, {
        'city': city,
        'aqi': aqi,
        'searched_at': now,
      });
    }
  }

  /// Ambil semua riwayat, yang terbaru di atas.
  Future<List<HistoryEntry>> getAll() async {
    final db = await database;
    final rows = await db.query(_table, orderBy: 'searched_at DESC');
    return rows.map(HistoryEntry.fromMap).toList();
  }

  /// Hapus satu item (dipakai saat swipe).
  Future<void> delete(int id) async {
    final db = await database;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  /// Hapus semua riwayat.
  Future<void> clearAll() async {
    final db = await database;
    await db.delete(_table);
  }
}
