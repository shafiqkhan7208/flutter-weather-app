// lib/city_search_page.dart
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'weather_service.dart';

/// One city suggestion shown while typing.
/// If [latitude]/[longitude] are null, the home screen searches by name.
/// If [useCurrentLocation] is true, the home screen uses GPS instead.
class CitySuggestion {
  final String name;
  final String region; // state / country line under the name
  final double? latitude;
  final double? longitude;
  final bool useCurrentLocation;

  const CitySuggestion({
    required this.name,
    this.region = '',
    this.latitude,
    this.longitude,
    this.useCurrentLocation = false,
  });
}

/// Full-screen live city search, like Google Weather:
/// suggestions appear while you type, with recent and popular
/// cities when the search box is empty.
class CitySearchPage extends StatefulWidget {
  const CitySearchPage({super.key});

  @override
  State<CitySearchPage> createState() => _CitySearchPageState();
}

class _CitySearchPageState extends State<CitySearchPage> {
  static const String _recentKey = 'recentCities';
  static const List<String> _popularCities = [
    'Karachi',
    'Lahore',
    'Islamabad',
    'Bahawalpur',
    'Faisalabad',
    'Multan',
    'Dubai',
    'London',
  ];

  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  int _requestNumber = 0;

  List<CitySuggestion> _suggestions = [];
  List<String> _recentCities = [];
  bool _isSearching = false;
  String _message = '';

