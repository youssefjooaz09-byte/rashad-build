# توقيع نسخة النشر

مفتاح التوقيع **مش** جزء من الكود المصدري ولا بيتوزّع في أي zip.

- المتجر بيستخدم **Play App Signing**: مفتاح التوقيع النهائي عند جوجل، وإحنا بنرفع بمفتاح رفع (upload key).
- مفتاح الرفع و`android/key.properties` بيتحفظوا خارج المستودع (عند اللي بيبني)، وشكل الملف:

```
storePassword=...
keyPassword=...
keyAlias=upload
storeFile=/absolute/path/to/upload-keystore.jks
```

- لو `key.properties` مش موجود، ملف gradle بيرجع لمفتاح debug (وده يصلح للتجربة بس مش للنشر).
- بناء ملف المتجر: `flutter build appbundle --release` والناتج في
  `build/app/outputs/bundle/release/app-release.aab`.

> ملاحظة أمنية: المفتاح القديم `basair-release.jks` و`key.properties` كانوا بيتوزّعوا مع السورس قبل 1.8.4.
> لو اتشاركوا مع حد، لازم يتعمل مفتاح رفع جديد ويترفع لجوجل بدل القديم.
