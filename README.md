# ثوابتي | Thawabiti

مشروع تطبيق شخصي لنظام Android لحفظ البيانات محليًا والعمل دون اتصال مع مزامنة سحابية مجانية معتمدة (Firebase Spark فقط، دون بطاقة أو فوترة). المستودع خاص.

اكتمل توحيد المواصفة والتصميم في IMP-00. يعرض التطبيق ترحيبًا بالعربية افتراضيًا، ويمكن تبديل اللغة برمجيًا إلى الإنجليزية خلال الجلسة. لم تُنفذ شاشات إدارة الثوابت أو المزامنة.

**IMP-01 — COMPLETED** في 2026-12-22 بعد نجاح [فحوص القبول السبعة](docs/11_TESTING.md#imp-01) التي أجراها المالك للإصدار `1.27.44+1` على Redmi Note 8 Pro بنظام Android 11.

**[IMP-02 — COMPLETED](docs/11_TESTING.md#imp-02)**. اكتمل أساس المجال والزمن المنطقي. أكّد المالك نجاح فحوص واجهة الترحيب الأربعة على الهاتف للإصدار `1.27.49+1`، بما فيها إعادة الفتح دون اتصال.

**IMP-03 — COMPLETED · M1 — COMPLETED**. اعتمد المالك التنفيذ و[نتائج الهاتف 6/7](docs/11_TESTING.md#imp-03) للإصدار `1.28.52+1`. أجّل [IMP03-D01](TODO/99_COMPLETED.md#imp03-d01) اختبار العمل الفعلي دون اتصال إلى [IMP-10](TODO/06_TESTING.md#imp-10). يبقى الاختبار إلزاميًا ومعلّقًا.

**IMP-04 — COMPLETED — OWNER ACCEPTED**. تتيح [الخدمة المحلية](docs/09_ARCHITECTURE.md#imp-04) إنشاء الثابت وتعديل تفاصيله وتفعيله وإدارة إصدار مستقبلي واحد. [التحقق من التصحيح والهوية في 1.28.57+1](docs/11_TESTING.md#imp04-closure). أُغلقت M2 بقرار المالك بعد قبول IMP-06.

**IMP-05 — COMPLETED — OWNER ACCEPTED** و**IMP05-R01 — VERIFIED — OWNER ACCEPTED** وفق [قرار المالك](TODO/99_COMPLETED.md#imp05-closure). اكتملت 7/14 مرحلة (50% بعدد المراحل)، بما فيها [IMP-06 وM2](TODO/99_COMPLETED.md#imp06-closure). اعتمد المالك AIM-01 ودفعة IMP-07 ثم IMP-08؛ التنفيذ جارٍ، والدفعات اللاحقة غير مفوضة.

يعمل التطبيق محليًا وتهيئة Firebase معطّلة افتراضيًا. نُقل إنشاء Firestore Standard وتسجيل Android وإعداد العميل إلى [IMP-08A](TODO/01_SETUP.md#imp-08a). يبقى Web للمعاينة الاصطناعية فقط.

يُحفظ `app/pubspec.lock` في Git. من داخل `app/` شغّل `flutter pub get --enforce-lockfile` ثم `flutter gen-l10n` و`dart run build_runner build` و`flutter test`. للتشغيل استخدم `flutter run -d DEVICE_ID` على الهاتف أو `flutter run -d chrome` للمعاينة. راجع [خريطة الشيفرة](docs/09_ARCHITECTURE.md) و[خريطة الاختبارات](docs/11_TESTING.md).

- [المواصفة الرسمية للثوابت اليومية 4.0.0](docs/03_DAILY_CONSTANTS.md)
- [التصميم التفصيلي الموحد 1.0.1](docs/17_DAILY_CONSTANTS_DETAILED_DESIGN.md)
- [متطلبات Liquid Glass واللغتين المعتمدة](docs/07_UI_DESIGN.md)
- [سياسة عدم الفوترة ونطاق المزامنة المعتمدان](docs/10_SYNC_AND_BACKUP.md)
- [خارطة التطوير 1.1.0](docs/12_ROADMAP.md)
- [قائمة مهام المشروع](TODO/00_BACKLOG.md)

تستخدم الالتزامات الجديدة صيغة [COMMIT-NUMBERING-01](.agents/rules/git-workflow.md#commit-message-format).
