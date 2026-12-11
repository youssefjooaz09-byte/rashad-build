import 'package:geolocator/geolocator.dart';

import 'places.dart';
import 'prayer_times.dart';

/// بيحدّد المدينة من موقع الجهاز — زي الموقع اللي بيجيب مدينة الزائر.
///
/// بيرجّع null بهدوء لو الخدمة مقفولة أو الإذن مرفوض: ساعتها التطبيق بيفضل
/// على آخر مدينة محفوظة، ومفيش أي رسالة خطأ على الرئيسية.
Future<City?> cityFromDevice() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      return null;
    }
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 20),
      ),
    );
    await PlacesRepo.i.load();
    final near = PlacesRepo.i.nearest(pos.latitude, pos.longitude);
    if (near == null) return null;
    return City(
      'موقعي (قرب ${near.name})',
      near.country.name,
      pos.latitude,
      pos.longitude,
      tz: near.tz,
      admin: near.adminName,
    );
  } catch (_) {
    return null;
  }
}
