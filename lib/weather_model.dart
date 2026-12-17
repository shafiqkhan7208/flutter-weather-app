// lib/weather_model.dart

/// One slot of the real hourly forecast (comes from the API,
/// one entry every 3 hours).
class HourlyForecast {
  final DateTime time;
  final double tempC;
  final String condition;
  final String iconUrl;
  final int precipitationChance; // percent, 0-100

  const HourlyForecast({
    required this.time,
    required this.tempC,
    required this.condition,
    required this.iconUrl,
    required this.precipitationChance,
  });
}

/// One day of the daily forecast.
class WeatherForecast {
  final String day;
  final String date;
  final double highTempC;
  final double lowTempC;
  final String condition;
  final String iconUrl;
  final double windKmh;
  final int humidity;
  final int precipitationChance; // percent, 0-100

  const WeatherForecast({
    required this.day,
    required this.date,
    required this.highTempC,
    required this.lowTempC,
    required this.condition,
    required this.iconUrl,
    required this.windKmh,
    required this.humidity,
    required this.precipitationChance,
  });
}

/// Current weather plus hourly and daily forecast.
/// Temperatures are stored in Celsius and wind in km/h as numbers,
/// so the Settings page (°C/°F, km/h/mph) can convert them for display.
/// Times (localTime, sunrise, sunset, forecast hours) are already
/// converted to the searched city's own timezone.
class WeatherData {
  final String city;
  final String area; // colony / neighbourhood, may be empty
  final double temperatureC;
  final String condition;
  final String description;
  final double feelsLikeC;
  final double tempMinC;
  final double tempMaxC;
  final double windKmh;
  final int windDegrees;
  final int humidity;
  final int pressureHpa;
  final double visibilityKm;
  final int precipitationChance; // percent, 0-100
  final DateTime localTime;
  final DateTime? sunrise;
  final DateTime? sunset;
  final bool isDayTime;
  final List<HourlyForecast> hourlyData;
  final List<WeatherForecast> forecastData;

  const WeatherData({
    required this.city,
    this.area = '',
    required this.temperatureC,
    required this.condition,
    required this.description,
    required this.feelsLikeC,
    required this.tempMinC,
    required this.tempMaxC,
    required this.windKmh,
    required this.windDegrees,
    required this.humidity,
    required this.pressureHpa,
    required this.visibilityKm,
    required this.precipitationChance,
    required this.localTime,
    required this.sunrise,
    required this.sunset,
    required this.isDayTime,
    required this.hourlyData,
    required this.forecastData,
  });

  WeatherData copyWith({String? city, String? area}) {
    return WeatherData(
      city: city ?? this.city,
      area: area ?? this.area,
      temperatureC: temperatureC,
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
      precipitationChance: precipitationChance,
      localTime: localTime,
      sunrise: sunrise,
      sunset: sunset,
      isDayTime: isDayTime,
      hourlyData: hourlyData,
      forecastData: forecastData,
    );
  }
}
