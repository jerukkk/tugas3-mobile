import 'package:flutter/material.dart';

import '../models/air_quality.dart';
import '../utils/aqi_category.dart';

/// [KRITERIA 2 - ASYNCHRONOUS UI: state SUCCESS]
/// Kartu hasil: angka AQI besar, warna latar sesuai kategori, label kategori,
/// saran singkat, dan detail polutan.
class AqiCard extends StatelessWidget {
  final AirQuality data;

  const AqiCard({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final aqi = data.aqi ?? 0;
    final category = AqiCategory.fromAqi(aqi);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Kartu utama berwarna sesuai kategori AQI.
        Card(
          color: category.color,
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: DefaultTextStyle.merge(
              style: TextStyle(color: category.onColor),
              child: Column(
                children: [
                  Text(
                    data.cityName,
                    textAlign: TextAlign.center,
                    style: textTheme.titleMedium
                        ?.copyWith(color: category.onColor),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$aqi',
                    style: textTheme.displayLarge?.copyWith(
                      color: category.onColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 80,
                    ),
                  ),
                  Text(
                    'AQI',
                    style: textTheme.labelLarge
                        ?.copyWith(color: category.onColor),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    category.label,
                    textAlign: TextAlign.center,
                    style: textTheme.titleLarge?.copyWith(
                      color: category.onColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    category.advice,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium
                        ?.copyWith(color: category.onColor),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Detail polutan & cuaca.
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                _DetailTile(
                  icon: Icons.warning_amber_rounded,
                  label: 'Polutan dominan',
                  value: data.dominantPollutantLabel,
                ),
                _DetailTile(
                  icon: Icons.grain,
                  label: 'PM2.5',
                  value: _format(data.pm25),
                ),
                _DetailTile(
                  icon: Icons.blur_on,
                  label: 'PM10',
                  value: _format(data.pm10),
                ),
                _DetailTile(
                  icon: Icons.thermostat,
                  label: 'Suhu',
                  value: _format(data.temperature, unit: ' °C'),
                ),
                _DetailTile(
                  icon: Icons.water_drop_outlined,
                  label: 'Kelembapan',
                  value: _format(data.humidity, unit: ' %'),
                ),
                _DetailTile(
                  icon: Icons.schedule,
                  label: 'Diperbarui',
                  value: data.updatedAt ?? '-',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Tampilkan "-" jika data tidak tersedia.
  static String _format(double? value, {String unit = ''}) {
    if (value == null) return '-';
    final text = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
    return '$text$unit';
  }
}

class _DetailTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      leading: Icon(icon),
      title: Text(label),
      trailing: Text(
        value,
        style: Theme.of(context)
            .textTheme
            .bodyLarge
            ?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}
