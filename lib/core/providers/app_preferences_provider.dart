import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CityPreset {
  const CityPreset({
    required this.name,
    required this.country,
    required this.latitude,
    required this.longitude,
  });

  final String name;
  final String country;
  final double latitude;
  final double longitude;
}

const List<CityPreset> kPopularCities = [
  CityPreset(name: 'Dhaka', country: 'Bangladesh', latitude: 23.8103, longitude: 90.4125),
  CityPreset(name: 'Chattogram', country: 'Bangladesh', latitude: 22.3569, longitude: 91.7832),
  CityPreset(name: 'Sylhet', country: 'Bangladesh', latitude: 24.8949, longitude: 91.8687),
  CityPreset(name: 'Rajshahi', country: 'Bangladesh', latitude: 24.3745, longitude: 88.6042),
  CityPreset(name: 'Khulna', country: 'Bangladesh', latitude: 22.8456, longitude: 89.5403),
  CityPreset(name: 'Rangpur', country: 'Bangladesh', latitude: 25.7439, longitude: 89.2752),
  CityPreset(name: 'Barishal', country: 'Bangladesh', latitude: 22.7010, longitude: 90.3535),
  CityPreset(name: 'Mymensingh', country: 'Bangladesh', latitude: 24.7471, longitude: 90.4203),
  CityPreset(name: 'Cumilla', country: 'Bangladesh', latitude: 23.4607, longitude: 91.1809),
  CityPreset(name: 'Sunamganj', country: 'Bangladesh', latitude: 25.0658, longitude: 91.3950),
  CityPreset(name: 'Makkah', country: 'Saudi Arabia', latitude: 21.4225, longitude: 39.8262),
  CityPreset(name: 'Madinah', country: 'Saudi Arabia', latitude: 24.4672, longitude: 39.6112),
  CityPreset(name: 'London', country: 'United Kingdom', latitude: 51.5072, longitude: -0.1276),
  CityPreset(name: 'New York', country: 'United States', latitude: 40.7128, longitude: -74.0060),
  CityPreset(name: 'Toronto', country: 'Canada', latitude: 43.6532, longitude: -79.3832),
  CityPreset(name: 'Kuala Lumpur', country: 'Malaysia', latitude: 3.1390, longitude: 101.6869),
];

class AppPreferences {
  const AppPreferences({
    this.calculationMethod = 'karachi',
    this.madhab = 'hanafi',
    this.adhanAlertEnabled = true,
    this.fajrAlarmEnabled = true,
    this.customCityName,
    this.customCityLat,
    this.customCityLng,
  });

  final String calculationMethod;
  final String madhab;
  final bool adhanAlertEnabled;
  final bool fajrAlarmEnabled;
  final String? customCityName;
  final double? customCityLat;
  final double? customCityLng;

  bool get hasCustomCity =>
      customCityName != null && customCityLat != null && customCityLng != null;

  AppPreferences copyWith({
    String? calculationMethod,
    String? madhab,
    bool? adhanAlertEnabled,
    bool? fajrAlarmEnabled,
    String? customCityName,
    double? customCityLat,
    double? customCityLng,
    bool clearCustomCity = false,
  }) {
    return AppPreferences(
      calculationMethod: calculationMethod ?? this.calculationMethod,
      madhab: madhab ?? this.madhab,
      adhanAlertEnabled: adhanAlertEnabled ?? this.adhanAlertEnabled,
      fajrAlarmEnabled: fajrAlarmEnabled ?? this.fajrAlarmEnabled,
      customCityName:
          clearCustomCity ? null : (customCityName ?? this.customCityName),
      customCityLat:
          clearCustomCity ? null : (customCityLat ?? this.customCityLat),
      customCityLng:
          clearCustomCity ? null : (customCityLng ?? this.customCityLng),
    );
  }
}

class AppPreferencesNotifier extends Notifier<AppPreferences> {
  static const _kMethod = 'pref_calc_method';
  static const _kMadhab = 'pref_madhab';
  static const _kAdhan = 'pref_adhan_enabled';
  static const _kAlarm = 'pref_alarm_enabled';
  static const _kCityName = 'pref_city_name';
  static const _kCityLat = 'pref_city_lat';
  static const _kCityLng = 'pref_city_lng';

  @override
  AppPreferences build() {
    _loadFromDisk();
    return const AppPreferences();
  }

  Future<void> _loadFromDisk() async {
    final prefs = await SharedPreferences.getInstance();
    if (!ref.mounted) return;
    state = AppPreferences(
      calculationMethod: prefs.getString(_kMethod) ?? 'karachi',
      madhab: prefs.getString(_kMadhab) ?? 'hanafi',
      adhanAlertEnabled: prefs.getBool(_kAdhan) ?? true,
      fajrAlarmEnabled: prefs.getBool(_kAlarm) ?? true,
      customCityName: prefs.getString(_kCityName),
      customCityLat: prefs.getDouble(_kCityLat),
      customCityLng: prefs.getDouble(_kCityLng),
    );
  }

  Future<void> setCalculationMethod(String method) async {
    state = state.copyWith(calculationMethod: method);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kMethod, method);
  }

  Future<void> setMadhab(String madhab) async {
    state = state.copyWith(madhab: madhab);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kMadhab, madhab);
  }

  Future<void> setAdhanAlertEnabled(bool value) async {
    state = state.copyWith(adhanAlertEnabled: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAdhan, value);
  }

  Future<void> setFajrAlarmEnabled(bool value) async {
    state = state.copyWith(fajrAlarmEnabled: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAlarm, value);
  }

  Future<void> setCustomCity(CityPreset? city) async {
    final prefs = await SharedPreferences.getInstance();
    if (city == null) {
      state = state.copyWith(clearCustomCity: true);
      await prefs.remove(_kCityName);
      await prefs.remove(_kCityLat);
      await prefs.remove(_kCityLng);
    } else {
      state = state.copyWith(
        customCityName: city.name,
        customCityLat: city.latitude,
        customCityLng: city.longitude,
      );
      await prefs.setString(_kCityName, city.name);
      await prefs.setDouble(_kCityLat, city.latitude);
      await prefs.setDouble(_kCityLng, city.longitude);
    }
  }
}

final appPreferencesProvider =
    NotifierProvider<AppPreferencesNotifier, AppPreferences>(
  AppPreferencesNotifier.new,
);
