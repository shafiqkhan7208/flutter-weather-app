import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_utils.dart';

/// Every setting on this page is real: it is saved on the phone
/// immediately and the home screen uses it when you go back.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _isCelsius = true;
  bool _is24HourFormat = false;
  bool _windInMph = false;
  bool _flatDesign = true;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _isCelsius = prefs.getBool(AppPrefs.isCelsius) ?? true;
      _is24HourFormat = prefs.getBool(AppPrefs.is24HourFormat) ?? false;
      _windInMph = prefs.getBool(AppPrefs.windInMph) ?? false;
      _flatDesign = prefs.getBool(AppPrefs.flatDesign) ?? true;
      _loaded = true;
    });
  }

  Future<void> _saveBool(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SETTINGS'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                _buildChoiceSetting(
                  title: 'Temperature',
                  firstLabel: '°C',
                  secondLabel: '°F',
                  firstSelected: _isCelsius,
                  onChanged: (firstSelected) {
                    setState(() => _isCelsius = firstSelected);
                    _saveBool(AppPrefs.isCelsius, firstSelected);
                  },
                ),
                const Divider(),
                _buildChoiceSetting(
                  title: 'Time format',
                  firstLabel: '12-hour',
                  secondLabel: '24-hour',
                  firstSelected: !_is24HourFormat,
                  onChanged: (firstSelected) {
                    setState(() => _is24HourFormat = !firstSelected);
                    _saveBool(AppPrefs.is24HourFormat, !firstSelected);
                  },
                ),
                const Divider(),
                _buildChoiceSetting(
                  title: 'Wind speed',
                  firstLabel: 'km/h',
                  secondLabel: 'mph',
                  firstSelected: !_windInMph,
                  onChanged: (firstSelected) {
                    setState(() => _windInMph = !firstSelected);
                    _saveBool(AppPrefs.windInMph, !firstSelected);
                  },
                ),
                const Divider(),
                _buildChoiceSetting(
                  title: 'Design',
                  firstLabel: 'Flat colour',
                  secondLabel: 'Photo',
                  firstSelected: _flatDesign,
                  onChanged: (firstSelected) {
                    setState(() => _flatDesign = firstSelected);
                    _saveBool(AppPrefs.flatDesign, firstSelected);
                  },
                ),
                const Divider(),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Text(
                    'Settings are saved automatically and apply to the home screen right away.',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.refresh, color: Colors.red),
                  title: const Text(
                    'Reset App',
                    style: TextStyle(color: Colors.red),
                  ),
                  subtitle: const Text(
                    'Clear all settings and show the welcome screens again',
                  ),
                  onTap: _confirmReset,
                ),
              ],
            ),
    );
  }

  Widget _buildChoiceSetting({
    required String title,
    required String firstLabel,
    required String secondLabel,
    required bool firstSelected,
    required ValueChanged<bool> onChanged,
  }) {
    return ListTile(
      title: Text(title),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ChoiceChip(
            label: Text(firstLabel),
            selected: firstSelected,
            onSelected: (_) => onChanged(true),
          ),
          const SizedBox(width: 10),
          ChoiceChip(
            label: Text(secondLabel),
            selected: !firstSelected,
            onSelected: (_) => onChanged(false),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset App?'),
        content: const Text(
          'All settings and the saved city will be cleared, and the welcome screens will show again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await AppUtils.resetApp(context);
    }
  }
}
