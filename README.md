# Air Quality App

Aplikasi Flutter untuk mengecek kualitas udara (AQI) suatu kota menggunakan
[WAQI API](https://aqicn.org/api/). Dibuat untuk tugas kuliah dengan tiga
kriteria: **REST API**, **Asynchronous UI**, dan **Local Storage**.

## 1. Mendapatkan token WAQI

1. Buka https://aqicn.org/data-platform/token/
2. Isi email dan nama, setujui syarat penggunaan, lalu kirim.
3. Buka email konfirmasi; token (deretan huruf/angka) akan ditampilkan.

Token **tidak** disimpan di kode. Token dibaca saat build melalui
`--dart-define`.

## 2. Menjalankan aplikasi

```bash
flutter pub get
flutter run --dart-define=WAQI_TOKEN=token_anda
```

Jika token tidak diberikan, aplikasi tetap berjalan tetapi menampilkan pesan
bahwa token belum diatur.

> Aplikasi ditujukan untuk **Android/iOS** (package `sqflite` tidak mendukung
> web/desktop secara bawaan).

Cek kualitas kode dan unit test:

```bash
flutter analyze
flutter test
```

## 3. Struktur proyek

```
lib/
  main.dart                          # entry point, tema Material 3
  models/air_quality.dart            # model + fromJson
  services/air_quality_service.dart  # REST API (http)
  services/prefs_service.dart        # SharedPreferences
  services/history_database.dart     # SQLite (sqflite)
  screens/home_screen.dart           # pencarian + FutureBuilder
  screens/history_screen.dart        # halaman riwayat
  widgets/aqi_card.dart              # kartu hasil AQI
  utils/aqi_category.dart            # kategori, warna, saran AQI
test/air_quality_test.dart           # unit test model & service
```

## 4. Pemetaan kriteria tugas

| Kriteria | Poin | File / kode |
|---|---|---|
| **1. REST API** | GET `https://api.waqi.info/feed/{city}/?token=...` dengan package `http` | `lib/services/air_quality_service.dart` → `fetchByCity()` |
| | Token dari `--dart-define`, pesan jelas jika kosong | `air_quality_service.dart` → `String.fromEnvironment('WAQI_TOKEN')`, `hasToken`; peringatan di `home_screen.dart` → `_buildInitial()` |
| | Model `AirQuality.fromJson` (kota, AQI, `dominentpol`, PM2.5, PM10, suhu `iaqi.t`, kelembapan `iaqi.h`, `time.s`) | `lib/models/air_quality.dart` |
| | `status: "error"` / "Unknown station" | `air_quality_service.dart` → cek `body['status']`, `_errorMessage()` |
| | AQI berupa `"-"` | `air_quality.dart` → `_parseAqi()`; `air_quality_service.dart` → cek `result.aqi == null` |
| | Field `iaqi` tidak ada | `air_quality.dart` → `_readIaqi()` (nilai null, ditampilkan "-") |
| | Timeout 10 detik | `air_quality_service.dart` → `.timeout(timeout)` + `on TimeoutException` |
| | Tidak ada internet | `air_quality_service.dart` → `on SocketException`, `on http.ClientException` |
| | Exception ramah pengguna | `AirQualityException` di `air_quality_service.dart` |
| | Izin internet | `android/app/src/main/AndroidManifest.xml` → `android.permission.INTERNET` |
| **2. Asynchronous UI** | `FutureBuilder` untuk hasil pencarian | `lib/screens/home_screen.dart` → `_buildResult()` |
| | Loading: `CircularProgressIndicator` + "Mengambil data..." | `home_screen.dart` → `ConnectionState.waiting` |
| | Success: kartu AQI angka besar, warna kategori, label, saran, detail polutan | `lib/widgets/aqi_card.dart`, `lib/utils/aqi_category.dart` |
| | Error: ikon, pesan, tombol "Coba Lagi" | `home_screen.dart` → `_buildError()` |
| | Future disimpan di state, tidak memanggil API di `build()` | `home_screen.dart` → field `_future`, diisi hanya di `_search()` |
| **3. Local Storage** | SharedPreferences: simpan kota terakhir | `lib/services/prefs_service.dart` → `saveLastCity()` / `getLastCity()` |
| | Auto-load & cari kota terakhir saat app dibuka | `home_screen.dart` → `initState()` → `_loadLastCity()` |
| | SQLite: tabel riwayat (id, kota, AQI, waktu) | `lib/services/history_database.dart` → `onCreate` |
| | Kota sama tidak duplikat (update AQI & waktu) | `history_database.dart` → `upsert()` + `UNIQUE COLLATE NOCASE` |
| | Halaman Riwayat, terbaru di atas | `lib/screens/history_screen.dart`, `getAll()` → `ORDER BY searched_at DESC` |
| | Ketuk untuk cari ulang | `history_screen.dart` → `onTap` → `Navigator.pop(context, entry.city)` |
| | Swipe hapus per item, hapus semua | `history_screen.dart` → `Dismissible` / `_deleteItem()`, `_clearAll()` |

## 5. Kategori AQI

| AQI | Kategori | Warna |
|---|---|---|
| 0–50 | Baik | Hijau |
| 51–100 | Sedang | Kuning |
| 101–150 | Tidak Sehat bagi Kelompok Sensitif | Oranye |
| 151–200 | Tidak Sehat | Merah |
| 201–300 | Sangat Tidak Sehat | Ungu |
| 301+ | Berbahaya | Maroon |
