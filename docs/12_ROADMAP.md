# خارطة طريق ثوابتي — IMP

**إصدار الوثيقة:** 1.3.0

**الحالة:** APPROVED — [خطة IMP-00](../TODO/99_COMPLETED.md#imp-00) مع [قرارات المالك IMP-01-FINAL](../TODO/99_COMPLETED.md#imp-01-final) و[قرار AIM-01](../TODO/99_COMPLETED.md#aim-01) و[قرار AIM-03](../TODO/99_COMPLETED.md#aim-03).

**تاريخ الاعتماد:** 2026-12-23
**جهة الاعتماد:** صاحب المشروع

[المواصفة 4.0.0](03_DAILY_CONSTANTS.md) و[التصميم التفصيلي](17_DAILY_CONSTANTS_DETAILED_DESIGN.md) مرجعان.

## حالة التنفيذ في 2026-12-23

- **IMP-00 — COMPLETED** وفق [سجل التوحيد](../TODO/99_COMPLETED.md#imp-00).
- **IMP-01 — COMPLETED** بعد [قبول المالك للإصدار 1.27.44+1](../TODO/99_COMPLETED.md#imp-01-closure) على الهاتف ونجاح الفحوص السبعة.
- **IMP-02 — COMPLETED**. اكتمل [أساس المجال والزمن](09_ARCHITECTURE.md#imp-02) وأكّد المالك [نجاح فحوص الهاتف الأربعة](11_TESTING.md#imp-02) للإصدار `1.27.49+1`. تغطية AC01/03/06/13 جزئية. لم يُعتمد اجتياز أي معيار من AC01–AC28.
- **IMP-03 — COMPLETED — OWNER ACCEPTED**. اعتمد المالك [التخزين المحلي](08_DATABASE.md#imp-03) و[نتيجة الهاتف 6/7](11_TESTING.md#imp-03). تبقى تغطية AC01 وAC03 وAC06 وAC13 وAC14 وAC17 جزئية.
- **Milestone M1 — COMPLETED**. اكتملت IMP-00 حتى IMP-03. سمح [IMP03-D01](../TODO/99_COMPLETED.md#imp03-d01) بالإغلاق مع بقاء [اختبار Android دون اتصال](../TODO/06_TESTING.md#imp-10) إلزاميًا في IMP-10.
- **IMP-04 — COMPLETED — OWNER ACCEPTED**. [إدارة الثوابت والمعايير](09_ARCHITECTURE.md#imp-04) وتغطية [AC02 وAC10 الجزئية](11_TESTING.md#imp-04). [سجل القبول](../TODO/99_COMPLETED.md#imp04-closure).
- **IMP-05 — COMPLETED — OWNER ACCEPTED** ([محرك الجدولة والأهلية](09_ARCHITECTURE.md#imp-05)). **`IMP05-R01 — VERIFIED — OWNER ACCEPTED`** ([سجل التحقق](11_TESTING.md#imp05-r01)) بعد عزل حزمة التكامل `com.saoudi.thawabiti.integration` وإثبات نجاح `3/3` وبقاء `com.saoudi.thawabiti` وبياناته دون تغيير على الهاتف الحقيقي. [قرار المالك](../TODO/99_COMPLETED.md#imp05-closure).
- **IMP-06 — COMPLETED — OWNER ACCEPTED** و**IMP06-R01 — VERIFIED — OWNER ACCEPTED** ([سجل القبول](../TODO/99_COMPLETED.md#imp06-closure)، [سجل الاختبار](11_TESTING.md#imp-06--imp06-r01-owner-acceptance--2026-12-23)). تبقى `AC03/04/06/07/08` جزئية.
- **Milestone M2 — COMPLETED — OWNER ACCEPTED** (IMP-04 وIMP-05 وIMP-06). **IMP-07 وIMP-08 وM3 — COMPLETED — OWNER ACCEPTED** وفق [القرار](../TODO/99_COMPLETED.md#m3-closure).
- **IMP-08A · IMP-08B · IMP-08C · AIM-03 · IMP-09 — COMPLETED — OWNER ACCEPTED** و**M4 (3/3) وM5 (1/1) — COMPLETED — OWNER ACCEPTED** ضمن حدود الأدلة المثبتة في [قرار الإغلاق](../TODO/99_COMPLETED.md#m4-m5-closure) و[سجل الاختبارات](11_TESTING.md#live-production-activation-bug-fixes--multi-device-criteria-integrity-2026-12-25) (`1.30.142+1` مثبّت على الهاتف؛ `AIM-03` ليست مرحلة إضافية).
- **التقدم الفعلي: `14/14` مرحلة (`100%`)**. **`IMP-10` (M6) و`MVP` — COMPLETED — OWNER ACCEPTED** ([M6-MVP-closure](../TODO/99_COMPLETED.md#m6-mvp-closure)). **`IMP03-D01` — CLOSED — VERIFIED & OWNER ACCEPTED** (`1.30.142+1` مثبّت على الهاتف؛ `AC14` شرط الترحيل `N/A` ضمن `Schema 1` بقرار المالك).

| Milestone | المكتملة | الإجمالي |
|---|---:|---:|
| M1 | 4 | 4 |
| M2 | 3 | 3 |
| M3 | 2 | 2 |
| M4 | 3 | 3 |
| M5 | 1 | 1 |
| M6 | 1 | 1 |

## مراحل التنفيذ

| المرحلة | الاعتماد السابق | المخرج والتحقق | Milestone |
|---|---|---|---|
| IMP-00 | — | تثبيت التوثيق والتتبع والقبول والتحقق العددي والروابط | M1 |
| IMP-01 | IMP-00 + إذن المالك | تثبيت الاعتماديات والترجمة واسم Android، مشروع Spark القائم وتهيئة Firebase Core الاختيارية المعطّلة افتراضيًا، تحليل واختبارات وبناء وقبول على الهاتف | M1 |
| IMP-02 | IMP-01 | المجال والزمن؛ أجزاء AC01/03/06/13 | M1 |
| IMP-03 | IMP-02 | الجداول التسعة والذرية وoutbox والمراجعات والأجيال؛ أجزاء AC03/14/17 | M1 |
| IMP-04 | IMP-03 | إدارة الثوابت والمعايير؛ AC02/10 | M2 |
| IMP-05 | IMP-04 | الجدولة والأهلية؛ AC02/06/09 | M2 |
| IMP-06 | IMP-05 | التسجيل والتقييم والحصص؛ AC03/04/06/07/08 | M2 |
| IMP-07 | IMP-06 | دورة الحياة والتصحيح والحذف المحلي وتصميم الموزع؛ AC05/07/09/12 جزئيًا | M3 |
| IMP-08 | IMP-07 | الإحصاءات والسلاسل؛ AC11 | M3 |
| IMP-08A | IMP-08 + أساس IMP-01 | إعادة التحقق من الملكية وSpark وغياب الفوترة، إنشاء قاعدة Firestore المجانية الوحيدة والتحقق من Standard، تسجيل Android وإعداده وربطه واختبار التهيئة، المصادقة والأمان وفق AC16/27 | M4 |
| IMP-08B | IMP-08A + outbox IMP-03 | TRSP والتعارض والحذف الموزع والوقت والتنظيف؛ AC12/17–23/26/28 | M4 |
| IMP-08C | IMP-08B | النسخ المشفرة والاستعادة والأجيال؛ AC24/25/26/28 | M4 |
| IMP-09 | IMP-08A للواجهة المحلية؛ IMP-08C للتكامل السحابي والاكتمال | حزم عمل محلية مبكرة ثم تكامل سحابي؛ الشاشات واللغتان وLiquid Glass؛ AC15 وwidget/manual | M5 |
| IMP-10 | IMP-09 | القبول الشامل AC01–28 وAndroid الحقيقي وWeb الاصطناعي | M6 |

| المسؤولية | مرحلة التأسيس | مرحلة الاكتمال |
|---|---|---|
| SyncOutbox | IMP-03 | IMP-08B |
| الحماية الزمنية | IMP-02 | IMP-08B |
| الحذف المحلي | IMP-07 | IMP-07 |
| الحذف الموزع | IMP-07 | IMP-08B |
| مشروع Firebase وfirebase_core | IMP-01 | IMP-08A |
| قاعدة Firestore وربط تطبيق Android | IMP-08A | IMP-08A |
| حل التعارض | IMP-03 | IMP-08B |
| أجيال البيانات | IMP-03 | IMP-08C |
| النسخ الاحتياطي | IMP-08C | IMP-08C |
| Localization | IMP-01 | IMP-09 |
| Liquid Glass | IMP-09 | IMP-10 |

## Definition of Done

تتطلب كل مرحلة إذنًا صريحًا منفردًا أو ضمن دفعة مسماة ونطاقًا محددًا ومخرجًا مطابقًا، واختبارات لما أصبح قابلًا للتنفيذ، وتحديث الوثائق وTODO والإصدار، والتحقق من Commit وPush. اقتصر IMP-00 على التوثيق. لا يثبت اختبار محلي صحة العمليات الموزعة. لا تكتمل نقطة إنجاز قبل جميع مراحلها. القبول على Redmi Note 8 Pro بنظام Android 11، وWeb اصطناعي وEmulator للأمان والمزامنة. توقف عند عائق أو تعارض أو فوترة.

يشترط IMP01-D03 لإغلاق IMP-01 تكرار [فحوص التأسيس الستة](11_TESTING.md#imp-01) على الحزمة المصحّحة والتحقق من الاسم في مشغّل الهاتف. يقتصر IMP01-D02 على ترتيب التنفيذ ويحفظ كامل نطاق السحابة وسياسة عدم الفوترة.

## AIM-01 — دفعات التنفيذ

اعتمد المالك AIM-01 وAIM-03 وفق [القرار](../TODO/99_COMPLETED.md#aim-03). أُغلقت جميع المراحل الأربع عشرة (**M1–M6**، بما فيها `IMP-10` و`IMP03-D01` و**MVP**) بقرار المالك الصريح في [M4-M5-closure](../TODO/99_COMPLETED.md#m4-m5-closure) و[M6-MVP-closure](../TODO/99_COMPLETED.md#m6-mvp-closure). حزم IMP-09 ليست مراحل جديدة ولا يتغير نطاق AC01–AC28.
