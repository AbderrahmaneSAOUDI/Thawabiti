# ثوابتي | Thawabiti

مشروع تطبيق شخصي لنظام Android لحفظ البيانات محليًا والعمل دون اتصال مع مزامنة سحابية مجانية معتمدة (Firebase Spark فقط، دون بطاقة أو فوترة). المستودع خاص.

اكتمل توحيد المواصفة والتصميم في IMP-00. يعرض التطبيق ترحيبًا بالعربية افتراضيًا، ويمكن تبديل اللغة برمجيًا إلى الإنجليزية خلال الجلسة. لم تُنفذ شاشات إدارة الثوابت أو المزامنة.

**IMP-01 — COMPLETED** في 2026-12-22 بعد نجاح [فحوص القبول السبعة](docs/11_TESTING.md#imp-01) التي أجراها المالك للإصدار `1.27.44+1` على Redmi Note 8 Pro بنظام Android 11.

**[IMP-02 — COMPLETED](docs/11_TESTING.md#imp-02)**. اكتمل أساس المجال والزمن المنطقي. أكّد المالك نجاح فحوص واجهة الترحيب الأربعة على الهاتف للإصدار `1.27.49+1`، بما فيها إعادة الفتح دون اتصال.

**[IMP-03 — IMPLEMENTED — AWAITING VERIFICATION / OWNER ACCEPTANCE](docs/11_TESTING.md#imp-03)**. يفتح Android [قاعدة Drift/SQLite المحلية](docs/08_DATABASE.md#imp-03) قبل إظهار الترحيب. نجح التحقق بملفات اصطناعية على Fedora. نجحت 6 من 7 فحوص على Redmi Note 8 Pro. بقي التحقق دون اتصال وقبول المالك. تبقى M1 مفتوحة ولم تبدأ IMP-04.

يعمل التطبيق محليًا وتهيئة Firebase معطّلة افتراضيًا. نُقل إنشاء Firestore Standard وتسجيل Android وإعداد العميل إلى [IMP-08A](TODO/01_SETUP.md#imp-08a). يبقى Web للمعاينة الاصطناعية فقط.

يُحفظ `app/pubspec.lock` في Git. من داخل `app/` شغّل `flutter pub get --enforce-lockfile` ثم `flutter gen-l10n` و`dart run build_runner build` و`flutter test`. للتشغيل استخدم `flutter run -d DEVICE_ID` على الهاتف أو `flutter run -d chrome` للمعاينة. راجع [خريطة الشيفرة](docs/09_ARCHITECTURE.md) و[خريطة الاختبارات](docs/11_TESTING.md).

- [المواصفة الرسمية للثوابت اليومية 4.0.0](docs/03_DAILY_CONSTANTS.md)
- [التصميم التفصيلي الموحد 1.0.1](docs/17_DAILY_CONSTANTS_DETAILED_DESIGN.md)
- [متطلبات Liquid Glass واللغتين المعتمدة](docs/07_UI_DESIGN.md)
- [سياسة عدم الفوترة ونطاق المزامنة المعتمدان](docs/10_SYNC_AND_BACKUP.md)
- [خارطة التطوير 1.1.0](docs/12_ROADMAP.md)
- [قائمة مهام المشروع](TODO/00_BACKLOG.md)
