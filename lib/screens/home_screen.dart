import 'package:flutter/material.dart';

import '../models/air_quality.dart';
import '../services/air_quality_service.dart';
import '../services/history_database.dart';
import '../services/prefs_service.dart';
import '../widgets/aqi_card.dart';
import 'history_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _controller = TextEditingController();
  final _service = AirQualityService();
  final _prefs = PrefsService();
  final _history = HistoryDatabase.instance;

  /// [KRITERIA 2 - ASYNCHRONOUS UI]
  /// Future DISIMPAN di state. build() hanya membaca variabel ini dan tidak
  /// pernah memanggil API, sehingga rebuild (misal saat keyboard muncul)
  /// tidak memicu request berulang. Future baru hanya dibuat saat user mencari.
  Future<AirQuality>? _future;
  String? _currentCity;

  @override
  void initState() {
    super.initState();
    _loadLastCity();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// [KRITERIA 3 - SharedPreferences] Saat aplikasi dibuka, baca kota terakhir
  /// lalu otomatis cari kota tersebut.
  Future<void> _loadLastCity() async {
    final lastCity = await _prefs.getLastCity();
    if (!mounted || lastCity == null || lastCity.isEmpty) return;
    _controller.text = lastCity;
    _search(lastCity);
  }

  /// Memulai pencarian: membuat Future baru lalu setState agar FutureBuilder
  /// menampilkan state loading -> success / error.
  void _search(String city) {
    final query = city.trim();
    if (query.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan nama kota terlebih dahulu.')),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _currentCity = query;
      _future = _fetchAndSave(query);
    });
  }

  /// Ambil data dari API, lalu simpan ke local storage jika berhasil.
  Future<AirQuality> _fetchAndSave(String city) async {
    final data = await _service.fetchByCity(city); // KRITERIA 1: REST API
    try {
      await _prefs.saveLastCity(city); // KRITERIA 3: SharedPreferences
      await _history.upsert(city, data.aqi!); // KRITERIA 3: SQLite
    } catch (e) {
      // Gagal menyimpan lokal tidak boleh menggagalkan tampilan hasil.
      debugPrint('Gagal menyimpan ke penyimpanan lokal: $e');
    }
    return data;
  }

  Future<void> _openHistory() async {
    // Halaman riwayat mengembalikan nama kota jika salah satu item diketuk.
    final city = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const HistoryScreen()),
    );
    if (!mounted || city == null) return;
    _controller.text = city;
    _search(city);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Air Quality App'),
        actions: [
          IconButton(
            tooltip: 'Riwayat pencarian',
            icon: const Icon(Icons.history),
            onPressed: _openHistory,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildSearchBar(),
            Expanded(child: _buildResult()),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              onSubmitted: _search,
              decoration: const InputDecoration(
                hintText: 'Cari kota, misal: jakarta',
                prefixIcon: Icon(Icons.location_city),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: () => _search(_controller.text),
            icon: const Icon(Icons.search),
            label: const Text('Cari'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 56),
            ),
          ),
        ],
      ),
    );
  }

  /// [KRITERIA 2 - ASYNCHRONOUS UI] FutureBuilder dengan 3 state:
  /// loading, success, dan error.
  Widget _buildResult() {
    if (_future == null) return _buildInitial();

    return FutureBuilder<AirQuality>(
      future: _future,
      builder: (context, snapshot) {
        // State 1: LOADING
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Mengambil data...'),
              ],
            ),
          );
        }

        // State 2: ERROR
        if (snapshot.hasError) {
          final error = snapshot.error;
          final message = error is AirQualityException
              ? error.message
              : 'Terjadi kesalahan tak terduga.';
          return _buildError(message);
        }

        // State 3: SUCCESS
        if (snapshot.hasData) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [AqiCard(data: snapshot.data!)],
          );
        }

        return _buildInitial();
      },
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off,
              size: 72,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            // Tombol "Coba Lagi" membuat Future baru untuk kota yang sama.
            FilledButton.icon(
              onPressed: () => _search(_currentCity ?? _controller.text),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  /// Tampilan awal sebelum ada pencarian.
  Widget _buildInitial() {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.air, size: 72, color: colors.primary),
            const SizedBox(height: 16),
            const Text(
              'Ketik nama kota untuk melihat kualitas udaranya.',
              textAlign: TextAlign.center,
            ),
            // Peringatan jelas jika token belum diberikan lewat --dart-define.
            if (!_service.hasToken) ...[
              const SizedBox(height: 16),
              Card(
                color: colors.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    'Token WAQI belum diatur. Jalankan aplikasi dengan:\n'
                    'flutter run --dart-define=WAQI_TOKEN=token_anda',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.onErrorContainer),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
