// lib/homepage.dart
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_utils.dart';
import 'city_search_page.dart';
import 'settings_page.dart';
import 'weather_icon.dart';
import 'weather_model.dart';
import 'weather_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  WeatherData? _weatherData;
  bool _isLoading = true;
  String _errorMessage = '';
  String _lastCity = 'Bahawalpur';

  // Settings, loaded from the phone and applied to every number below.
  bool _isCelsius = true;
  bool _is24HourFormat = false;
  bool _windInMph = false;
  bool _flatDesign = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await _loadSettings();
    if (!mounted) return;
    await _loadWeatherData(_lastCity);
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _isCelsius = prefs.getBool(AppPrefs.isCelsius) ?? true;
      _is24HourFormat = prefs.getBool(AppPrefs.is24HourFormat) ?? false;
      _windInMph = prefs.getBool(AppPrefs.windInMph) ?? false;
      _flatDesign = prefs.getBool(AppPrefs.flatDesign) ?? true;
      _lastCity = prefs.getString(AppPrefs.lastCity) ?? 'Bahawalpur';
    });
  }

  // ---- Display formatting (this is where Settings take effect) ----

  String _formatTemp(double tempC) {
    final value = _isCelsius ? tempC : tempC * 9 / 5 + 32;
    return '${value.round()}°';
  }

  String get _tempUnit => _isCelsius ? 'C' : 'F';

  String _formatWind(double windKmh) {
    if (_windInMph) {
      return '${(windKmh * 0.621371).round()} mph';
    }
    return '${windKmh.round()} km/h';
  }

  String _formatVisibility(double visibilityKm) {
    if (_windInMph) {
      return '${(visibilityKm * 0.621371).toStringAsFixed(1)} mi';
    }
    return '${visibilityKm.toStringAsFixed(1)} km';
  }

  String _formatHour(DateTime time) {
    return DateFormat(_is24HourFormat ? 'HH:mm' : 'h a').format(time);
  }

  String _formatClock(DateTime time) {
    return DateFormat(_is24HourFormat ? 'HH:mm' : 'h:mm a').format(time);
  }

  String _windDirection(int degrees) {
    const directions = [
      'N', 'NNE', 'NE', 'ENE', 'E', 'ESE', 'SE', 'SSE',
      'S', 'SSW', 'SW', 'WSW', 'W', 'WNW', 'NW', 'NNW',
    ];
    final index = ((degrees + 11.25) / 22.5).floor() % 16;
    return directions[index];
  }

  /// Full-screen photo background that changes with the real condition.
  String _backgroundAsset(WeatherData weather) {
    switch (weather.condition.toLowerCase()) {
      case 'thunderstorm':
        return 'assets/images/bg_thunderstorm.webp';
      case 'rain':
      case 'drizzle':
        return 'assets/images/bg_rain.webp';
      case 'mist':
      case 'fog':
      case 'haze':
        return weather.isDayTime
            ? 'assets/images/bg_clear_day.webp'
            : 'assets/images/bg_clear_night.webp';
      case 'snow':
        return weather.isDayTime
            ? 'assets/images/bg_clear_day.webp'
            : 'assets/images/bg_clear_night.webp';
      default: // Clear, Clouds and anything else
        return weather.isDayTime
            ? 'assets/images/bg_clear_day.webp'
            : 'assets/images/bg_clear_night.webp';
    }
  }

  // ---- Loading weather ----

  Future<void> _loadWeatherData(String city) async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final weatherData = await WeatherService.getWeatherForCity(city);
      if (!mounted) return;
      final prefsBefore = await SharedPreferences.getInstance();
      final savedColony = prefsBefore.getString('lastColony') ?? '';
      final savedColonyCity = prefsBefore.getString('lastColonyCity') ?? '';
      if (!mounted) return;
      setState(() {
        _weatherData =
            (savedColony.isNotEmpty && savedColonyCity == weatherData.city)
                ? weatherData.copyWith(
                    city: savedColony,
                    area: weatherData.city,
                  )
                : weatherData;
        _isLoading = false;
        _lastCity = weatherData.city;
      });
      // Remember this city, so the app opens on it next time.
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppPrefs.lastCity, weatherData.city);
    } catch (e) {
      if (!mounted) return;
      final message = e.toString().replaceAll('Exception: ', '');
      setState(() {
        _isLoading = false;
        _errorMessage = message;
      });
      // If we already have weather on screen, keep showing it and
      // only tell the user the refresh failed.
      if (_weatherData != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    }
  }

  Future<void> _loadWeatherDataByLocation(
    double latitude,
    double longitude, {
    String? displayName,
  }) async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final weatherData = await WeatherService.getWeatherForLocation(
        latitude,
        longitude,
      );
      if (!mounted) return;
      final shownName =
          (displayName != null && displayName.isNotEmpty)
              ? displayName
              : weatherData.city;
      setState(() {
        _weatherData = weatherData.copyWith(city: shownName);
        _isLoading = false;
        _lastCity = shownName;
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppPrefs.lastCity, shownName);
    } catch (e) {
      if (!mounted) return;
      final message = e.toString().replaceAll('Exception: ', '');
      setState(() {
        _isLoading = false;
        _errorMessage = message;
      });
      if (_weatherData != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _getCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _showMessage('Location is turned off. Please turn it on and try again.');
      return;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _showMessage(
          'Location permission was denied, so your current city cannot be shown.',
        );
        return;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      _showMessage(
        'Location permission is blocked. Please allow it from the app settings.',
      );
      return;
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.best,
      );

      String? colonyName;
      String? cityName;
      try {
        final placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );
        // Look through every result for the colony / area name first,
        // because the first result often only has the city.
        for (final place in placemarks) {
          if (cityName == null &&
              place.locality != null &&
              place.locality!.isNotEmpty) {
            cityName = place.locality;
          }
          if (colonyName == null &&
              place.subLocality != null &&
              place.subLocality!.isNotEmpty) {
            colonyName = place.subLocality;
          }
        }
        // Fallbacks when the map has no colony name for this spot:
        // the road name, then the nearest named place.
        if (colonyName == null && placemarks.isNotEmpty) {
          final place = placemarks.first;
          if (place.thoroughfare != null &&
              place.thoroughfare!.isNotEmpty) {
            colonyName = place.thoroughfare;
          } else if (place.name != null &&
              place.name!.isNotEmpty &&
              place.name != place.locality) {
            colonyName = place.name;
          }
        }
      } catch (_) {
        // The weather can still load by coordinates without a place name.
      }

      await _loadWeatherDataByLocation(position.latitude, position.longitude);

      if (_weatherData != null) {
        final apiCity = _weatherData!.city;
        setState(() {
          if (colonyName != null &&
              colonyName.isNotEmpty &&
              colonyName != apiCity) {
            // Colony big, city small underneath. _lastCity stays the
            // city, so refresh and reopening still search correctly.
            _weatherData = _weatherData!.copyWith(
              city: colonyName,
              area: cityName ?? apiCity,
            );
            SharedPreferences.getInstance().then((prefs) {
              prefs.setString('lastColony', colonyName!);
              prefs.setString('lastColonyCity', apiCity);
            });
          } else if (cityName != null && cityName.isNotEmpty) {
            _weatherData = _weatherData!.copyWith(city: cityName);
          }
        });
      }
    } catch (_) {
      _showMessage('Could not get your current location. Please try again.');
    }
  }

  Future<void> _openSettings() async {
    await Navigator.push(
      context,
      _smoothRoute(const SettingsPage()),
    );
    // Apply any setting the user just changed.
    await _loadSettings();
  }

  // ---- UI ----

  Widget _background(String assetPath) {
    return Positioned.fill(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 700),
        child: Image.asset(
          assetPath,
          key: ValueKey(assetPath),
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (context, error, stackTrace) => Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF1A2980), Color(0xFF26D0CE)],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _darkOverlay() {
    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: 0.35),
              Colors.black.withValues(alpha: 0.05),
              Colors.black.withValues(alpha: 0.55),
            ],
            stops: const [0, 0.45, 1],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // First load in progress.
    if (_isLoading && _weatherData == null) {
      return Scaffold(
        body: Stack(
          children: [
            _background('assets/images/bg_clear_day.webp'),
            _darkOverlay(),
            const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
          ],
        ),
      );
    }

    // First load failed: show the reason and a Retry button,
    // instead of spinning forever.
    if (_weatherData == null) {
      return Scaffold(
        body: Stack(
          children: [
            _background('assets/images/bg_clear_day.webp'),
            _darkOverlay(),
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.cloud_off, color: Colors.white, size: 64),
                    const SizedBox(height: 20),
                    Text(
                      _errorMessage.isEmpty
                          ? 'Could not load the weather.'
                          : _errorMessage,
                      style: const TextStyle(color: Colors.white, fontSize: 17),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () => _loadWeatherData(_lastCity),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final weather = _weatherData!;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.location_on, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      weather.city,
                      style: const TextStyle(
                        fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      height: 1.1,
                        shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
                      ),
                      maxLines: 1,
                    ),
                  ),
                  if (weather.area.isNotEmpty)
                    Text(
                      weather.area,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Colors.white70,
                        height: 1.1,
                        shadows: [
                          Shadow(color: Colors.black54, blurRadius: 6)
                        ],
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white),
            tooltip: 'Search City',
            onPressed: _openSearch,
          ),
          IconButton(
            icon: const Icon(Icons.my_location, color: Colors.white),
            tooltip: 'Current Location',
            onPressed: _getCurrentLocation,
          ),
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.white),
            tooltip: 'Settings',
            onPressed: _openSettings,
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1A2980), Color(0xFF26D0CE)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(Icons.cloud, size: 50, color: Colors.white),
                  SizedBox(height: 10),
                  Text(
                    'Weather App',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.settings),
              title: const Text('Settings'),
              onTap: () {
                Navigator.pop(context);
                _openSettings();
              },
            ),
            ListTile(
              leading: const Icon(Icons.info),
              title: const Text('About'),
              onTap: () {
                Navigator.pop(context);
                showAboutDialog(
                  context: context,
                  applicationName: 'Weather App',
                  applicationVersion: '1.0.0',
                  applicationLegalese: '© 2026 Muhammad Shafiq',
                );
              },
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          if (_flatDesign)
            Positioned.fill(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 700),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: _flatColors(weather),
                  ),
                ),
              ),
            )
          else ...[
            _background(_backgroundAsset(weather)),
            _darkOverlay(),
          ],
          SafeArea(
            child: RefreshIndicator(
              onRefresh: () => _loadWeatherData(_lastCity),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(20, 52, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${DateFormat('EEEE, MMM d').format(weather.localTime)}  •  ${_formatClock(weather.localTime)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        shadows: [
                          Shadow(color: Colors.black54, blurRadius: 6)
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _FadeSlideIn(
                      key: ValueKey('hero-${weather.city}'),
                      delayMs: 0,
                      child: _flatDesign
                          ? _buildFlatHero(weather)
                          : _buildGlassCard(weather),
                    ),
                    const SizedBox(height: 16),
                    _FadeSlideIn(
                      key: ValueKey('panel-${weather.city}'),
                      delayMs: 90,
                      child: _buildBottomPanel(weather),
                    ),
                    const SizedBox(height: 16),
                    _FadeSlideIn(
                      key: ValueKey('chart-${weather.city}'),
                      delayMs: 180,
                      child: _buildTemperatureChart(weather),
                    ),
                    const SizedBox(height: 16),
                    _FadeSlideIn(
                      key: ValueKey('rain-${weather.city}'),
                      delayMs: 260,
                      child: _buildRainChance(weather),
                    ),
                    const SizedBox(height: 16),
                    _FadeSlideIn(
                      key: ValueKey('daily-${weather.city}'),
                      delayMs: 340,
                      child: _buildDailyDetails(weather),
                    ),
                    const SizedBox(height: 16),
                    _FadeSlideIn(
                      key: ValueKey('sun-${weather.city}'),
                      delayMs: 420,
                      child: _buildSunCard(weather),
                    ),
                    const SizedBox(height: 16),
                    _FadeSlideIn(
                      key: ValueKey('details-${weather.city}'),
                      delayMs: 500,
                      child: _buildDetailsGrid(weather),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Live weather data by OpenWeatherMap',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white60, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The frosted-glass card in the middle, like the reference design.
  Widget _buildGlassCard(WeatherData weather) {
    final sunriseSunset = (weather.sunrise != null && weather.sunset != null)
        ? '${_formatClock(weather.sunrise!)} / ${_formatClock(weather.sunset!)}'
        : '—';

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.28),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
          ),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _AnimatedTemperature(
                    tempC: weather.temperatureC,
                    isCelsius: _isCelsius,
                    fontSize: 72,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Text(
                      _tempUnit,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 24,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            weather.description,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Feels like ${_formatTemp(weather.feelsLikeC)}$_tempUnit',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Min ${_formatTemp(weather.tempMinC)}  •  Max ${_formatTemp(weather.tempMaxC)}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  _FloatingIcon(
                    child: WeatherIcon(
                      condition: weather.condition,
                      isDay: weather.isDayTime,
                      size: 54,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Divider(color: Colors.white.withValues(alpha: 0.25)),
              const SizedBox(height: 14),
              Row(
                children: [
                  _buildDetail(
                    Icons.air,
                    'Wind',
                    '${_windDirection(weather.windDegrees)} ${_formatWind(weather.windKmh)}',
                  ),
                  _buildDetail(
                    Icons.water_drop,
                    'Humidity',
                    '${weather.humidity}%',
                  ),
                  _buildDetail(
                    Icons.speed,
                    'Pressure',
                    '${weather.pressureHpa} hPa',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _buildDetail(
                    Icons.visibility,
                    'Visibility',
                    _formatVisibility(weather.visibilityKm),
                  ),
                  _buildDetail(
                    Icons.umbrella,
                    'Rain chance',
                    '${weather.precipitationChance}%',
                  ),
                  _buildDetail(
                    Icons.wb_twilight,
                    'Sunrise / Sunset',
                    sunriseSunset,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetail(IconData icon, String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(height: 5),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  /// Dark translucent panel at the bottom: daily strip on top,
  /// hourly strip below it, like the reference design.
  Widget _buildBottomPanel(WeatherData weather) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.48),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 154,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: weather.forecastData.length,
              itemBuilder: (context, index) {
                final forecast = weather.forecastData[index];
                final dayLabel = forecast.day.length > 3 &&
                        forecast.day != 'Today' &&
                        forecast.day != 'Tomorrow'
                    ? forecast.day.substring(0, 3)
                    : forecast.day;
                return _buildStripItem(
                  selected: index == 0,
                  topText: dayLabel,
                  subText: forecast.date,
                  condition: forecast.condition,
                  isDay: true,
                  bottomText:
                      '${_formatTemp(forecast.lowTempC)}  ${_formatTemp(forecast.highTempC)}',
                  chance: forecast.precipitationChance,
                );
              },
            ),
          ),
          Divider(color: Colors.white.withValues(alpha: 0.22), height: 12),
          SizedBox(
            height: 154,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: weather.hourlyData.length,
              itemBuilder: (context, index) {
                final hour = weather.hourlyData[index];
                return _buildStripItem(
                  selected: index == 0,
                  topText: index == 0 ? 'NOW' : _formatHour(hour.time),
                  subText: hour.condition,
                  condition: hour.condition,
                  isDay: hour.time.hour >= 6 && hour.time.hour < 18,
                  bottomText: _formatTemp(hour.tempC),
                  chance: hour.precipitationChance,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStripItem({
    required bool selected,
    required String topText,
    required String subText,
    required String condition,
    required bool isDay,
    required String bottomText,
    required int chance,
  }) {
    return Container(
      width: 62,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
      decoration: BoxDecoration(
        color: selected
            ? Colors.white.withValues(alpha: 0.18)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              topText,
              style: TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              subText,
              style: const TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ),
          const SizedBox(height: 3),
          WeatherIcon(condition: condition, isDay: isDay, size: 32),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              bottomText,
              maxLines: 1,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          // Always reserve this line, so the strip never overflows
          // when a rain chance appears.
          SizedBox(
            height: 15,
            child: chance > 0
                ? Text(
                    'Rain $chance%',
                    style: const TextStyle(
                      color: Colors.lightBlueAccent,
                      fontSize: 11,
                    ),
                  )
                : null,
          ),
        ],
      ),
    );
  }

  /// Solid colours for the flat design, changing with the condition,
  /// like the reference screens (blue sunny, purple storm, navy night).
  List<Color> _flatColors(WeatherData weather) {
    switch (weather.condition.toLowerCase()) {
      case 'thunderstorm':
        return const [Color(0xFF7B1FA2), Color(0xFF311B92)];
      case 'rain':
      case 'drizzle':
        return const [Color(0xFF5C6BC0), Color(0xFF283593)];
      case 'snow':
        return const [Color(0xFF4FC3F7), Color(0xFF0288D1)];
      case 'mist':
      case 'fog':
      case 'haze':
        return weather.isDayTime
            ? const [Color(0xFFFFAB91), Color(0xFF8D6E63)]
            : const [Color(0xFF37474F), Color(0xFF102027)];
      case 'clouds':
        return weather.isDayTime
            ? const [Color(0xFF26A69A), Color(0xFF00695C)]
            : const [Color(0xFF283593), Color(0xFF0D1442)];
      default: // Clear
        return weather.isDayTime
            ? const [Color(0xFF29B6F6), Color(0xFF0277BD)]
            : const [Color(0xFF1A237E), Color(0xFF0D1442)];
    }
  }

  /// Flat-design hero: big temperature, huge condition icon in the
  /// middle, condition and feels-like underneath.
  Widget _buildFlatHero(WeatherData weather) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AnimatedTemperature(
              tempC: weather.temperatureC,
              isCelsius: _isCelsius,
              fontSize: 92,
            ),
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                _tempUnit,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 28,
                  fontWeight: FontWeight.w300,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      weather.condition.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${_formatTemp(weather.tempMaxC)} / ${_formatTemp(weather.tempMinC)}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Center(
          child: _FloatingIcon(
            child: WeatherIcon(
              condition: weather.condition,
              isDay: weather.isDayTime,
              size: 196,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          weather.description,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 23,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 5),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Feels like ${_formatTemp(weather.feelsLikeC)}$_tempUnit  •  Humidity ${weather.humidity}%  •  Wind ${_formatWind(weather.windKmh)}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 14.5),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  /// Frosted card used for every section below the main panel.
  Widget _sectionCard({
    required IconData icon,
    required String title,
    required Widget child,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.32),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: Colors.white, size: 20),
                  const SizedBox(width: 9),
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              child,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTemperatureChart(WeatherData weather) {
    final temps = weather.hourlyData.map((h) => h.tempC).toList();
    return _sectionCard(
      icon: Icons.show_chart,
      title: 'Temperature — next 24 hours',
      child: SizedBox(
        height: 168,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 1100),
          curve: Curves.easeOutCubic,
          builder: (context, progress, child) {
            return CustomPaint(
              size: Size.infinite,
              painter: _TempChartPainter(
                progress: progress,
                tempsC: temps,
                tempLabels:
                weather.hourlyData.map((h) => _formatTemp(h.tempC)).toList(),
                timeLabels: weather.hourlyData
                    .map((h) => _formatHour(h.time))
                    .toList(),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildRainChance(WeatherData weather) {
    return _sectionCard(
      icon: Icons.umbrella,
      title: 'Chance of rain',
      child: SizedBox(
        height: 118,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: weather.hourlyData.map((hour) {
            final chance = hour.precipitationChance;
            return Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '$chance%',
                    style: const TextStyle(
                      color: Colors.lightBlueAccent,
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 8 + chance * 0.62),
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeOutCubic,
                    builder: (context, height, child) {
                      return Container(
                        width: 16,
                        height: height,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF4FC3F7), Color(0xFF1565C0)],
                      ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 7),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _formatHour(hour.time),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildDailyDetails(WeatherData weather) {
    double globalMin = weather.forecastData.first.lowTempC;
    double globalMax = weather.forecastData.first.highTempC;
    for (final day in weather.forecastData) {
      globalMin = math.min(globalMin, day.lowTempC);
      globalMax = math.max(globalMax, day.highTempC);
    }
    final range = math.max(globalMax - globalMin, 1.0);

    return _sectionCard(
      icon: Icons.calendar_month,
      title: '5-day forecast',
      child: Column(
        children: weather.forecastData.map((day) {
          final start = (day.lowTempC - globalMin) / range;
          final width = (day.highTempC - day.lowTempC) / range;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Column(
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 92,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            day.day,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            day.date,
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    WeatherIcon(condition: day.condition, isDay: true, size: 36),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            day.condition,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14.5,
                            ),
                          ),
                          if (day.precipitationChance > 0)
                            Text(
                              'Rain ${day.precipitationChance}%',
                              style: const TextStyle(
                                color: Colors.lightBlueAccent,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      '${_formatTemp(day.lowTempC)}  ${_formatTemp(day.highTempC)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, constraints) {
                    return Stack(
                      children: [
                        Container(
                          height: 6,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        Positioned(
                          left: constraints.maxWidth * start,
                          width: math.max(constraints.maxWidth * width, 14),
                          child: Container(
                            height: 6,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF4FC3F7), Color(0xFFFFB300)],
                              ),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSunCard(WeatherData weather) {
    final sunrise = weather.sunrise;
    final sunset = weather.sunset;
    double progress = 0;
    String dayLength = '';
    if (sunrise != null && sunset != null) {
      final total = sunset.difference(sunrise).inMinutes;
      final passed = weather.localTime.difference(sunrise).inMinutes;
      if (total > 0) {
        progress = (passed / total).clamp(0.0, 1.0);
        dayLength =
            'Day length ${total ~/ 60}h ${total % 60}m';
      }
    }

    return _sectionCard(
      icon: Icons.wb_twilight,
      title: 'Sunrise & sunset',
      child: Column(
        children: [
          SizedBox(
            height: 112,
            child: CustomPaint(
              size: Size.infinite,
              painter: _SunArcPainter(progress: progress),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Sunrise',
                    style: TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                  Text(
                    sunrise == null ? '—' : _formatClock(sunrise),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Text(
                dayLength,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Sunset',
                    style: TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                  Text(
                    sunset == null ? '—' : _formatClock(sunset),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsGrid(WeatherData weather) {
    final humidityNote = weather.humidity < 30
        ? 'Dry air'
        : weather.humidity <= 60
            ? 'Comfortable'
            : 'Humid air';
    final windNote = weather.windKmh < 10
        ? 'Calm breeze'
        : weather.windKmh < 25
            ? 'Light wind'
            : weather.windKmh < 45
                ? 'Strong wind'
                : 'Very strong wind';
    final visibilityNote = weather.visibilityKm >= 10
        ? 'Very clear'
        : weather.visibilityKm >= 5
            ? 'Fairly clear'
            : 'Hazy / poor';
    final pressureNote = weather.pressureHpa < 1000
        ? 'Low pressure'
        : weather.pressureHpa > 1025
            ? 'High pressure'
            : 'Normal pressure';

    final items = <(IconData, String, String, String)>[
      (
        Icons.thermostat,
        'Feels like',
        '${_formatTemp(weather.feelsLikeC)}$_tempUnit',
        weather.description,
      ),
      (Icons.water_drop, 'Humidity', '${weather.humidity}%', humidityNote),
      (
        Icons.air,
        'Wind',
        '${_windDirection(weather.windDegrees)} ${_formatWind(weather.windKmh)}',
        windNote,
      ),
      (
        Icons.speed,
        'Pressure',
        '${weather.pressureHpa} hPa',
        pressureNote,
      ),
      (
        Icons.visibility,
        'Visibility',
        _formatVisibility(weather.visibilityKm),
        visibilityNote,
      ),
      (
        Icons.umbrella,
        'Rain chance',
        '${weather.precipitationChance}%',
        'In the next hours',
      ),
    ];

    return _sectionCard(
      icon: Icons.info_outline,
      title: 'Weather details',
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.42,
        ),
        itemBuilder: (context, index) {
          final item = items[index];
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Icon(item.$1, color: Colors.white70, size: 17),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        item.$2,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12.5,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    item.$3,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  item.$4,
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openSearch() async {
    final result = await Navigator.push<CitySuggestion>(
      context,
      _smoothRoute<CitySuggestion>(const CitySearchPage()),
    );
    if (result == null || !mounted) return;

    if (result.useCurrentLocation) {
      await _getCurrentLocation();
    } else if (result.latitude != null && result.longitude != null) {
      await _loadWeatherDataByLocation(
        result.latitude!,
        result.longitude!,
        displayName: result.name,
      );
    } else if (result.name.isNotEmpty) {
      await _loadWeatherData(result.name);
    }
  }
}


/// Fade + gentle slide-up page transition.
PageRoute<T> _smoothRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 380),
    reverseTransitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.06),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Fades and slides its child in after a small delay,
/// so sections arrive one after another.
class _FadeSlideIn extends StatefulWidget {
  final Widget child;
  final int delayMs;

  const _FadeSlideIn({
    super.key,
    required this.child,
    required this.delayMs,
  });

  @override
  State<_FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<_FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    Future.delayed(Duration(milliseconds: widget.delayMs), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Opacity(
          opacity: _animation.value,
          child: Transform.translate(
            offset: Offset(0, 26 * (1 - _animation.value)),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Gentle up-down floating for the big hero icon.
class _FloatingIcon extends StatefulWidget {
  final Widget child;

  const _FloatingIcon({required this.child});

  @override
  State<_FloatingIcon> createState() => _FloatingIconState();
}

class _FloatingIconState extends State<_FloatingIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_controller.value);
        return Transform.translate(
          offset: Offset(0, -7 + 14 * t),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// Temperature that counts smoothly to its value.
class _AnimatedTemperature extends StatelessWidget {
  final double tempC;
  final bool isCelsius;
  final double fontSize;

  const _AnimatedTemperature({
    required this.tempC,
    required this.isCelsius,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    final target = isCelsius ? tempC : tempC * 9 / 5 + 32;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: target),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Text(
          '${value.round()}°',
          style: TextStyle(
            color: Colors.white,
            fontSize: fontSize,
            fontWeight: FontWeight.w300,
            height: 1,
          ),
        );
      },
    );
  }
}

/// Smooth temperature line chart for the next 24 hours.
class _TempChartPainter extends CustomPainter {
  final double progress;
  final List<double> tempsC;
  final List<String> tempLabels;
  final List<String> timeLabels;

  _TempChartPainter({
    this.progress = 1,
    required this.tempsC,
    required this.tempLabels,
    required this.timeLabels,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (tempsC.length < 2) return;
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progress, size.height));

    final minTemp = tempsC.reduce(math.min) - 2;
    final maxTemp = tempsC.reduce(math.max) + 2;
    final range = math.max(maxTemp - minTemp, 1.0);

    const topPad = 26.0;
    const bottomPad = 24.0;
    final chartHeight = size.height - topPad - bottomPad;
    final stepX = size.width / (tempsC.length - 1);

    final points = <Offset>[];
    for (int i = 0; i < tempsC.length; i++) {
      final x = i * stepX;
      final y = topPad + (1 - (tempsC[i] - minTemp) / range) * chartHeight;
      points.add(Offset(x, y));
    }

    // Smooth curve through the points.
    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 0; i < points.length - 1; i++) {
      final mid = Offset(
        (points[i].dx + points[i + 1].dx) / 2,
        (points[i].dy + points[i + 1].dy) / 2,
      );
      linePath.quadraticBezierTo(points[i].dx, points[i].dy, mid.dx, mid.dy);
    }
    linePath.lineTo(points.last.dx, points.last.dy);

    // Gradient fill under the curve.
    final fillPath = Path.from(linePath)
      ..lineTo(size.width, size.height - bottomPad)
      ..lineTo(0, size.height - bottomPad)
      ..close();
    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFFFFB300).withValues(alpha: 0.45),
            const Color(0xFFFFB300).withValues(alpha: 0.02),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      linePath,
      Paint()
        ..color = const Color(0xFFFFCA28)
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    for (int i = 0; i < points.length; i++) {
      canvas.drawCircle(points[i], 4.5, Paint()..color = Colors.white);
      canvas.drawCircle(
        points[i],
        3,
        Paint()..color = const Color(0xFFFF8F00),
      );
      _drawLabel(
        canvas,
        tempLabels[i],
        Offset(points[i].dx, points[i].dy - 22),
        const TextStyle(
          color: Colors.white,
          fontSize: 12.5,
          fontWeight: FontWeight.bold,
        ),
        size.width,
      );
      _drawLabel(
        canvas,
        timeLabels[i],
        Offset(points[i].dx, size.height - 18),
        const TextStyle(color: Colors.white70, fontSize: 11),
        size.width,
      );
    }
    canvas.restore();
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset center,
    TextStyle style,
    double maxWidth,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    var x = center.dx - painter.width / 2;
    x = x.clamp(0.0, math.max(maxWidth - painter.width, 0.0));
    painter.paint(canvas, Offset(x, center.dy));
  }

  @override
  bool shouldRepaint(_TempChartPainter oldDelegate) =>
      oldDelegate.tempsC != tempsC || oldDelegate.progress != progress;
}

/// Semicircle arc showing where the sun is between sunrise and sunset.
class _SunArcPainter extends CustomPainter {
  final double progress; // 0 at sunrise, 1 at sunset

  _SunArcPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 12);
    final radiusX = size.width / 2 - 14;
    final radiusY = size.height - 30;
    final rect = Rect.fromCenter(
      center: center,
      width: radiusX * 2,
      height: radiusY * 2,
    );

    // Horizon line
    canvas.drawLine(
      Offset(6, center.dy),
      Offset(size.width - 6, center.dy),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..strokeWidth = 1.5,
    );

    // Full arc (faint) and travelled arc (golden)
    canvas.drawArc(
      rect,
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.28)
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke,
    );
    canvas.drawArc(
      rect,
      math.pi,
      math.pi * progress,
      false,
      Paint()
        ..color = const Color(0xFFFFCA28)
        ..strokeWidth = 3.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    // Sun dot on the arc
    final angle = math.pi + math.pi * progress;
    final sunPos = Offset(
      center.dx + math.cos(angle) * radiusX,
      center.dy + math.sin(angle) * radiusY,
    );
    canvas.drawCircle(
      sunPos,
      13,
      Paint()..color = const Color(0xFFFFB300).withValues(alpha: 0.35),
    );
    canvas.drawCircle(sunPos, 8, Paint()..color = const Color(0xFFFFCA28));
    canvas.drawCircle(
      sunPos + const Offset(-2.5, -2.5),
      3,
      Paint()..color = Colors.white.withValues(alpha: 0.7),
    );
  }

  @override
  bool shouldRepaint(_SunArcPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
