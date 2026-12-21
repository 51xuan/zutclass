import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/models/course.dart';

class CampusWeather {
  const CampusWeather({
    required this.temperature,
    required this.weatherCode,
    required this.windSpeed,
    required this.campus,
    required this.fetchedAt,
  });

  final double temperature;
  final int weatherCode;
  final double windSpeed;
  final ZutCampus campus;
  final DateTime fetchedAt;

  String get description {
    if (weatherCode == 0) return '晴朗';
    if (weatherCode <= 3) return '多云';
    if (weatherCode <= 48) return '雾/霾';
    if (weatherCode <= 67) return '有雨';
    if (weatherCode <= 77) return '降雪';
    if (weatherCode <= 82) return '阵雨';
    return '雷阵雨';
  }

  String get advice {
    if (weatherCode >= 51 && weatherCode <= 99) {
      return '龙湖/郑州有降水，出门去教学楼记得带伞';
    }
    if (temperature <= 6) {
      return '气温较低，早八出门记得加厚外套';
    }
    if (temperature >= 30) {
      return '天气较热，注意防晒补水，教室空调冷热交替';
    }
    if (windSpeed >= 25) {
      return '风力较大，骑车或步行穿过紫薇广场注意防风';
    }
    return '天气舒适，适合去图书馆或操场走走';
  }
}

class ZutWeatherService {
  const ZutWeatherService._();

  static Future<CampusWeather?> fetch(ZutCampus campus) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': campus.latitude.toStringAsFixed(4),
      'longitude': campus.longitude.toStringAsFixed(4),
      'current': 'temperature_2m,weather_code,wind_speed_10m',
      'timezone': 'Asia/Shanghai',
    });
    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final current = json['current'] as Map<String, dynamic>?;
      if (current == null) return null;
      return CampusWeather(
        temperature: (current['temperature_2m'] as num).toDouble(),
        weatherCode: (current['weather_code'] as num).toInt(),
        windSpeed: (current['wind_speed_10m'] as num).toDouble(),
        campus: campus,
        fetchedAt: DateTime.now(),
      );
    } catch (_) {
      return null;
    }
  }
}
