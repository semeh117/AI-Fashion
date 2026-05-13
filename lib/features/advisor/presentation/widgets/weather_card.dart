import 'package:flutter/material.dart';

import '../../../../models/weather_info.dart';

class WeatherCard extends StatelessWidget {
  const WeatherCard({
    super.key,
    required this.weather,
  });

  final WeatherInfo weather;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEEF6F8), Color(0xFFE5EFF2)],
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(color: const Color(0xFFCBDDE0)),
            ),
            child: Icon(
              _iconForCode(weather.weatherCode),
              color: const Color(0xFF0E5E62),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(weather.city, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  '${weather.temperatureC.toStringAsFixed(1)} C | ${weather.description}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconForCode(int code) {
    if (code == 0) {
      return Icons.wb_sunny_outlined;
    }
    if (code >= 1 && code <= 3) {
      return Icons.cloud_outlined;
    }
    if (code >= 51 && code <= 65) {
      return Icons.umbrella_outlined;
    }
    if (code >= 71 && code <= 75) {
      return Icons.ac_unit;
    }
    if (code >= 95) {
      return Icons.thunderstorm_outlined;
    }
    return Icons.cloud;
  }
}
