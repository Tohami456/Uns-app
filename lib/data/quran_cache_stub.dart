import 'quran.dart';

/// بلا نظام ملفات (نسخة الويب): تبقى السور في الذاكرة فقط.
QuranCache platformQuranCache() => MemoryQuranCache();
