// lib/weather_service.dart
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'weather_model.dart';
import 'api_key.dart';

class WeatherService {
  // The real key lives in lib/api_key.dart, which is listed in .gitignore,
  // so it never goes to GitHub. See api_key.example.dart for the format.
  static const String apiKey = openWeatherApiKey;

  static const String _host = 'api.openweathermap.org';

  static Future<WeatherData> getWeatherForCity(String city) async {
    final currentData = await _getJson('/data/2.5/weather', {'q': city});
    final forecastData = await _getJson('/data/2.5/forecast', {'q': city});
    return _parseWeatherData(currentData, forecastData);
  }

  static Future<WeatherData> getWeatherForLocation(
    double lat,
    double lon,
  ) async {
    final params = {'lat': lat.toString(), 'lon': lon.toString()};
    final currentData = await _getJson('/data/2.5/weather', params);
    final forecastData = await _getJson('/data/2.5/forecast', params);
    return _parseWeatherData(currentData, forecastData);
  }

  static Future<dynamic> _getJson(
    String path,
    Map<String, String> params,
  ) async {
    final uri = Uri.https(_host, path, {
      ...params,
      'appid': apiKey,
      'units': 'metric',
    });

    http.Response response;
    try {
      response = await http.get(uri).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw Exception(
        'The weather service is taking too long. Please try again.',
      );
    } catch (_) {
      throw Exception(
        'No internet connection. Please check your connection and try again.',
      );
    }

    if (response.statusCode == 404) {
      throw Exception('City not found. Please try another location.');
    }
    if (response.statusCode == 401) {
      throw Exception(
        'The weather API key is not working. Please check the key in api_key.dart.',
      );
    }
    if (response.statusCode != 200) {
      throw Exception('Could not load the weather. Please try again.');
    }

    return json.decode(response.body);
  }

  /// Converts an API timestamp to the searched city's own local time.
  /// The API gives a timezone offset in seconds; adding it to the UTC
  /// timestamp gives a DateTime whose clock fields read as city time.
  static DateTime _cityTime(int epochSeconds, int timezoneOffsetSeconds) {
    return DateTime.fromMillisecondsSinceEpoch(
      (epochSeconds + timezoneOffsetSeconds) * 1000,
      isUtc: true,
    );
  }

