# IMP-03 — اختبارات التخزين

[الأوامر والأدلة](../docs/11_TESTING.md#imp-03) تشمل 6/7 فحوص هاتف للإصدار `1.28.52+1` في 2026-12-23. بيانات اختبار التكامل اصطناعية فقط.

- [x] إنشاء المخطط وفحص الأعمدة والقيود والفهرس والحذف التابع ونقطة الزمن.
- [x] تعطيل إتمام معاملة الإنشاء اصطناعيًا والتحقق من التراجع وإعادة المحاولة دون تغيير إصدار سابق.
- [x] اختبار حفظ القياسات الستة والحدود والأرقام الكبيرة عبر SQLite وJSON.
- [x] اختبار حفظ الحقائق وoutbox وترتيبها وتكرار الطلب والفشل في مراحل مختلفة.
- [x] إغلاق ملفات مؤقتة وإعادة فتحها والتحقق من استمرار العمليات والتعارضات ونقطة الزمن.
- [x] اختبار الفصل بين الانتظار والفشل والترحيب واستمرار اختبارات IMP-01 وIMP-02.
- [x] تثبيت Debug على Redmi Note 8 Pro دون مسح البيانات والتحقق من الإصدار والتشغيل البارد والترحيب العربي واتجاه RTL وإعادة الفتح.
- [x] تنفيذ [اختبار Android المعزول](../app/integration_test/storage_test.dart) وإثبات ديمومة البيانات الاصطناعية على الهاتف.
- [x] اعتمد المالك نتائج فحوص الهاتف الستة للإصدار `1.28.52+1` وأغلق IMP-03 وM1 وفق [IMP03-D01](99_COMPLETED.md#imp03-d01).

## IMP-04

- [x] [تثبيت التصحيح والهوية والتحقق من بقاء البيانات](../docs/11_TESTING.md#imp04-closure) على Redmi ومعاينة Web.

- [x] [اختبارات المجال والخدمة](../docs/11_TESTING.md#imp-04) للتفعيل والحد الآمن والتزامن وحماية التاريخ والتراجع عند الفشل.
- [x] نجاح بناء Android وWeb واختبارَي SQLite المعزولين على Redmi وإعادة الحزمة الأصلية والتحقق من ثبات قاعدة المستخدم.
- [x] [IMP04-R01](../docs/11_TESTING.md#imp04-r01) — تأكيد الإلغاء بعد تقدم الساعة واختبارات الهوية والسريان والتراجع وإعادة المحاولة.
- [ ] استكمال إثبات AC02 وAC10 مع الجدولة والتقييم في المراحل المأذونة لاحقًا.

## IMP-05

- [x] [اختبارات المجال والتخزين](../docs/11_TESTING.md#imp-05) لـ`ScheduleResolver` والتقويم المنطقي وفرصة الوقت وحماية اليوم والحصة الأسبوعية والمعاينة المستقبلية واتساق القراءة وعدم إنشاء بيانات مشتقة.
- [x] اختبارات التكامل المعزولة على Redmi Note 8 Pro (3/3) وبناء Android Debug وWeb Preview بالإصدار `1.28.58+1`.
- [x] [IMP05-R01](../docs/11_TESTING.md#imp05-r01) — فصل نكهة `integration` (`com.saoudi.thawabiti.integration`) عن `prod` (`com.saoudi.thawabiti`) وإضافة [run_android_integration.py](../scripts/run_android_integration.py) (مع فحص `WAL`/`SHM`/`JOURNAL`) واختباراته (18/18 Python) وفحص حزمتَي `1.28.59+1`.
- [x] تثبيت `app-prod-debug.apk` عبر `adb install -r` على Redmi Note 8 Pro وتشغيل `python3 scripts/run_android_integration.py -d 79ofdilbz995kbir` بنجاح **3/3** مع بقاء `com.saoudi.thawabiti` (`userId=10826`، `firstInstallTime`، الإصدار، وبصمة SQLite/WAL) دون أي تغيير.
- [x] [قبول المالك وإغلاق IMP-05 وIMP05-R01](99_COMPLETED.md#imp05-closure). تبقى AC02 وAC06 وAC09 جزئية وتبقى M2 مفتوحة.

## IMP-10

- [x] **COMPLETED — OWNER ACCEPTED** (`IMP03-D01`, 2026-12-25). اكتمل الاختبار الفعلي دون اتصال على `Redmi Note 8 Pro` (`com.saoudi.thawabiti` `1.30.142+1`، `Active default network: none`، فشل `ping 8.8.8.8` و`firestore.googleapis.com`): إعادة تفعيل `MVP - اختبار ثوابتي` وتسجيل `+1` وتصحيح إلى `1` (`Excused provisionally`) وتحديث العذر (`offline-excuse-test`) وبقاء `sync_outbox` (`17..20`) بعد إعادة تشغيل التطبيق (`4690 ms`) وبعد إعادة إقلاع الهاتف الكاملة (`UPTIME: 213.19s`، `4095 ms`) ثم المزامنة عند عودة الاتصال (`Sync completed.`، `Pending: 0`، `Conflicts: 0`، `rev=21`) وإعادة الأرشفة بتطابق كامل `SQLite ↔ Firestore` (`tombstones: 0`). راجع [الأدلة](../docs/11_TESTING.md#imp-10-final-offline-acceptance--imp03-d01-ac14-reboot--schema-1-decision-ac17--ac18-2026-12-25).
- [x] قبل المالك نهائيًا إغلاق `IMP-10` و`M6` و`MVP` (**`14/14` — `100%`**، [M6-MVP-closure](99_COMPLETED.md#m6-mvp-closure)) مع قرار المالك الرسمي بأن شرط ترحيل المخطط في `AC14` هو `N/A` ضمن `Schema 1` دون إلغاء اختبارات الترحيل عند اعتماد مخطط جديد مستقبلًا.

عند تنفيذ IMP-10، استخدم الإصدار النهائي الفعلي بعد التهيئة على هاتف Android في بيئة مستقلة وآمنة تسمح بإثبات غياب الاتصال الحقيقي دون تعطيل Wi-Fi أو Hotspot أو بيانات الهاتف أو المساس بالاتصال المشترك أو بيانات المستخدم. لا يكفي اختبار SQLite المعزول أو محاكاة الانقطاع.

وفق [AC14 وAC17](../docs/03_DAILY_CONSTANTS.md#شروط-قبول-mvp)، سجّل بيانات اصطناعية وصحّحها واقرأها دون اتصال. أغلق التطبيق وأعد فتحه وتحقق من بقاء الحقائق المصحّحة وعمليات Outbox المعلقة معًا دون تكرار أو ادعاء تأكيد سحابي. وثّق التاريخ والجهاز والنظام والإصدار والالتزام ودليل غياب الشبكة ونتائج الحفظ والقراءة ومقارنة الحقائق والعمليات قبل إعادة الفتح وبعدها دون كشف بيانات شخصية.

لا تُغلق IMP-10 قبل نجاح هذا الاختبار ما لم يصدر قرار جديد وصريح من المالك.

## IMP-06 — التحقق المقبول

- [x] نجح اختبار التسجيل والتقييم المعزول على Android عبر `scripts/run_android_integration.py` مع فحص حماية التطبيق الشخصي وملفاته قبل الاختبار وبعده؛ راجع [الأدلة وحدودها](../docs/11_TESTING.md#imp06-r01--verification-in-progress).
- [ ] استكمال فحوص القبول والمراجعة للمعايير [AC03/04/06/07/08](IMP06_ACCEPTANCE_MATRIX.md)، مع بقاء تصحيح التاريخ وواجهاته ضمن IMP-07.
- [x] قبل المالك IMP-07 وIMP-08 وأغلق M3 ضمن حدود الأدلة المذكورة أدناه؛ تبقى تغطية القبول غير المثبتة معلقة.

### تتبع M3 وAC11 — أدلة محلية جزئية

- [x] AIM-03: قبل المالك الواجهة المحلية وتكامل `IMP-09` على Android ضمن حدود الأدلة ([M4-M5-closure](99_COMPLETED.md#m4-m5-closure))؛ يبقى **`IMP03-D01 — PENDING — DEFERRED TO IMP-10`** دون تغيير.

في التحقق الحالي نجح `flutter analyze` و199 اختبار Flutter VM، ونجحت اختبارات الإحصاء الأربعة على Chrome. نجح بناء Web وAndroid debug بالإصدار 1.28.73+1؛ لم يظهر جهاز في `adb devices -l`. هذه الأدلة لا تمثل اختبارًا على الهاتف ولا قبولًا للمالك.

- [ ] استكمال التغطية الفعلية غير المثبتة بعد قبول M3: نجحت اختبارات Android المعزولة 4/4 وتحديث `1.28.74+1` الآمن والتشغيل البارد وفحص هوية التثبيت ولقطة البيانات وتهيئة التخزين ضمن [الأدلة وحدودها](../docs/11_TESTING.md#aim-01-a--android-build-evidence). لم تختبر هذه الفحوص جميع مسارات IMP-07/08 على واجهة الإنتاج، وقد قبل المالك M3 ضمن حدود الأدلة.

| القاعدة | الدليل القابل للتشغيل | الحد المتبقي |
|---|---|---|
| AC05/07: تصحيح قديم وأولوية الإنجاز والعذر | `lifecycle_test.dart`: archived history uses original criteria after years and reevaluates excuses؛ closed day accepts a correction while preserving its closure | التحقق الفعلي على Android وقبول المالك |
| AC09: حماية اليوم وتغيير الحالة | `lifecycle_test.dart`: pause preserves today؛ lifecycle at midnight changes eligibility | التحقق الفعلي وتكامل الحصة الجارية |
| AC11: العذر والإيقاف والأرشفة والإخفاق والتصحيح | `statistics_repository_test.dart`: AC11: excuse, pause and archive preserve streak; failure and correction recalculate | التحقق الفعلي وقبول المالك |
| AC11: فصل الوحدات والمعدل العام | `statistics_repository_test.dart`: changing from daily to weekly starts a separate streak؛ `statistics_test.dart`: overall rate weights constants equally؛ returning to an earlier unit starts a new streak segment؛ empty and neutral histories have no rate or streak | لا يثبت اختبار VM وحده تكامل Android |
| AC12: الحذف المحلي | `lifecycle_test.dart`: local cascade requires current remote marker and rolls back on failure | بروتوكول الحذف الموزع والاتصال مؤجل إلى IMP-08B؛ لا يُدّعى تحقق AC12 الشامل ضمن M3 |

## IMP06-R01

- [ ] استكمال تحقق الإصدار النهائي على Android وقبول المالك؛ لا يعتمد نجاح اختبارات VM وChrome بديلًا عن فحص الجهاز.

- [x] نجح تشغيل Android البارد لـ1.28.63+1 بعد موافقة المالك، وظهرت التحية بعد فتح التخزين دون خطأ ظاهر.
- [x] أكد المالك صحة أيقونة واسم المشغل؛ ظهرت التحية العربية، ويتحقق اختبار Widget من RTL. الشاشة الحالية لا تحتوي عناصر اتجاهية لفحص بصري أوسع.
- [x] قبل المالك IMP06-R01 وIMP-06 وأغلق M2 وفق [القرار](99_COMPLETED.md#imp06-closure).
