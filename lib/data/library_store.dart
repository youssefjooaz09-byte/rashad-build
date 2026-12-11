import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/quran/player.dart';

/// قوائم التشغيل وبيانات التنزيلات (للبحث فيها وعرضها بدون إنترنت).
/// كله محفوظ على الجهاز.
class LibraryStore extends ChangeNotifier {
  LibraryStore._();
  static final LibraryStore i = LibraryStore._();

  /// اسم القائمة -> مقاطعها.
  final Map<String, List<AudioItem>> playlists = {};

  /// المقاطع المنزّلة بالترتيب الذي نُزّلت به.
  final Map<String, AudioItem> downloads = {};
  bool _loaded = false;

  static Map<String, dynamic> _enc(AudioItem a) => {'id': a.id, 't': a.title, 's': a.subtitle, 'u': a.url};
  static AudioItem _dec(Map<String, dynamic> m) =>
      AudioItem(id: m['id'] as String, title: m['t'] as String, subtitle: m['s'] as String? ?? '', url: m['u'] as String);

  Future<void> load() async {
    if (_loaded) return;
    final p = await SharedPreferences.getInstance();
    try {
      final pl = jsonDecode(p.getString('playlists') ?? '{}') as Map<String, dynamic>;
      for (final e in pl.entries) {
        playlists[e.key] = [for (final x in e.value as List) _dec(x as Map<String, dynamic>)];
      }
      for (final x in jsonDecode(p.getString('dlMeta') ?? '[]') as List) {
        final a = _dec(x as Map<String, dynamic>);
        downloads[a.id] = a;
      }
    } catch (_) {}
    _loaded = true;
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('playlists', jsonEncode({for (final e in playlists.entries) e.key: e.value.map(_enc).toList()}));
    await p.setString('dlMeta', jsonEncode(downloads.values.map(_enc).toList()));
    notifyListeners();
  }

  Future<void> createPlaylist(String name) async {
    final n = name.trim();
    if (n.isEmpty || playlists.containsKey(n)) return;
    playlists[n] = [];
    await _save();
  }

  Future<void> deletePlaylist(String name) async {
    playlists.remove(name);
    await _save();
  }

  Future<void> addToPlaylist(String name, AudioItem it) async {
    final l = playlists[name];
    if (l == null || l.any((e) => e.id == it.id)) return;
    l.add(it);
    await _save();
  }

  Future<void> removeFromPlaylist(String name, String id) async {
    playlists[name]?.removeWhere((e) => e.id == id);
    await _save();
  }

  Future<void> rememberDownload(AudioItem it) async {
    await load();
    downloads[it.id] = it;
    await _save();
  }

  Future<void> forgetDownload(String id) async {
    downloads.remove(id);
    await _save();
  }
}
