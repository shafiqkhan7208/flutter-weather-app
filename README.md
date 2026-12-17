# Weather App

A real-time weather app built with **Flutter** and the **OpenWeatherMap API**. It shows current conditions, hourly and 5-day forecasts, and detailed weather insights in a smooth, animated interface with two switchable designs.

Built by **Muhammad Shafiq** — Flutter app developer and BS Software Engineering student at Islamia University Bahawalpur.

## Features

- **Real-time weather** — temperature, condition, feels-like, min/max, wind speed and direction, humidity, pressure, visibility, and rain chance, all from live API data
- **Live city search** — Google Weather-style search with suggestions as you type, showing each city's state and country, plus recent searches and popular cities
- **Current location** — GPS-based weather that shows your colony/area name with the city underneath
- **Hourly forecast** — the next 24 hours with real temperatures and rain chances
- **5-day forecast** — daily highs/lows, conditions, and temperature-range bars
- **Temperature graph** — an animated 24-hour line chart
- **Rain chance bars** — hour-by-hour precipitation probability
- **Sunrise & sunset card** — sun arc showing the sun's current position and total day length
- **Two designs** — a flat-colour design with a large condition icon, and a full-screen photo design with a frosted-glass card; switch anytime in Settings
- **Custom weather icons** — colourful sun, moon, cloud, rain, thunderstorm, snow, and fog icons drawn in code
- **City-local time** — searching another city shows that city's own time, sunrise, and sunset
- **Settings that save** — °C/°F, 12/24-hour time, and km/h/mph, remembered between launches
- **Smooth animations** — staggered card entrances, a floating weather icon, animated temperature counter, and a self-drawing graph
- **Onboarding** — shown only on first launch, with a Skip option
- **Error handling** — clear messages with a Retry button when there is no internet

## Tech Stack

- **Flutter / Dart**
- **OpenWeatherMap API** — current weather, 5-day/3-hour forecast, and geocoding for city search
- **http** — API requests
- **geolocator + geocoding** — GPS position and colony/area name lookup
- **shared_preferences** — saved settings, last city, and recent searches
- **intl** — date and time formatting

## Getting Started

### Prerequisites

- Flutter SDK installed
- A free API key from [OpenWeatherMap](https://openweathermap.org/api)

### Setup

1. Clone the repository:

   ```bash
   git clone <repository-url>
   cd weather_project
   ```

2. Install dependencies:

   ```bash
   flutter pub get
   ```

3. Add your OpenWeatherMap API key. Copy `lib/api_key.example.dart`, rename the copy to `lib/api_key.dart`, and paste your key between the quotes:

   ```dart
   const String openWeatherApiKey = 'PASTE_YOUR_API_KEY_HERE';
   ```

   > `lib/api_key.dart` is listed in `.gitignore`, so your real key is never uploaded to GitHub.

4. Run the app:

   ```bash
   flutter run
   ```

## Project Structure

```
lib/
├── main.dart              # App entry, onboarding check
├── homepage.dart          # Home screen, both designs, charts
├── city_search_page.dart  # Live city search with suggestions
├── weather_service.dart   # OpenWeatherMap API calls
├── api_key.example.dart   # API key format (copy to api_key.dart)
├── weather_model.dart     # Weather data models
├── weather_icon.dart      # Custom code-drawn weather icons
├── onboarding_page.dart   # First-launch onboarding
├── settings_page.dart     # Units, time format, design choice
└── app_utils.dart         # Shared settings and helpers
assets/
├── images/                # Condition background photos
└── icon/                  # App icon
```

## Author

**Muhammad Shafiq**
Flutter App Developer
📧 shafiqkhan7208@gmail.com