  static String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  static WeatherData _parseWeatherData(
    dynamic currentData,
    dynamic forecastData,
  ) {
    final timezoneOffset = (currentData['timezone'] as num?)?.toInt() ?? 0;

    // Day or night at the city's own sunrise/sunset, not the phone clock.
    final nowSeconds = currentData['dt'] as int;
    final sunriseSeconds = currentData['sys']?['sunrise'] as int?;
    final sunsetSeconds = currentData['sys']?['sunset'] as int?;
    final isDayTime = (sunriseSeconds != null && sunsetSeconds != null)
        ? nowSeconds >= sunriseSeconds && nowSeconds < sunsetSeconds
        : DateTime.now().hour > 6 && DateTime.now().hour < 18;

    final city = (currentData['name'] as String?) ?? 'Unknown City';
    final tempC = (currentData['main']['temp'] as num).toDouble();
    final condition =
        (currentData['weather'][0]['main'] as String?) ?? 'Unknown';
    final description = _capitalize(
      (currentData['weather'][0]['description'] as String?) ?? condition,
    );
    final feelsLikeC = (currentData['main']['feels_like'] as num).toDouble();
    final tempMinC = (currentData['main']['temp_min'] as num).toDouble();
    final tempMaxC = (currentData['main']['temp_max'] as num).toDouble();
    final windKmh = (currentData['wind']['speed'] as num).toDouble() * 3.6;
    final windDegrees = (currentData['wind']['deg'] as num?)?.toInt() ?? 0;
    final humidity = (currentData['main']['humidity'] as num).toInt();
    final pressureHpa = (currentData['main']['pressure'] as num).toInt();
    final visibilityKm =
        ((currentData['visibility'] as num?)?.toDouble() ?? 0) / 1000;

    final List<dynamic> forecastList = forecastData['list'] as List<dynamic>;

    int chanceOf(dynamic item) =>
        (((item['pop'] as num?)?.toDouble() ?? 0) * 100).round();

    // Real hourly forecast: the API gives one entry every 3 hours,
    // so the first 8 entries cover the next 24 hours.
    final List<HourlyForecast> hourly = forecastList.take(8).map((item) {
      final icon = item['weather'][0]['icon'] as String;
      return HourlyForecast(
        time: _cityTime(item['dt'] as int, timezoneOffset),
        tempC: (item['main']['temp'] as num).toDouble(),
        condition: item['weather'][0]['main'] as String,
        iconUrl: 'https://openweathermap.org/img/wn/$icon@2x.png',
        precipitationChance: chanceOf(item),
      );
    }).toList();

    // Daily forecast: group the 3-hour entries by the city's calendar day.
    // The free API covers 5 days, so we show at most 5 days.
    final dailyData = <String, List<dynamic>>{};
    for (var item in forecastList) {
      final date = _cityTime(item['dt'] as int, timezoneOffset);
      final day = DateFormat('yyyy-MM-dd').format(date);
      dailyData.putIfAbsent(day, () => []).add(item);
    }

    final List<WeatherForecast> forecasts = [];
    int dayCount = 0;
    for (var entry in dailyData.entries) {
      if (dayCount >= 5) break;

      final date = DateTime.parse(entry.key);
      final dayName = dayCount == 0
          ? 'Today'
          : dayCount == 1
              ? 'Tomorrow'
              : DateFormat('EEEE').format(date);

      double minTemp = (entry.value[0]['main']['temp_min'] as num).toDouble();
      double maxTemp = (entry.value[0]['main']['temp_max'] as num).toDouble();
      String dayCondition = entry.value[0]['weather'][0]['main'] as String;
      String icon = entry.value[0]['weather'][0]['icon'] as String;
      int maxChance = 0;

      for (var hour in entry.value) {
        final temp = (hour['main']['temp'] as num).toDouble();
        if (temp < minTemp) minTemp = temp;
        if (temp > maxTemp) maxTemp = temp;
        if (chanceOf(hour) > maxChance) maxChance = chanceOf(hour);

        // Use the midday condition/icon as the day's representative.
        final hourTime = _cityTime(hour['dt'] as int, timezoneOffset);
        if (hourTime.hour == 12) {
          dayCondition = hour['weather'][0]['main'] as String;
          icon = hour['weather'][0]['icon'] as String;
        }
      }

      forecasts.add(
        WeatherForecast(
          day: dayName,
          date: DateFormat('MMM d').format(date),
          highTempC: maxTemp,
          lowTempC: minTemp,
          condition: dayCondition,
          iconUrl: 'https://openweathermap.org/img/wn/$icon@2x.png',
          windKmh: (entry.value[0]['wind']['speed'] as num).toDouble() * 3.6,
          humidity: (entry.value[0]['main']['humidity'] as num).toInt(),
          precipitationChance: maxChance,
        ),
      );

      dayCount++;
    }

    return WeatherData(
      city: city,
      temperatureC: tempC,
      condition: condition,
      description: description,
      feelsLikeC: feelsLikeC,
      tempMinC: tempMinC,
      tempMaxC: tempMaxC,
      windKmh: windKmh,
      windDegrees: windDegrees,
      humidity: humidity,
      pressureHpa: pressureHpa,
      visibilityKm: visibilityKm,
      precipitationChance: hourly.isEmpty ? 0 : hourly.first.precipitationChance,
      localTime: _cityTime(nowSeconds, timezoneOffset),
      sunrise: sunriseSeconds == null
          ? null
          : _cityTime(sunriseSeconds, timezoneOffset),
      sunset: sunsetSeconds == null
          ? null
          : _cityTime(sunsetSeconds, timezoneOffset),
      isDayTime: isDayTime,
      hourlyData: hourly,
      forecastData: forecasts,
    );
  }
}
