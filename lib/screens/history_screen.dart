import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/history_database.dart';
import '../utils/aqi_category.dart';

/// [KRITERIA 3 - SQLite] Halaman riwayat pencarian.
/// - Data dibaca dari SQLite, terbaru di atas.
/// - Ketuk item -> kembali ke Home dan cari ulang kota tersebut.
/// - Swipe item -> hapus satu item.
/// - Tombol di AppBar -> hapus semua.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _db = HistoryDatabase.instance;
  final _dateFormat = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');

  // Future disimpan di state (sama seperti Home), bukan dipanggil di build().
  late Future<List<HistoryEntry>> _future;

  @override
  void initState() {
    super.initState();
    _future = _db.getAll();
  }

  Future<void> _deleteItem(List<HistoryEntry> items, HistoryEntry entry) async {
    // Hapus dari list di layar dulu (wajib untuk Dismissible), lalu dari DB.
    setState(() => items.remove(entry));
    await _db.delete(entry.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('"${entry.city}" dihapus dari riwayat')),
    );
  }

  Future<void> _clearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus semua riwayat?'),
        content: const Text('Semua riwayat pencarian akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _db.clearAll();
    if (!mounted) return;
    setState(() => _future = _db.getAll());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Pencarian'),
        actions: [
          IconButton(
            tooltip: 'Hapus semua',
            icon: const Icon(Icons.delete_sweep),
            onPressed: _clearAll,
          ),
        ],
      ),
      body: FutureBuilder<List<HistoryEntry>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Gagal memuat riwayat: ${snapshot.error}'),
            );
          }

          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.history_toggle_off, size: 64),
                  SizedBox(height: 12),
                  Text('Belum ada riwayat pencarian.'),
                ],
              ),
            );
          }

          return ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final entry = items[index];
              final category = AqiCategory.fromAqi(entry.aqi);
              return Dismissible(
                key: ValueKey(entry.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: Theme.of(context).colorScheme.error,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  child: Icon(
                    Icons.delete,
                    color: Theme.of(context).colorScheme.onError,
                  ),
                ),
                onDismissed: (_) => _deleteItem(items, entry),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: category.color,
                    foregroundColor: category.onColor,
                    child: Text(
                      '${entry.aqi}',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  title: Text(entry.city),
                  subtitle: Text(
                    '${category.label}\n${_dateFormat.format(entry.searchedAt)}',
                  ),
                  isThreeLine: true,
                  trailing: const Icon(Icons.chevron_right),
                  // Kirim nama kota kembali ke Home untuk dicari ulang.
                  onTap: () => Navigator.pop(context, entry.city),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