  @override
  void initState() {
    super.initState();
    _loadRecent();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadRecent() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _recentCities = prefs.getStringList(_recentKey) ?? [];
    });
  }

  Future<void> _saveRecent(String city) async {
    final prefs = await SharedPreferences.getInstance();
    final recent = prefs.getStringList(_recentKey) ?? [];
    recent.remove(city);
    recent.insert(0, city);
    await prefs.setStringList(_recentKey, recent.take(5).toList());
  }

  void _onQueryChanged(String query) {
    _debounce?.cancel();
    final trimmed = query.trim();
    if (trimmed.length < 2) {
      setState(() {
        _suggestions = [];
        _isSearching = false;
        _message = '';
      });
      return;
    }
    // Wait a moment after typing stops, then search live.
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _searchCities(trimmed);
    });
  }

  Future<void> _searchCities(String query) async {
    final request = ++_requestNumber;
    setState(() {
      _isSearching = true;
      _message = '';
    });

    try {
      final uri = Uri.https('api.openweathermap.org', '/geo/1.0/direct', {
        'q': query,
        'limit': '6',
        'appid': WeatherService.apiKey,
      });
      final response =
          await http.get(uri).timeout(const Duration(seconds: 12));

      // A newer search already started; ignore this old result.
      if (!mounted || request != _requestNumber) return;

      if (response.statusCode != 200) {
        setState(() {
          _isSearching = false;
          _suggestions = [];
          _message = 'Search is not working right now. Please try again.';
        });
        return;
      }

      final List<dynamic> results = json.decode(response.body) as List<dynamic>;
      final suggestions = results.map((item) {
        final name = item['name'] as String? ?? '';
        final state = item['state'] as String?;
        final country = _countryName(item['country'] as String? ?? '');
        final region = [if (state != null && state.isNotEmpty) state, country]
            .join(', ');
        return CitySuggestion(
          name: name,
          region: region,
          latitude: (item['lat'] as num?)?.toDouble(),
          longitude: (item['lon'] as num?)?.toDouble(),
        );
      }).toList();

      setState(() {
        _isSearching = false;
        _suggestions = suggestions;
        _message = suggestions.isEmpty
            ? 'No city found for "$query". Check the spelling and try again.'
            : '';
      });
    } catch (_) {
      if (!mounted || request != _requestNumber) return;
      setState(() {
        _isSearching = false;
        _suggestions = [];
        _message = 'No internet connection. Please check and try again.';
      });
    }
  }

  String _countryName(String code) {
    const names = {
      'PK': 'Pakistan',
      'IN': 'India',
      'BD': 'Bangladesh',
      'AF': 'Afghanistan',
      'AE': 'UAE',
      'SA': 'Saudi Arabia',
      'GB': 'United Kingdom',
      'US': 'United States',
      'CA': 'Canada',
      'AU': 'Australia',
      'CN': 'China',
      'TR': 'Türkiye',
      'IR': 'Iran',
      'IQ': 'Iraq',
      'QA': 'Qatar',
      'KW': 'Kuwait',
      'OM': 'Oman',
      'MY': 'Malaysia',
      'ID': 'Indonesia',
      'DE': 'Germany',
      'FR': 'France',
      'IT': 'Italy',
      'ES': 'Spain',
      'JP': 'Japan',
      'KR': 'South Korea',
      'RU': 'Russia',
    };
    return names[code] ?? code;
  }

  Future<void> _choose(CitySuggestion suggestion) async {
    if (!suggestion.useCurrentLocation) {
      await _saveRecent(suggestion.name);
    }
    if (!mounted) return;
    Navigator.pop(context, suggestion);
  }

  @override
  Widget build(BuildContext context) {
    final query = _controller.text.trim();

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/bg_clear_night.webp',
              fit: BoxFit.cover,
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
          Positioned.fill(
            child: Container(color: Colors.black.withValues(alpha: 0.45)),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 16, 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.30),
                            ),
                          ),
                          child: TextField(
                            controller: _controller,
                            autofocus: true,
                            textInputAction: TextInputAction.search,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Search city...',
                              hintStyle: TextStyle(
                                color: Colors.white.withValues(alpha: 0.65),
                              ),
                              prefixIcon: const Icon(
                                Icons.search,
                                color: Colors.white,
                              ),
                              suffixIcon: _isSearching
                                  ? const Padding(
                                      padding: EdgeInsets.all(14),
                                      child: SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      ),
                                    )
                                  : query.isEmpty
                                      ? null
                                      : IconButton(
                                          icon: const Icon(
                                            Icons.close,
                                            color: Colors.white,
                                          ),
                                          onPressed: () {
                                            _controller.clear();
                                            _onQueryChanged('');
                                            setState(() {});
                                          },
                                        ),
                              border: InputBorder.none,
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onChanged: (value) {
                              setState(() {});
                              _onQueryChanged(value);
                            },
                            onSubmitted: (value) {
                              final city = value.trim();
                              if (city.isNotEmpty) {
                                _choose(CitySuggestion(name: city));
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: query.length < 2
                      ? _buildStartContent()
                      : _buildSuggestions(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStartContent() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      children: [
        _buildRow(
          icon: Icons.my_location,
          title: 'Use current location',
          subtitle: 'Weather where you are right now',
          onTap: () => _choose(
            const CitySuggestion(name: '', useCurrentLocation: true),
          ),
        ),
        if (_recentCities.isNotEmpty) ...[
          const SizedBox(height: 22),
          const Text(
            'RECENT SEARCHES',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _recentCities
                .map((city) => _buildChip(Icons.history, city))
                .toList(),
          ),
        ],
        const SizedBox(height: 22),
        const Text(
          'POPULAR CITIES',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _popularCities
              .map((city) => _buildChip(Icons.location_city, city))
              .toList(),
        ),
      ],
    );
  }

  Widget _buildSuggestions() {
    if (_message.isNotEmpty && _suggestions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text(
            _message,
            style: const TextStyle(color: Colors.white, fontSize: 16),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      itemCount: _suggestions.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final suggestion = _suggestions[index];
        return _buildRow(
          icon: Icons.location_on,
          title: suggestion.name,
          subtitle: suggestion.region,
          onTap: () => _choose(suggestion),
        );
      },
    );
  }

  Widget _buildRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white.withValues(alpha: 0.13),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13.5,
                        ),
                      ),
                  ],
                ),
              ),
              const Icon(Icons.north_west, color: Colors.white54, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChip(IconData icon, String city) {
    return Material(
      color: Colors.white.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => _choose(CitySuggestion(name: city)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 16),
              const SizedBox(width: 7),
              Text(
                city,
                style: const TextStyle(color: Colors.white, fontSize: 15),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
