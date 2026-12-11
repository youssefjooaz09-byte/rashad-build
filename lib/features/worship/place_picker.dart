import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../data/places.dart';
import '../../data/prayer_times.dart';
import '../../theme/maab_theme.dart';
import '../../theme/maab_widgets.dart';
import '../../theme/maab_states.dart';

/// يفتح اختيار المكان: دولة ثم محافظة ثم مدينة، أو بحث بالاسم، أو GPS.
Future<City?> pickPlace(BuildContext context) {
  return Navigator.of(context).push<City>(MaterialPageRoute(builder: (_) => const PlacePickerScreen()));
}

class PlacePickerScreen extends StatefulWidget {
  const PlacePickerScreen({super.key});
  @override
  State<PlacePickerScreen> createState() => _PlacePickerScreenState();
}

class _PlacePickerScreenState extends State<PlacePickerScreen> {
  final _repo = PlacesRepo.i;
  final _q = TextEditingController();
  PlaceCountry? _country;
  int? _admin;
  bool _loading = true;
  Timer? _debounce;
  String _query = '';
  bool _locating = false;
  String? _msg;

  @override
  void initState() {
    super.initState();
    _repo.load().then((_) {
      if (mounted) setState(() => _loading = false);
    }).catchError((Object e) {
      // لو ملف المدن ما اتفكّش، منسيب الشاشة معلّقة على سبينر للأبد.
      if (mounted) {
        setState(() {
          _loading = false;
          _msg = 'تعذّر تحميل قائمة المدن. اقفل الشاشة وافتحها تاني.';
        });
      }
    });
  }

  @override
  void dispose() {
    _q.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _gps() async {
    setState(() {
      _locating = true;
      _msg = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw 'خدمة الموقع مغلقة في الجهاز. فعّلها ثم أعد المحاولة.';
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        throw 'لم يُسمح للتطبيق بالوصول إلى الموقع. اختر مدينتك يدويًا أو فعّل الإذن من إعدادات الجهاز.';
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 25)),
      );
      await _repo.load();
      final near = _repo.nearest(pos.latitude, pos.longitude);
      if (near == null) throw 'تعذّر تحديد أقرب مدينة.';
      // الإحداثيات الدقيقة للحساب، والمنطقة الزمنية والاسم من أقرب مدينة.
      final city = City('موقعي (قرب ${near.name})', near.country.name, pos.latitude, pos.longitude, tz: near.tz, admin: near.adminName);
      if (mounted) Navigator.of(context).pop(city);
    } catch (e) {
      if (mounted) setState(() => _msg = e is String ? e : 'تعذّر تحديد موقعك. حاول مرة أخرى أو اختر المدينة يدويًا.');
    }
    if (mounted) setState(() => _locating = false);
  }

  void _choose(Place p) => Navigator.of(context).pop(p.toCity());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = MaabTheme.paletteOf(context);
    final searching = _query.trim().length >= 2;
    final title = _country == null ? 'اختر الدولة' : (_admin == null ? _country!.name : _country!.admins[_admin!]);
    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (searching) {
      final hits = _repo.search(_query);
      body = hits.isEmpty
          ? const Center(child: Text('لا نتائج'))
          : ListView(children: [
              for (final p in hits)
                ListTile(title: Text(p.name), subtitle: Text('${p.adminName} · ${p.country.name}'), onTap: () => _choose(p)),
            ]);
    } else if (_country == null) {
      body = ListView(children: [
        for (final c in _repo.countries)
          ListTile(
            title: Text(c.name),
            onTap: () => setState(() => _country = c),
          ),
      ]);
    } else if (_admin == null) {
      final c = _country!;
      body = ListView(children: [
        for (var i = 0; i < c.admins.length; i++)
          ListTile(
            title: Text(c.admins[i]),
            onTap: () => setState(() => _admin = i),
          ),
      ]);
    } else {
      final list = _country!.cities.where((p) => p.admin == _admin).toList();
      body = list.isEmpty
          ? const MaabStateView.empty(
              title: 'مفيش مدينة بالاسم ده',
              message: 'جرّب اسم تاني أو اختار دولة تانية.',
              icon: Symbols.location_off,
            )
          : ListView(children: [for (final p in list) ListTile(title: Text(p.name), onTap: () => _choose(p))]);
    }
    return PopScope(
      canPop: _country == null || searching,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        setState(() {
          if (_admin != null) {
            _admin = null;
          } else {
            _country = null;
          }
        });
      },
      child: Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: MaabSearchField(
                hint: 'ابحث عن مدينة بالاسم',
                controller: _q,
                onChanged: (v) {
                  // البحث في ٢٦ ألف مدينة مع كل حرف بيهنّج الشاشة؛ بنستنى
                  // ربع ثانية بعد آخر حرف.
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 250), () {
                    if (mounted) setState(() => _query = v);
                  });
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _locating ? null : _gps,
                  icon: _locating
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : Icon(Icons.my_location_rounded, color: p.goldInk),
                  label: Text(_locating ? 'جاري تحديد موقعك…' : 'تحديد موقعي تلقائيًا (GPS)'),
                ),
              ),
            ),
            if (_msg != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(_msg!, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.error)),
              ),
            const SizedBox(height: 4),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

