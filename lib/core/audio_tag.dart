import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

/// مع just_audio_background لازم لكل مصدر صوت وسم MediaItem، وإلا يرمي استثناء.
AudioSource taggedUri(String url, String title, {String artist = 'رشاد'}) => AudioSource.uri(
      Uri.parse(url),
      tag: MediaItem(id: url, title: title, artist: artist, album: 'رشاد'),
    );

AudioSource taggedFile(String path, String title) => AudioSource.file(
      path,
      tag: MediaItem(id: path, title: title, artist: 'رشاد', album: 'رشاد'),
    );

/// صوت مضمّن في التطبيق (assets) بوسم MediaItem — مطلوب مع just_audio_background
/// زي أي مصدر تاني، وإلا setAudioSources بيرمي استثناء ومافيش صوت خالص.
AudioSource taggedAsset(String assetPath, String title, {String artist = 'رشاد'}) => AudioSource.asset(
      assetPath,
      tag: MediaItem(id: assetPath, title: title, artist: artist, album: 'رشاد'),
    );
