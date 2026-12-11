import 'dart:typed_data';

import 'package:archive/archive.dart';

/// يفكّ ملف XZ مدمج في الأصول (ضغط أقوى من gzip لتصغير حجم التطبيق).
Uint8List unxz(List<int> bytes) => Uint8List.fromList(XZDecoder().decodeBytes(bytes));
