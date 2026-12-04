# أُنْس (Flutter)

تطبيق أوراد الطريقة السمانية الإمامية القريبية: تذكير بالأوراد في أوقاتها، عدّاد للأذكار المكررة،
مواقيت الصلاة والقبلة، التقويم الهجري، السبحة، وديوان «رشفات المدام».

## التشغيل
```
flutter pub get
flutter run            # على جوال أو محاكي
flutter build apk      # ملف أندرويد
flutter build ipa      # آيفون (يتطلب macOS وXcode)
flutter build web --no-web-resources-cdn   # نسخة ويب للتجربة
flutter test
```

## توقيع الإصدار
معرّف التطبيق `app.ons.ons`. يوقّع «Build APK» بالمفتاح الدائم إن وُجد سرّان في المستودع:
`ONS_KEYSTORE_BASE64` (ملف PKCS12 بترميز base64، واسم المفتاح فيه `ons`) و`ONS_KEYSTORE_PASSWORD`.
بدونهما يوقّع بمفتاح مؤقت. **لا تضع المفتاح ولا كلمة مروره في المستودع.** فقدانهما يمنع تحديث التطبيق المثبّت.

## البيانات
- `assets/data/awrad.min.json` نسخة مختصرة من `data/awrad.json` (في ملفات المشروع).
  `rs` في جزء النص = بداية ونهاية الجزء الذي يُكرَّر وحده.
- `assets/data/diwan.json` ديوان رشفات المدام (يُحدَّث من `data/diwan/diwan.json`).

## ما زال تقديرًا (قابل للضبط من الإعدادات)
فروق مواعيد الأوراد: بعد الصلاة 10 د، الغروب قبل المغرب 30 د، الإشراق بعد الشروق 15 د،
الضحى بعد الشروق 120 د، السحر أول الثلث الأخير من الليل. القيم الافتراضية في `lib/state/prefs.dart`.

## البنية
- `lib/data/models.dart` نموذج الأوراد
- `lib/state/` الإعدادات والتقدم (shared_preferences)
- `lib/services/` المواقيت (adhan) والهجري (hijri) والتنبيهات (flutter_local_notifications) والصوت (flutter_tts)
- `lib/screens/` الشاشات، `lib/ui/theme.dart` الألوان والزخارف
