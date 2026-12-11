/// بث مباشر للمسجد الحرام والمسجد النبوي من قنوات هيئة الإذاعة والتلفزيون
/// السعودية (قناة القرآن الكريم وقناة السنة النبوية).
///
/// الروابط دي اتأكدنا منها بطلب فعلي وقت الإصدار: كل واحد بيرجّع قائمة HLS
/// شغالة (‎#EXTM3U‎) وشرائح فيديو بترجع 200. المصدر خارجي، فلو وقف من عندهم
/// التطبيق بيقول للمستخدم كده بدل ما يفضل يلف.
class LiveStream {
  const LiveStream({
    required this.id,
    required this.title,
    required this.place,
    required this.channel,
    required this.url,
    required this.sourceName,
    required this.sourceUrl,
  });

  final String id;

  /// اسم المكان: المسجد الحرام / المسجد النبوي.
  final String title;

  /// مكة المكرمة / المدينة المنورة.
  final String place;

  /// القناة اللي بتنقل من المكان ده.
  final String channel;

  /// رابط البث (HLS).
  final String url;

  /// الجهة الناشرة.
  final String sourceName;
  final String sourceUrl;
}

const List<LiveStream> kLiveStreams = [
  LiveStream(
    id: 'haram',
    title: 'المسجد الحرام',
    place: 'مكة المكرمة',
    channel: 'قناة القرآن الكريم',
    url: 'https://cdn-globecast.akamaized.net/live/eds/saudi_quran/hls_roku/index.m3u8',
    sourceName: 'هيئة الإذاعة والتلفزيون السعودية',
    sourceUrl: 'https://saudiatv.sba.sa/',
  ),
  LiveStream(
    id: 'nabawi',
    title: 'المسجد النبوي',
    place: 'المدينة المنورة',
    channel: 'قناة السنة النبوية',
    url: 'https://cdn-globecast.akamaized.net/live/eds/saudi_sunnah/hls_roku/index.m3u8',
    sourceName: 'هيئة الإذاعة والتلفزيون السعودية',
    sourceUrl: 'https://saudiatv.sba.sa/',
  ),
];
