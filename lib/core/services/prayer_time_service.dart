import 'package:adhan/adhan.dart';
import 'package:geolocator/geolocator.dart';

enum FajrLocationSource { gps, customCity, mosque, defaultFallback }

enum FajrPhase { beforeFajr, duringFajr, afterFajr }

class FajrSchedule {
  const FajrSchedule({
    required this.fajrStart,
    required this.fajrEnd,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    required this.ishraq,
    required this.zawal,
    required this.sunsetForbidden,
    required this.tahajjud,
    required this.middleOfNight,
    required this.nextFajrStart,
    required this.latitude,
    required this.longitude,
    required this.locationSource,
    this.locationLabel,
  });

  final DateTime fajrStart;
  final DateTime fajrEnd; // Sunrise
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;

  // Special & Forbidden times
  final DateTime ishraq; // ~15 min after sunrise
  final DateTime zawal; // ~10 min before dhuhr (solar noon forbidden)
  final DateTime sunsetForbidden; // ~15 min before maghrib
  final DateTime tahajjud; // Last third of night
  final DateTime middleOfNight;

  /// Tomorrow's Fajr start time (local), used for countdown after Sunrise.
  final DateTime nextFajrStart;

  final double latitude;
  final double longitude;
  final FajrLocationSource locationSource;
  final String? locationLabel;

  FajrPhase phaseAt(DateTime now) {
    if (now.isBefore(fajrStart)) return FajrPhase.beforeFajr;
    if (now.isBefore(fajrEnd)) return FajrPhase.duringFajr;
    return FajrPhase.afterFajr;
  }

  /// Target duration for the live hero countdown.
  Duration countdownAt(DateTime now) {
    return switch (phaseAt(now)) {
      FajrPhase.beforeFajr => fajrStart.difference(now),
      FajrPhase.duringFajr => fajrEnd.difference(now),
      FajrPhase.afterFajr => nextFajrStart.difference(now),
    };
  }

  String countdownLabelAt(DateTime now) {
    return switch (phaseAt(now)) {
      FajrPhase.beforeFajr => 'Countdown to Fajr',
      FajrPhase.duringFajr => 'Fajr Time Ends In',
      FajrPhase.afterFajr => 'Next Fajr In',
    };
  }
}

class PrayerTimeService {
  const PrayerTimeService();

  static CalculationParameters resolveParameters({
    required String calculationMethod,
    required String madhab,
  }) {
    final method = switch (calculationMethod) {
      'muslimWorldLeague' => CalculationMethod.muslim_world_league,
      'northAmerica' => CalculationMethod.north_america,
      'ummAlQura' => CalculationMethod.umm_al_qura,
      'egyptian' => CalculationMethod.egyptian,
      _ => CalculationMethod.karachi,
    };

    final params = method.getParameters();
    params.madhab = madhab == 'shafi' ? Madhab.shafi : Madhab.hanafi;
    return params;
  }

  /// Computes today's complete prayer schedule (5 Farz + Forbidden + Special times)
  /// using custom city override, device GPS, or selected mosque coordinates.
  Future<FajrSchedule> getTodayFajrSchedule({
    String calculationMethod = 'karachi',
    String madhab = 'hanafi',
    String? customCityName,
    double? customCityLat,
    double? customCityLng,
    double? fallbackLatitude,
    double? fallbackLongitude,
    String? fallbackLabel,
  }) async {
    double lat = fallbackLatitude ?? 23.8103;
    double lng = fallbackLongitude ?? 90.4125;
    var source = (fallbackLatitude != null && fallbackLongitude != null)
        ? FajrLocationSource.mosque
        : FajrLocationSource.defaultFallback;
    String? label = fallbackLabel;

    if (customCityName != null &&
        customCityLat != null &&
        customCityLng != null) {
      lat = customCityLat;
      lng = customCityLng;
      source = FajrLocationSource.customCity;
      label = customCityName;
    } else {
      final position = await _tryGetDevicePosition();
      if (position != null) {
        lat = position.latitude;
        lng = position.longitude;
        source = FajrLocationSource.gps;
        label = 'GPS Location';
      }
    }

    final coordinates = Coordinates(lat, lng);
    final params = resolveParameters(
      calculationMethod: calculationMethod,
      madhab: madhab,
    );

    final now = DateTime.now();
    final todayTimes = PrayerTimes.today(coordinates, params);
    final sunnahTimes = SunnahTimes(todayTimes);
    final tomorrow = now.add(const Duration(days: 1));
    final tomorrowTimes = PrayerTimes(
      coordinates,
      DateComponents.from(tomorrow),
      params,
    );

    final fajr = todayTimes.fajr.toLocal();
    final sunrise = todayTimes.sunrise.toLocal();
    final dhuhr = todayTimes.dhuhr.toLocal();
    final asr = todayTimes.asr.toLocal();
    final maghrib = todayTimes.maghrib.toLocal();
    final isha = todayTimes.isha.toLocal();

    return FajrSchedule(
      fajrStart: fajr,
      fajrEnd: sunrise,
      dhuhr: dhuhr,
      asr: asr,
      maghrib: maghrib,
      isha: isha,
      ishraq: sunrise.add(const Duration(minutes: 15)),
      zawal: dhuhr.subtract(const Duration(minutes: 10)),
      sunsetForbidden: maghrib.subtract(const Duration(minutes: 15)),
      tahajjud: sunnahTimes.lastThirdOfTheNight.toLocal(),
      middleOfNight: sunnahTimes.middleOfTheNight.toLocal(),
      nextFajrStart: tomorrowTimes.fajr.toLocal(),
      latitude: lat,
      longitude: lng,
      locationSource: source,
      locationLabel: label,
    );
  }

  Future<Position?> _tryGetDevicePosition() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 8),
        ),
      );
    } catch (_) {
      try {
        return await Geolocator.getLastKnownPosition();
      } catch (_) {
        return null;
      }
    }
  }
}
