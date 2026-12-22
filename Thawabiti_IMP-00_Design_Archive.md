# Thawabiti — أرشيف التصميم قبل IMP-00

تاريخ التجميع: 2026-12-18. هذا ملف نقل للمحادثة، وليس مواصفة رسمية جديدة أو تفويضًا بالبرمجة. لا تغييرات على GitHub.

## حدود الاستخراج

النصوص الأصلية لبعض الرسائل السابقة غير متاحة في السياق المسترجع. لذلك لا يمكن الادعاء بأن هذا الملف نسخة حرفية كاملة لجميع القرارات. لم تُسترجع النصوص الفردية CSDR-01–14 وCSDD-01–12، ولا الصياغة النهائية المستقلة لكل قاعدة من القواعد الـ105. المتاح هو اعتماد المالك لهذه المجموعات، ومسودة الضبط النهائي والبرومبت، وملخصات التصميم السابقة. لا يجوز اعتبار الملخصات بديلًا عن النصوص المفقودة أو إغلاق IMP-00 قبل استرجاعها. الأرقام أدناه أهداف للمطابقة وليست إثباتًا لاكتمال النصوص.

## سجل الاعتماد

- DC-D01–DC-D15؛ TD-01–TD-20؛ IDR / TSR / PUSR.
- SDD-01–SDD-05؛ SDD-04-A–P؛ SDD-05-A–J.
- اختيار B — Offline-First + Cloud Sync.
- «أعتمد جميع القرارات CSDR-01 إلى CSDR-14. أكمل التصميم التفصيلي المبسط للمزامنة والنسخ الاحتياطي، ووحّد المواصفة 4.0.0 والتصميم SDD-01 إلى SDD-05 وخطة IMP المحدثة دون تعديل المستودع أو بدء البرمجة.»
- «أعتمد جميع القرارات CSDD-01 إلى CSDD-12. أكمل ضبط بروتوكول المزامنة والاستعادة وحدود الاحتفاظ بما يتوافق مع Firebase Spark، وثبّت التصميم النهائي للمواصفة 4.0.0 في مسودة المحادثة، وجهز البرومبت النهائي لتنفيذ IMP-00 في Antigravity دون تعديل المستودع أو بدء البرمجة.»
- اعتماد سياسة Zero-Cost & No-Billing وتسجيلها في GitHub قبل IMP-00.

القرارات التاريخية محفوظة لأغراض التتبع والتوثيق، لكن القواعد التي استُبدلت أثناء التبسيط لا تعود نافذة لمجرد أنها كانت معتمدة سابقًا.

## المواصفة 4.0.0 — بنية المسودة المتاحة

| المجموعة | المعرفات | العدد |
|---|---|---:|
| Project Scope | P01–P04 | 4 |
| Time | T01–T06 | 6 |
| Scheduling | S01–S06 | 6 |
| Measurement | M01–M08 | 8 |
| Recording | R01–R06 | 6 |
| Evaluation | E01–E06 | 6 |
| Weekly Quota | Q01–Q06 | 6 |
| Lifecycle | L01–L05 | 5 |
| Versioning | V01–V04 | 4 |
| Statistics | ST01–ST06 | 6 |
| Data | D01–D07 | 7 |
| Architecture | A01–A04 | 4 |
| User Experience | U01–U02 | 2 |
| Authentication | AUTH01–AUTH04 | 4 |
| Synchronization | SYNC01–SYNC16 | 16 |
| Backup | BK01–BK10 | 10 |
| Security | SEC01–SEC05 | 5 |
| الإجمالي | | 105 |

التعديلات: P مستخدم شخصي واحد مع عدة أجهزة وFirebase Spark؛ T حماية الإغلاق المشترك والتحقق الزمني؛ S وM وE وQ دون تغيير؛ R حفظ محلي ذري مع تسجيل عملية المزامنة؛ L الحذف النهائي الموزع وحماية المحذوفات؛ V حماية إصدارات المعايير من التعارض؛ ST إعادة الاشتقاق بعد المزامنة والاستعادة؛ D تسعة جداول وتخزين محلي وسحابي؛ A خدمات معزولة للمصادقة والمزامنة والنسخ؛ U Liquid Glass واللغتان وحالات المزامنة والاستعادة.

ترتيب المرجعية: Specification 4.0.0 ثم SDD-01–05 ثم IMP Implementation Plan ثم Historical Decisions. المواصفة الرسمية يجب أن تتضمن أثر القرارات الأحدث CSDR وCSDD. لا يجوز استخدامها لإلغاء هذه القرارات بسبب بقاء نص قديم فيها. إذا اكتشف Antigravity تعارضًا حقيقيًا لا يمكن حله بالقرارات المعتمدة، فعليه الإبلاغ عنه بدل اختراع قاعدة جديدة.

## ملخصات مسترجعة للتصميم السابق (ليست نصوصًا حرفية)

### SDD-01 — Domain Model

DailyConstant, CriteriaVersion, DailyRecord, DailyExcuse, LifecycleTransition, TimeCheckpoint. ثابت واحد له إصدار معايير واحد على الأقل وصفر أو أكثر من السجلات والأعذار والانتقالات؛ نقطة الزمن مستقلة. تخزن الحقائق وتشتق الاستحقاقات والحصص والحالات والتقدم والسلاسل والإحصاءات. Active/Paused/Archived؛ Pending/Completed/Missed/Excused؛ عدم الأهلية خارج الحالات. ستة قياسات Boolean, Count, Duration, Quantity, Time, Abstinence؛ ثلاثة أنماط Daily, SpecificDays, WeeklyQuota. نماذج المزامنة مستقلة عن المجال. لا جداول مستخدمين تجارية أو استحقاقات مولدة أو إحصاءات مخزنة أو سلة محلية.

### SDD-02 — Database Design

- SDD-02-A: ستة جداول مجال أصلية، تضاف إليها ثلاثة جداول تقنية وفق التصميم السحابي.
- SDD-02-B: المفاتيح والعلاقات.
- SDD-02-C: القياسات الصحيحة والتحويلات الدقيقة؛ الحد المقترح 2^53-1؛ لا REAL للقياسات.
- SDD-02-D: bitmask السبت bit0 إلى الجمعة bit6، 1–127.
- SDD-02-E: نقطة زمن singleton.
- SDD-02-F: المعاملات والحذف التابع.
- SDD-02-G: schema version 1 والتخزين المحلي الدائم.

| الجدول | الحقول المسترجعة |
|---|---|
| daily_constants | id UUID TEXT PK, name, description?, color_key?, icon_key?, activation_at, last_version_no, created_at, updated_at |
| criteria_versions | constant_id + version_no PK, measurement_type, comparison_type?, target_value?, target_minute?, unit?, recurrence_type, weekdays_mask?, weekly_quota?, effective_at, created_at, updated_at |
| daily_records | constant_id + logical_date PK, measurement_type, actual_value?, occurred_at?, violation_recorded?, abstinence_confirmed_at?, recorded_at, updated_at |
| daily_excuses | constant_id + logical_date PK, reason?, recorded_at, updated_at |
| lifecycle_transitions | constant_id + transition_no PK, target_state, occurred_at, reason? |
| time_checkpoint | id=1, accepted_through |

التاريخ YYYY-MM-DD؛ الزمن UTC milliseconds. UNIQUE(constant_id,effective_at)؛ فهرس lifecycle(constant_id,occurred_at,transition_no). FK ON DELETE CASCADE للأبناء الأربعة؛ checkpoint مستقل. الإصدار الأول 1، لا إعادة استعمال رقم ملغى، إصدار مستقبلي واحد قابل للتعديل والإلغاء. الحالة الأولية Active ضمنية. لا تخزين current lifecycle أو current criteria أو status أو progress. Boolean 0/1؛ غياب الصف ليس صفرًا؛ Duration ms؛ Quantity وحدة صحيحة ثابتة؛ Time دقيقة 0–1439؛ WeeklyQuota 1–7. يمكن اجتماع مخالفة Abstinence والتأكيد، والمخالفة تمنع النجاح. التحقق داخل المعاملة. قاعدة thawabiti.sqlite في مجلد Android دائم خاص؛ لا reset تلقائي عند فشل الترحيل. Web اصطناعي مؤقت. accepted_through يحتاج مطابقة دلالة حد الإغلاق مع T04 دون تغيير صامت.

### SDD-03 — Architecture & Business Logic

- A ThreeLayerPragmaticArchitecture: Flutter/Riverpod Presentation، Pure Dart Domain، Drift Repository Data؛ الاعتماد نحو المجال.
- B CentralizedLogicalTime: LogicalCalendar (logicalDate/dayStart/dayEnd/weekStart/weekEnd/isDayClosed/isWeekClosed/nextSafeBoundary)، TimeGuard، Clock قابل للاستبدال؛ حفظ الإغلاق قبل نشر النتائج.
- C VirtualScheduleResolution: ScheduleResolver (resolveCriteria/resolveLifecycle/resolveDay/resolveWeek/previewSchedule)، أهلية بداية اليوم أو التفعيل، حماية اليوم، فرصة Time، لا صفوف استحقاق.
- D PureDomainEvaluation: CompletionEvaluator، WeeklyQuotaEvaluator، StatisticsCalculator؛ أولوية الأهلية ثم الإنجاز ثم العذر ثم الإغلاق؛ التقدم منفصل؛ لا cache دائم.
- E UnifiedTransactionalService: DailyConstantsService: createConstant/updateDetails/updateActivation/scheduleCriteriaChange/cancelCriteriaChange/setDailyValue/adjustDailyValue/removeDailyRecord/setAbstinenceViolation/confirmAbstinence/saveExcuse/removeExcuse/pauseConstant/resumeConstant/archiveConstant/reactivateConstant/deleteConstant. إعادة قراءة وتحقق وحفظ ذري، نفس العمليات للتصحيح التاريخي. السريان وفق التكرار القديم، اليوم التالي أو السبت التالي.
- F SimpleRiverpodState: clockProvider/databaseProvider/repositoryProvider/dailyConstantsServiceProvider/temporalContextProvider/dailyConstantsControllerProvider/todayProvider/constantsProvider/historyProvider/statisticsProvider. إعادة الاشتقاق بعد النجاح؛ loading/ready/saving/error/empty.
- G MinimalFeatureFirstStructure: core/database, core/time, core/theme, core/navigation, features/daily_constants/domain/models, data, presentation/providers/pages/widgets, shared. الأسماء مقترحة لا إنشاء مسبق إلزامي.
- H PlatformSpecificRepository: Android Drift دائم، Web اصطناعي مؤقت، المجال والواجهة مشتركان. استبعاد الخادم القديم مستبدل بقرار المزامنة.

### SDD-04-A–P — User Experience

- A ArabicMaterialInterface: Material 3 أساس وظيفي، Android-first، offline؛ العربية الأصلية أصبحت العربية والإنجليزية، وعدم المصادقة القديم مستبدل بقرار السحابة.
- B FourPageNavigation: Today افتراضية، Constants، History، Statistics؛ Settings ثانوية؛ editor/details ثانويتان.
- C TodayFirstExperience: التاريخ المنطقي، Daily/SpecificDays منفصلة عن WeeklyQuota، الإنجاز المفتوح مؤقت، حماية اليوم عند pause/archive، تحذير الساعة والامتناع، ترتيب الإنشاء داخل الأقسام مقترح. الاسم والهدف والمقارنة والقيمة والحالة والتقدم المفيد فقط؛ قد تتجاوز النسبة 100% مع شريط محدود؛ فصل دورة الحياة عن الإنجاز.
- D MeasurementSpecificRecording: bottom sheet؛ Boolean نعم/لا/غياب؛ Count إجمالي أو +/-؛ Duration ساعات ودقائق دون فقد الدقة؛ Quantity تحويل دقيق؛ Time اختيار لحظة فعلية لا مستقبل ولا قبل التفعيل؛ Abstinence مخالفة وتأكيد بعد الإغلاق فقط؛ لا stopwatch؛ حفظ المدخل عند الفشل.
- E UnifiedConstantManagement: Active/Paused/Archived؛ تعديل التفاصيل في جميع الحالات؛ pause/resume/archive/reactivate؛ حذف المؤرشف فقط بتحذير وتأكيد؛ نموذج ديناميكي حسب القياس والتكرار؛ الغد افتراضي واليوم بتأكيد والمستقبل جائز؛ فصل الوصف عن المعايير؛ عرض الإصدار المستقبلي وتعديله/إلغاؤه قبل السريان؛ تعديل البداية قبل التفعيل؛ إظهار حماية اليوم.
- F HistoricalCorrectionExperience: اختيار التاريخ والثابت، المعيار الأصلي والقيمة أو الغياب والحالة وسبب عدم الأهلية؛ تصحيح وحذف سجل وعذر اختياري، عذر محفوظ مقابل فعال؛ لا bulk ولا مستقبل؛ المؤرشف المؤهل قابل للتصحيح؛ إعادة اشتقاق النتائج.
- G MinimalStatisticsDashboard: متوسط متساوٍ لمعدلات الثوابت ذات البيانات؛ مكتمل/فائت/معذور؛ السلسلة الحالية والأطول حسب الوحدة؛ لا بيانات مقابل 0%؛ أسبوع/شهر/الكل/مخصص؛ النطاق لا يعيد تعريف السلسلة؛ الحصة تنسب للجمعة؛ تضمين المؤرشف والمتوقف واستبعاد المحذوف؛ التقدم المفتوح منفصل.
- H ExplicitFeedbackAndSafety: loading/empty/saving/error؛ لا نجاح قبل الالتزام؛ حفظ المدخل عند الفشل؛ تحذير الساعة وتعليق المتأثر فقط؛ لا إعادة فتح؛ تأكيد الحذف؛ اللون مع النص والأيقونة؛ لا حالة خامسة.
- I MinimalSettingsAndVisualSystem: system/light/dark؛ UTC+1 والسبت للقراءة فقط؛ معلومات التخزين والإصدار؛ الإعدادات المحلية مستقلة؛ الألوان المقترحة سابقًا #16A34A و#2563EB و#D97706 و#DC2626 و#64748B؛ تُراعى القرارات J–P الأحدث.
- J LiquidGlassDesignLanguage: هوية مستلهمة من Apple Liquid Glass لا API أصلية ولا محاكاة حرفية؛ Material 3؛ floating glass bottom navigation، blur app bar، بطاقات وحوارات وbottom sheets زجاجية خفيفة، أزرار مستديرة وانتقالات سلسة وأيقونات متناسقة؛ Emerald Green؛ Noto Sans Arabic وNoto Sans؛ لا محرك انكسار معقد.
- K BilingualLocalization: ar/en فقط؛ جميع النصوص والأخطاء والرسائل؛ flutter_localizations وintl وgen_l10n وARB؛ لا ترجمة أسماء المستخدم ووصفه وأعذاره ووحداته.
- L BidirectionalLayout: RTL/LTR؛ Directionality وEdgeInsetsDirectional وAlignmentDirectional؛ الأيقونات الاتجاهية والنص المختلط والأرقام والوحدات؛ لا أثر على التقويم والمنطق.
- M PersistentLocalePreference: العربية افتراضيًا، تبديل فوري دون إعادة تشغيل، حفظ محلي مستقل عن جداول المجال.
- N ReusableGlassDesignSystem: BackdropFilter, ImageFilter.blur, ClipRRect, LinearGradient, CustomPainter عند الحاجة، ThemeExtension, AnimatedContainer؛ لا خدمات مدفوعة.
- O AdaptiveGlassPerformance: Full Glass, Reduced Glass, Solid؛ الأولوية للأداء على Redmi Note 8 Pro Android 11؛ طريقة الاختيار التلقائي/اليدوي غير محسومة في النص المسترجع.
- P BilingualVisualAcceptance: 12 تركيبة (لغتان × مظهران × 3 مستويات)، System منفصل، Android حقيقي، توسيع AC15.

### SDD-05-A–J — Implementation & Testing

A IncrementalDependencyBasedImplementation؛ B DocumentationBeforeImplementation؛ C DomainAndPersistenceFirst؛ D PragmaticTestingStrategy؛ E SpecificationAcceptanceGate؛ F ExistingTodoWorkflow؛ G VerifiedVersionedCommits؛ H RealAndroidAcceptance؛ I ExplicitDefinitionOfDone؛ J MilestoneBasedProgress. الخطة الأحدث 14 مرحلة و6 نقاط إنجاز بدل 11 و5. اختبارات unit/database/integration/widget/manual/acceptance دون نسبة تغطية اعتباطية. لا إعلان اكتمال دون تحقق وتوثيق وإصدار وCommit وPush. Android حقيقي وWeb اصطناعي.

## CSDR وCSDD — سجل الفجوات

CSDR-01، CSDR-02، CSDR-03، CSDR-04، CSDR-05، CSDR-06، CSDR-07، CSDR-08، CSDR-09، CSDR-10، CSDR-11، CSDR-12، CSDR-13، CSDR-14: معتمدة جماعيًا؛ النص الفردي غير مسترجع.

CSDD-01، CSDD-02، CSDD-03، CSDD-04، CSDD-05، CSDD-06، CSDD-07، CSDD-08، CSDD-09، CSDD-10، CSDD-11، CSDD-12: معتمدة جماعيًا؛ النص الفردي غير مسترجع. لا تُنسب تفاصيل لاحقة إلى معرف بعينه دون المصدر.

## الضبط النهائي للمزامنة والنسخ والاستعادة — النصوص التشغيلية المتاحة

### Firebase Spark

| المورد | الحصة المذكورة في المحادثة |
|---|---:|
| التخزين | 1 GiB |
| القراءات اليومية | 50,000 |
| الكتابات اليومية | 20,000 |
| الحذف اليومي | 20,000 |
| النقل الصادر شهريًا | 10 GiB |

Firebase Authentication وGoogle Sign-In وCloud Firestore Standard وFirebase Local Emulator Suite وFirestore Security Rules معتمدة. لا Cloud Functions ولا Cloud Storage ولا Managed Firestore Backups ولا Managed Restore ولا PITR ولا TTL ولا Analytics ولا Blaze. النسخ والتنظيف والاستعادة داخل التطبيق بعمليات Firestore العادية. المراجع: https://firebase.google.com/docs/firestore/quotas وhttps://firebase.google.com/pricing وhttps://firebase.google.com/docs/projects/billing/firebase-pricing-plans .

| الإعداد | القيمة المستهدفة |
|---|---:|
| ميزانية القراءات اليومية التقديرية | 30,000 |
| ميزانية الكتابات اليومية التقديرية | 10,000 |
| ميزانية الحذف اليومية التقديرية | 10,000 |
| حجم صفحة استقبال التغييرات | 100 مستند |
| دفعة تنظيف المستندات | حتى 100 مستند |
| حجم جزء النسخة الاحتياطية | حتى 256 KiB |
| تحذير مساحة التخزين | 60% |
| تعليق النسخ السحابية غير الضرورية | 80% |
| دورات المزامنة المتزامنة لكل جهاز | 1 |

هذه الميزانيات تقديرية على مستوى التطبيق، وليست عدادات رسمية دقيقة لاستهلاك مشروع Firebase بالكامل. قد تزيد القراءات الفعلية بسبب إعادة المحاولات والفهارس وقواعد الأمان والأجهزة الأخرى. يبقى Firebase Console المرجع لمراقبة الاستهلاك الفعلي.

### TRSP v1

Thawabiti Revision-Based Synchronization Protocol — TRSP v1. هذا اسم داخلي لتنظيم التصميم، وليس مكتبة خارجية أو خدمة إضافية.

| المبدأ | التنفيذ |
|---|---|
| Local-first | الحفظ في SQLite أولًا |
| Durable | العمليات المعلقة محفوظة دائمًا |
| Transactional | الحفظ الذري للبيانات والعملية |
| Idempotent | العملية نفسها لا تنفذ مرتين |
| Revision-based | ترتيب التعديلات بالمراجعات |
| Incremental | استقبال التغييرات الجديدة فقط |
| Conflict-aware | لا فقدان صامت للتعديلات |
| Generation-aware | منع العمليات السابقة للاستعادة |
| Resumable | استئناف العمليات بعد الانقطاع |

Flutter UI + Riverpod → Pure Dart Domain → SQLite/Drift (6 domain tables + 3 sync infrastructure tables) → TRSP v1 → Firebase Spark. لا توجد علاقة مباشرة بين واجهة المستخدم وFirestore، ولا توجد قاعدة بيانات ثالثة مسؤولة عن منطق الثوابت.

| المعرف | المسؤولية |
|---|---|
| owner_uid | هوية حسابك المعتمد |
| device_id | هوية تثبيت التطبيق |
| operation_id | هوية عملية المزامنة |
| local_sequence | ترتيب العمليات على الجهاز |
| entity_revision | مراجعة الكيان المشترك |
| cloud_revision | ترتيب التغييرات السحابية |
| base_revision | المراجعة التي استند إليها التعديل |
| data_generation | جيل البيانات المشتركة |
| last_pulled_revision | آخر تغيير طُبق محليًا |
| min_available_revision | أقدم مراجعة متاحة للاستقبال التدريجي |

لا يُستخدم updated_at لحسم التعارضات، ولا تعتمد أرقام المراجعات على توقيت الهاتف.

حالات العملية: Pending → Sending → Retry / Confirmed / Conflict. Confirmed تزال من outbox؛ Conflict حل المستخدم؛ Retry يعاد إرسالها. إذا أُغلق التطبيق أثناء حالة Sending، تُستعاد العملية عند التشغيل التالي ويُتحقق من قبولها سحابيًا قبل إعادة إرسالها. لا يعني الفشل المؤقت حذف العملية.

| الخطوة | العملية |
|---:|---|
| 1 | التحقق من الحساب والاتصال |
| 2 | قراءة حالة الجيل والمراجعة السحابية |
| 3 | التحقق من صلاحية مؤشر الاستقبال المحلي |
| 4 | استقبال التغييرات الجديدة |
| 5 | اكتشاف التعارضات مع العمليات المحلية |
| 6 | تطبيق التغييرات الآمنة ذريًا |
| 7 | إرسال العمليات المعلقة حسب اعتمادياتها |
| 8 | التحقق من التأكيدات السحابية |
| 9 | استقبال التغييرات المتبقية |
| 10 | تحديث المؤشرات وإعادة حساب النتائج |
| 11 | تحديث حالة المزامنة |

يجب الاحتفاظ بالقيمة المشتركة المعروفة والقيمة المحلية المعلقة عند وجود تعارض، حتى لا يؤدي الاستقبال إلى الكتابة فوق تعديل لم تتم مزامنته. يمكن استمرار إرسال العمليات المستقلة، بينما تتوقف العمليات التي تعتمد على تعارض غير محسوم.

تتحقق المعاملة السحابية من هوية الحساب والجيل الحالي، عدم تنفيذ operation_id سابقًا، عدم وجود علامة حذف تمنع العملية، توافق المراجعات واعتماديات العملية، صحة التعديل وفق الحالة المشتركة، وإمكانية تطبيق التغيير كوحدة ذرية محدودة الحجم. ثم تحفظ التغيير ومراجعته وتأكيد العملية ضمن المعاملة نفسها. معاملات Firestore تحتاج إلى الاتصال، وقد يعيد SDK تنفيذ دالة المعاملة عند حدوث تعديل متزامن؛ لذلك يجب ألا تحتوي دالة المعاملة على آثار جانبية محلية غير قابلة للتكرار.

إعادة المحاولة: 5 ثوانٍ، 15 ثانية، 30 ثانية، دقيقة، دقيقتان، ثم حتى 15 دقيقة. يضاف تفاوت زمني بسيط Jitter، وتتوقف المحاولات الدورية عند إغلاق التطبيق. أما أخطاء الصلاحيات والتعارض والبيانات غير الصالحة فلا تعالج بإعادة المحاولة اللانهائية. عند تجاوز حصة Firebase، تتوقف المحاولات العدوانية وتبقى البيانات محفوظة محليًا.

### التعارضات

| التعارض | السياسة |
|---|---|
| إنشاء ثابتين مستقلين | دمج |
| تسجيل يومين مختلفين | دمج |
| تعديل ثابتين مختلفين | دمج |
| القيم المتطابقة للسجل نفسه | توحيد |
| إجماليان مختلفان للسجل نفسه | اختيار صريح |
| عذر وإنجاز لليوم نفسه | حفظ الحقيقتين |
| تعديلان مختلفان للعذر نفسه | اختيار صريح |
| إزالة تسجيل مقابل تعديله | حل تعارض |
| تعديل الاسم مقابل تغيير المعايير | دمج إذا بقي صالحًا |
| إصدارا معايير متعارضان | منع الدمج غير الآمن |
| انتقالات دورة حياة متعارضة | إعادة التحقق والحل |
| حذف ثابت مقابل تعديل قديم | حماية الحذف |
| عملية تخص جيلًا سابقًا | منع إعادة الإرسال التلقائي |

مثال: سجل مشترك 5 صفحات، محلي 10، سحابي 15؛ الاحتفاظ بالمحلي أو السحابي أو إدخال إجمالي صحيح جديد، لا جمع تلقائي. بعد اختيار الحل، تُنشأ عملية جديدة تستند إلى أحدث مراجعة سحابية معروفة. إذا تغيرت البيانات مجددًا قبل اعتماد الحل، يعاد التحقق بدل فرض الاختيار على مراجعة أحدث دون علمك.

لا يسمح حل التعارض بتجاوز قواعد المجال الأصلية: لا تعديل رجعي لمعايير الثابت؛ لا اختلاق تاريخ تفعيل أو انتقال دورة حياة؛ لا إنشاء تسجيل قبل التفعيل؛ لا إعادة فتح يوم مغلق؛ لا تحويل تسجيل إجمالي إلى عملية جمع تلقائية؛ لا تغيير نوع قياس تاريخي بسبب وصول إصدار أحدث. تبقى إمكانية التصحيح التاريخي المشروعة متاحة كما اعتمدنا سابقًا.

### قاعدة البيانات النهائية

الجداول التسعة: daily_constants، criteria_versions، daily_records، daily_excuses، lifecycle_transitions، time_checkpoint، sync_outbox، sync_metadata، sync_tombstones. الجداول التقنية مستقلة عن الحذف التابع لبيانات المجال.

تُحفظ جميع الحقول التي اعتمدناها في CSDD-01، مع استكمال الحقول اللازمة للبروتوكول: sync_outbox: data_generation، اعتماديات العملية، بيانات التعارض؛ sync_metadata: الجيل الحالي، آخر مراجعة مستلمة، المراجعات المعروفة، القيم المرجعية اللازمة للتعارض؛ sync_tombstones: الجيل الذي وقع فيه الحذف، المراجعة، معرف العملية. يمكن تمثيل الاعتماديات وبيانات التعارض داخل محتوى العملية المنظم بدل إضافة جداول أخرى. لا نحتاج إلى جدول عاشر لمجرد تمثيل التعارضات أو هوية الجهاز.

Specification Version 4.0.0؛ Local Database Schema 1؛ Cloud Schema 1؛ Sync Protocol 1؛ Backup Format 1؛ Flutter App Version وفق قواعد المستودع. لا يجوز الخلط بين هذه الإصدارات أو رفعها جميعًا عند كل تعديل.

```text
Cloud Firestore
└── owners/
    └── {owner_uid}/
        ├── sync_state/
        │   └── current
        ├── generations/
        │   └── {generation_id}/
        │       ├── constants/
        │       ├── criteria_versions/
        │       ├── daily_records/
        │       ├── daily_excuses/
        │       ├── lifecycle_transitions/
        │       ├── time_checkpoint/
        │       ├── sync_operations/
        │       └── tombstones/
        └── backups/
            └── {backup_id}/
                └── chunks/
                    └── {chunk_id}
```

sync_state/current: active_generation، cloud_revision، min_available_revision، cloud_schema_version، sync_protocol_version، maintenance_state، updated_at. جميع الكتابات المعتادة يجب أن تستهدف الجيل النشط فقط. أما الكتابة إلى جيل قيد التجهيز فتكون محصورة في بروتوكول الاستعادة، ولا يصبح ذلك الجيل قابلًا للاستخدام المعتاد إلا بعد اعتماده. تُرفض عمليات الأجهزة القديمة التي تحاول الكتابة إلى جيل غير نشط.

### سياسة الاحتفاظ والتنظيف

| البيانات | سياسة الاحتفاظ |
|---|---|
| بيانات الثوابت الحية | دون حد زمني تلقائي |
| التسجيلات والأعذار | دون حد زمني تلقائي |
| إصدارات المعايير | جميع الإصدارات التاريخية اللازمة |
| انتقالات دورة الحياة | جميع الانتقالات اللازمة |
| العمليات المحلية المعلقة | حتى تأكيدها أو معالجتها صراحة |
| سجل العمليات السحابية | نافذة مستهدفة 90 يومًا |
| علامات حذف الثوابت | طوال عمر الجيل |
| علامات حذف التسجيلات والأعذار | حتى إمكان تنظيفها بأمان |
| النسخ الأسبوعية | آخر 4 نسخ مكتملة |
| النسخ اليدوية السحابية | آخر نسختين مكتملتين |
| نسخة الأمان قبل الاستعادة | نسخة واحدة على الأقل |
| النسخ غير المكتملة | تنظيف بعد 7 أيام إذا لم تكن قيد التنفيذ |
| الأجيال القديمة | تنظيف بعد نجاح الاستعادة والتحقق |

الأعداد والمدد الجديدة هنا إعدادات هندسية افتراضية لتحقيق CSDD-12، وليست متطلبات تاريخية سبق اعتمادها حرفيًا.

مدة 90 يومًا لا تعني حذف تأكيدات العمليات دون حماية. عند تنظيف السجل: يُحدد حد المراجعات الذي لم يعد متاحًا للاستقبال؛ يُنشر min_available_revision بصورة آمنة؛ تُنظف العمليات القديمة على دفعات؛ تُجبر الأجهزة التي تجاوزت النافذة على إعادة التهيئة؛ تُحفظ عملياتها المحلية غير المحسومة للمراجعة. لا يجوز إعادة تنفيذ عملية قديمة لمجرد أن مستند تأكيدها حُذف. إذا تعذر إثبات ما إذا كانت عملية قديمة قد نُفذت سابقًا، فلا تُرسل تلقائيًا باعتبارها عملية جديدة. تُقارن نتيجتها بالحالة الحالية وتُعالج بصورة صريحة عند الحاجة.

الجهاز القديم يحتاج إلى تحميل حالة مشتركة حديثة، مع حماية تعديلاته المحلية غير المتزامنة. لا نحذف بياناته المحلية تلقائيًا عند اكتشاف أنه قديم، ولا نعيد رفع قاعدة بياناته كاملة فوق البيانات السحابية. تُنفذ الصيانة أثناء تشغيل التطبيق وتوفر الإنترنت. لا نستخدم TTL المدفوعة أو Cloud Functions، ولا نضمن تنفيذ التنظيف في تاريخ معين إذا بقي التطبيق مغلقًا. يجب أن تكون عمليات التنظيف قابلة للاستئناف، وألا تحذف نسخة سليمة قبل اكتمال النسخة البديلة المطلوبة.

### النسخ الاحتياطي

| النوع | المصدر | الوجهة |
|---|---|---|
| Weekly Backup | الحالة المشتركة المؤكدة | Firestore |
| Manual Cloud Backup | الحالة المشتركة المؤكدة | Firestore |
| Pre-Restore Backup | الحالة المشتركة قبل الاستعادة | Firestore |
| Encrypted Local Export | الحالة المحلية | ملف خارجي مشفر |

يُستخدم الأسبوع المنطقي المعتمد في التطبيق، من السبت إلى الجمعة. عند أول تشغيل مناسب خلال الأسبوع، يحاول التطبيق إنشاء النسخة الأسبوعية إذا لم توجد نسخة مكتملة لذلك الأسبوع. بعد نجاح النسخة الخامسة، تصبح النسخة الأولى مؤهلة للتنظيف. تبقى أربع نسخ أسبوعية مكتملة. لا ننشئ نسخًا وهمية عن الأسابيع التي لم يكن التطبيق يعمل خلالها.

لكي تمثل النسخة الاحتياطية حالة صحيحة:
- تُستقبل التغييرات السحابية حتى مراجعة محددة.
- تُنشأ لقطة محلية متسقة للحقائق المؤكدة، دون خلط العمليات المعلقة معها.
- يُربط محتوى النسخة بالجيل والمراجعة المصدر.
- تُقسم البيانات إلى أجزاء.
- يُحسب فحص السلامة لكل جزء وللمحتوى الكامل.
- تُرفع الأجزاء ثم يُعتمد Manifest النهائي.
- لا تصبح النسخة قابلة للاستعادة قبل التحقق من اكتمالها.

إذا لم يستطع التطبيق إثبات أن اللقطة تمثل مراجعة مشتركة واحدة، فلا يعتمدها كنسخة سحابية سليمة.

الحالات: Preparing، Uploading، Verifying، Complete، Failed، Deleting. لا تظهر النسخة الناقصة في قائمة النسخ القابلة للاستعادة.

Manifest: backup_id، backup_type، backup_format_version، schema_version، specification_version، app_version، source_generation، source_revision، created_at، completed_at، chunk_count، total_bytes، checksum، status. تستخدم الأجزاء حجمًا محافظًا قدره 256 KiB، أقل بكثير من حد مستند Firestore البالغ 1 MiB، مع مراعاة الحقول الإضافية والفهارس.

### النسخة الخارجية المشفرة

هذه هي الحماية المستقلة فعليًا عن حساب Firebase. إذا فقدت الوصول إلى مشروع Firebase نفسه، يمكن استعادة البيانات من نسخة خارجية سليمة.

thawabiti-YYYY-MM-DD-HHmm.thawabiti

يتضمن الملف معلومات الإصدار ومعاملات التشفير والمحتوى المشفر وفحص السلامة. AES-256-GCM؛ Argon2id أو بديل موثوق بعد التحقق؛ Salt عشوائي؛ Nonce عشوائي وفريد لكل عملية تشفير؛ عبارة المرور يحددها المستخدم؛ Authenticated Encryption؛ حفظ المفتاح في الملف ممنوع. لا نطور خوارزمية تشفير خاصة بنا. يُحسم اختيار مكتبة Dart المجانية ومعاملات اشتقاق المفتاح بعد التحقق من توافقها وأدائها على Android أثناء IMP-08C. يتم الحفظ عبر منتقي الملفات في Android أو نقل الملف يدويًا إلى الهاتف أو الكمبيوتر أو Google Drive أو USB، دون الحاجة إلى Google Drive API. لا تُرفع الملفات المصدرة إلى GitHub، ولا تُحفظ عبارة المرور داخل النسخة.

### الاستعادة

Device Recovery: استعادة الحالة الحالية على هاتف جديد؛ Historical Restore: الرجوع إلى نسخة احتياطية سابقة؛ External Import: الاستعادة من ملف خارجي مشفر.

استعادة هاتف جديد:
1. تثبيت التطبيق وتسجيل الدخول.
2. قراءة الجيل النشط وإصدارات البيانات.
3. تحميل البيانات إلى قاعدة مؤقتة.
4. استقبال التغييرات اللاحقة حتى تصبح اللقطة متسقة.
5. التحقق من العلاقات والمعايير والتسجيلات.
6. اعتماد قاعدة SQLite المحلية.
7. إعادة اشتقاق النتائج وفتح شاشة اليوم.

لا تُعتبر القاعدة المحلية جاهزة إذا فشل التحميل في منتصف العملية. يمكن استئناف التحميل أو إعادة المحاولة دون إتلاف قاعدة محلية سليمة موجودة مسبقًا.

تتطلب الاستعادة التاريخية اتصالًا بالإنترنت ومصادقة صحيحة وتأكيدًا صريحًا. يُوقف قبول الكتابات السحابية العادية مؤقتًا أثناء المرحلة الحساسة من الاستعادة، باستخدام حالة صيانة مشتركة قابلة للاستئناف. تبقى العمليات المحلية محفوظة، لكن لا تُنقل تلقائيًا من الجيل السابق إلى الجيل الجديد.

نقطة نجاح الاستعادة السحابية هي تغيير active_generation ذريًا بعد اكتمال التحقق. قبل هذه النقطة، تبقى الحالة القديمة هي المرجع. بعدها، تصبح الحالة الجديدة هي المرجع، وتحتاج الأجهزة الأخرى إلى إعادة التهيئة. إذا انقطع الاتصال قبل اعتماد الجيل الجديد، لا تضيع الحالة السابقة. وإذا انقطع بعد الاعتماد، يكتشف الجهاز الجيل الجديد عند المزامنة التالية.

استعادة نسخة قديمة لا تعني إعادة الزمن إلى تاريخ النسخة. تبقى حدود الإغلاق المقبولة محفوظة، وتُعاد حساب النتائج وفق البيانات المستعادة والتقويم الحالي. لا يجوز أن تؤدي الاستعادة إلى فتح أيام سبق إغلاقها. أما البيانات التي كانت محذوفة وظهرت مجددًا نتيجة استعادة نسخة تاريخية كاملة، فذلك استرجاع صريح اختاره المستخدم، وليس إحياءً غير مقصود من جهاز قديم.

### الحماية الزمنية

UTC+01:00 ثابت؛ Gregorian؛ منتصف الليل؛ السبت–الجمعة؛ UTC milliseconds؛ الإغلاق غير قابل للتراجع تلقائيًا؛ التصحيح التاريخي مسموح وفق الأهلية؛ وقت المزامنة مستقل عن وقت حدوث الإنجاز.

يجب الفصل بين حد الإغلاق المحلي المعتمد وقراءة الساعة الحالية ووقت الخادم. عند الاتصال، يمكن استخدام مستند تحقق مؤقت يحتوي على serverTimestamp ثم قراءة القيمة المؤكدة من الخادم. لا يُستخدم توقيت مخزن مؤقتًا في Firestore باعتباره توقيتًا موثوقًا قبل التأكيد. إذا تجاوز حد الإغلاق المحلي الزمن السحابي المتحقق منه بصورة غير ممكنة، فلا يُنشر إلى الأجهزة الأخرى تلقائيًا.

يُقبل الحد المشترك الأحدث عندما يكون صالحًا ومتحققًا منه، مع منع إعادة فتح الفترات المغلقة. لا نختار أكبر قيمة زمنية عشوائيًا، ولا نعيد كتابة أوقات التسجيلات التاريخية لتوافق ساعة الخادم. تبقى هناك حدود لما يمكن اكتشافه دون اتصال. لا يستطيع التطبيق إثبات صحة ساعة هاتف ظل غير متصل مدة طويلة.

## Zero-Cost & No-Billing Policy

- ممنوع إدخال بطاقة بنكية.
- ممنوع ربط Google Cloud Billing.
- ممنوع الانتقال إلى Blaze.
- ممنوع تفعيل الفترة التجريبية المدفوعة بالأرصدة المجانية.
- ممنوع استخدام خدمات تتطلب تفعيل الفوترة.
- ممنوع أن يقوم Antigravity بتفعيل أي خدمة مدفوعة.
- الأولوية لاستمرار التطبيق محليًا عند تجاوز الحصص.
- الاحتفاظ بنسخ احتياطية خارجية مشفرة ومستقلة عن Firebase.
- إذا تغيرت سياسة Firebase مستقبلًا وأصبحت الخدمة تتطلب الدفع، نستبدلها بدل الدفع، بعد اعتماد البديل.

Pricing plan Spark؛ Billing account Not linked؛ Payment method None؛ Firestore edition Standard؛ Firestore databases 1؛ Google Authentication Enabled؛ Cloud Functions Not used؛ Cloud Storage Not used. إذا ظهرت نافذة تطلب بطاقة بنكية، لا تكمل العملية. لا ضمان أن Google ستوفر Firestore مجانًا إلى الأبد؛ وفق سياسة Spark المذكورة لا رسوم تجاوز ما دام المشروع دون حساب فوترة. ميزانية المشروع 0 دولار.

## خطة IMP النهائية

| المرحلة | المخرج | Milestone |
|---|---|---|
| IMP-00 Design Baseline | تثبيت المواصفة والتصميم والتوثيق | M1 |
| IMP-01 Foundation Setup | تهيئة الاعتماديات وأساس Flutter والترجمة وFirebase | M1 |
| IMP-02 Domain & Logical Time | الكيانات والقياسات والتقويم والحماية الزمنية | M1 |
| IMP-03 Database & Persistence | الجداول التسعة والمعاملات وقائمة الانتظار | M1 |
| IMP-04 Constant Management | الإنشاء والتحرير والتفعيل والمعايير | M2 |
| IMP-05 Scheduling & Eligibility | الجدولة والأهلية والاستحقاقات | M2 |
| IMP-06 Recording & Evaluation | التسجيل والتقييم والحصص | M2 |
| IMP-07 Lifecycle & Corrections | دورة الحياة والأعذار والتصحيحات والحذف | M3 |
| IMP-08 Statistics & Streaks | الإحصاءات والسلاسل والمعدلات | M3 |
| IMP-08A Authentication & Cloud | المصادقة وقواعد الأمان والاتصال | M4 |
| IMP-08B Synchronization Engine | TRSP والمراجعات والتعارضات والتنظيف | M4 |
| IMP-08C Backup & Restore | النسخ المشفرة والاستعادة والأجيال | M4 |
| IMP-09 UI Implementation | Liquid Glass واللغتان وجميع الواجهات | M5 |
| IMP-10 Acceptance & Release | الاختبارات النهائية والهاتف الحقيقي | M6 |

| المسؤولية | مرحلة التأسيس | مرحلة الاكتمال |
|---|---|---|
| SyncOutbox | IMP-03 | IMP-08B |
| الحماية الزمنية | IMP-02 | IMP-08B |
| الحذف المحلي | IMP-07 | IMP-07 |
| الحذف الموزع | IMP-07 | IMP-08B |
| Firebase | IMP-01 | IMP-08A |
| حل التعارض | IMP-03 | IMP-08B |
| أجيال البيانات | IMP-03 | IMP-08C |
| النسخ الاحتياطي | IMP-08C | IMP-08C |
| Localization | IMP-01 | IMP-09 |
| Liquid Glass | IMP-09 | IMP-10 |

## مصفوفة القبول

الحالة: مخططة، لم تُنفذ بعد. هذه عناوين السيناريوهات المتاحة، وليست النص الكامل لكل اختبار.

| المعرف | السيناريو |
|---|---|
| AC01 | التقويم المنطقي |
| AC02 | إنشاء الثوابت والتفعيل |
| AC03 | القياسات والتسجيل |
| AC04 | التقييم والتقدم |
| AC05 | التصحيح التاريخي |
| AC06 | قياس Time وحدوده |
| AC07 | الأعذار وأولوية التقييم |
| AC08 | Abstinence وWeeklyQuota |
| AC09 | دورة الحياة |
| AC10 | إصدارات المعايير |
| AC11 | الإحصاءات والسلاسل |
| AC12 | الحذف الذري والموزع |
| AC13 | الإغلاق الزمني ومنع التكرار |
| AC14 | التخزين المحلي الدائم |
| AC15 | Android وWeb والواجهة واللغتان |
| AC16 | الحساب المعتمد |
| AC17 | التسجيل دون إنترنت |
| AC18 | المزامنة بعد عودة الاتصال |
| AC19 | الانقطاع وإعادة المحاولة |
| AC20 | دمج تغييرات جهازين |
| AC21 | حل التعارضات |
| AC22 | منع إحياء البيانات المحذوفة |
| AC23 | الحماية الزمنية المشتركة |
| AC24 | استعادة هاتف جديد |
| AC25 | النسخ والاستعادة التاريخية |
| AC26 | تعطل Firebase والحصص المجانية |
| AC27 | Firestore Security Rules |
| AC28 | تطابق النتائج بعد المزامنة |

تتضمن اختبارات AC19 وAC22 وAC25 وAC26 حالات إضافية خاصة بانقطاع الاتصال أثناء التنظيف والاستعادة، وانتهاء نافذة سجل المزامنة، ومحاولة إرسال عملية من جيل قديم، ونقص مساحة التخزين. أما AC15 فيشمل اختبار التركيبات البصرية الاثنتي عشرة: لغتان × مظهران × ثلاثة مستويات للتأثيرات الزجاجية، بالإضافة إلى التحقق من وضع System Theme.

---

# البرومبت النهائي الكامل لتنفيذ IMP-00 — النص الإنجليزي المتاح في المحادثة

# THAWABITI — IMP-00: FINAL DESIGN BASELINE ESTABLISHMENT

## 1. Task authorization

Execute IMP-00 for the Thawabiti project.

This task is strictly limited to establishing, consolidating, verifying, versioning, committing, and pushing the approved documentation baseline.

Do not start IMP-01 or application implementation.

Repository:
https://github.com/AbderrahmaneSAOUDI/Thawabiti

The project owner has approved:

- DC-D01 through DC-D15.
- TD-01 through TD-20.
- Integrated Design Review decisions.
- TSR decisions, including TSR-E01 through TSR-E04.
- PUSR decisions, including PUSR-A through PUSR-D.
- SDD-01 through SDD-05.
- SDD-04-A through SDD-04-P.
- SDD-05-A through SDD-05-J.
- CSDR-01 through CSDR-14.
- CSDD-01 through CSDD-12.

Preserve historical traceability without reactivating superseded requirements.

## 2. Mandatory repository inspection

Before making any changes:

- Read AGENTS.md.
- Read GEMINI.md.
- Read all applicable .agents/rules/ and .agents/skills/.
- Inspect README.md, CHANGELOG.md, docs/, TODO/, and app/pubspec.yaml.
- Inspect the current Git branch, status, remote, latest commits, and project version.
- Identify the official current specification and detailed design documents.
- Verify the repository's documentation lifecycle, naming, versioning, and Git workflow.
- Preserve unrelated user changes.

Do not assume that filenames, versions, or document numbering from earlier discussions remain current.

Do not overwrite or discard existing user changes.

## 3. Approved project scope

Thawabiti is a personal daily-constants application for one authorized owner using multiple personal Android devices.

The approved MVP includes:

- Flutter and Dart.
- Android production application.
- Synthetic Flutter Web preview only.
- SQLite and Drift local persistence.
- Riverpod state management.
- Pure Dart domain logic.
- Pragmatic feature-first architecture.
- Offline-first operation.
- Firebase Authentication with Google Sign-In.
- Cloud Firestore Standard Edition.
- Firebase Spark exclusively.
- Automatic and manual synchronization.
- Explicit conflict resolution.
- New-device recovery.
- Versioned cloud backups.
- Portable encrypted backups.
- Historical restoration.
- Arabic and English.
- RTL and LTR.
- Liquid Glass-inspired visual language.
- Material 3 functional foundation.

No public registration, multi-user collaboration, subscriptions, payments, commercial administration, custom backend server, advanced reminders, SMART goals, capsules, or speculative features.

Never activate billing or Firebase Blaze.

## 4. Specification 4.0.0

Consolidate the existing approved specification into version 4.0.0.

Preserve the original 70 consolidated rules and their identifiers wherever applicable.

Preserve the original historical traceability.

Update the affected rules to reflect offline-first cloud synchronization, authentication, distributed deletion, temporal consistency, backup, recovery, security, bilingual UI, and Liquid Glass.

Retain the following rule groups:

- P01–P04.
- T01–T06.
- S01–S06.
- M01–M08.
- R01–R06.
- E01–E06.
- Q01–Q06.
- L01–L05.
- V01–V04.
- ST01–ST06.
- D01–D07.
- A01–A04.
- U01–U02.

Add the approved new groups:

AUTH01–AUTH04:

1. One authorized Google account.
2. Explicit authorized Firebase UID.
3. Online initialization of a new device.
4. Offline operation of an initialized device.

SYNC01–SYNC16:

1. SQLite as the immediate local application data source.
2. Firestore as the shared synchronized reference.
3. Atomic local domain and outbox writes.
4. Durable pending operations.
5. Unique operation identifiers and idempotency.
6. Revision-based ordering, independent of device clocks.
7. Safe merging of independent changes.
8. No silent loss of conflicting changes.
9. Domain validation during conflict resolution.
10. Automatic and manual lifecycle-aware synchronization.
11. Safe retry behavior.
12. Distributed deletion protection.
13. Verified cross-device temporal consistency.
14. Incremental synchronization and derived-state recalculation.
15. Server-confirmed synchronization status.
16. Generation-aware restoration and stale-operation protection.

BK01–BK10:

1. Best-effort weekly cloud backups.
2. Four completed weekly backups.
3. Manual backups.
4. No incomplete backup presented as restorable.
5. Integrity and compatibility verification.
6. Mandatory pre-restore safety backup.
7. Portable encrypted export.
8. No authentication secrets in backups.
9. New-device recovery.
10. Historical restoration as a shared-data operation.

SEC01–SEC05:

1. Deny unauthorized access.
2. No secrets in GitHub.
3. No personal-data analytics.
4. Synthetic-only Web preview.
5. No automatic billing or paid services.

The target structure contains 105 consolidated rules in 17 groups.

Do not force this count by inventing rules or silently removing requirements. Report any necessary structural discrepancy.

## 5. Preserve all existing domain behavior

Preserve:

- Six measurement types: Boolean, Count, Duration, Quantity, Time, Abstinence.
- Daily, SpecificDays, and WeeklyQuota recurrence.
- Active, Paused, and Archived lifecycle states.
- Pending, Completed, Missed, and Excused completion states.
- Ineligibility outside completion states.
- Fixed UTC+01:00 logical calendar.
- Saturday–Friday logical week.
- Gregorian calendar.
- UTC millisecond timestamps.
- Immutable historical criteria.
- One daily record per constant and logical date.
- Explicit distinction between zero, false, and absence.
- Total-value recording rather than independent increment events.
- Unlimited valid historical correction.
- Original eligibility and activation rules.
- Effective-excuse priority.
- Weekly quota adjustment rules.
- Abstinence confirmation after closure.
- Time measurement boundaries.
- Protected current-day obligations.
- Immediate lifecycle transitions with existing protections.
- Derived statistics and streaks.
- No persisted generated obligations or derived statistics.

Preserve the original detailed rules, not merely this summary.

If the original approved decision text is unavailable, do not invent it.

## 6. SDD-01 — Domain model

Consolidate the approved domain model.

Core entities:

- DailyConstant.
- CriteriaVersion.
- DailyRecord.
- DailyExcuse.
- LifecycleTransition.
- TimeCheckpoint.

Technical synchronization models:

- OwnerIdentity.
- DeviceIdentity.
- SyncOperation.
- SyncMetadata.
- SyncTombstone.
- SyncConflict.
- BackupManifest.
- BackupChunk.

Technical models must not contaminate the pure daily-constants domain.

Do not introduce unnecessary domain entities, user-management tables, or commercial account systems.

## 7. SDD-02 — Database design

Document the nine local SQLite/Drift tables:

1. daily_constants.
2. criteria_versions.
3. daily_records.
4. daily_excuses.
5. lifecycle_transitions.
6. time_checkpoint.
7. sync_outbox.
8. sync_metadata.
9. sync_tombstones.

Preserve the complete approved fields, keys, constraints, relationships, and transactional behavior of the six original domain tables.

Document the technical tables with:

sync_outbox:

- operation_id.
- device_id.
- entity_type.
- entity_key.
- operation_type.
- base_revision.
- payload.
- local_sequence.
- created_at.
- attempt_count.
- status.
- last_error.
- data_generation.
- Operation dependencies and conflict information.

sync_metadata:

- metadata_key.
- remote_revision.
- metadata_value.
- updated_at.
- Owner binding.
- Device identity.
- Current generation.
- Pull cursor.
- Known revisions and necessary conflict reference values.

sync_tombstones:

- entity_type.
- entity_key.
- deletion_revision.
- operation_id.
- deleted_at.
- data_generation.

Preserve atomic local writes, foreign keys, uniqueness, integer measurements, and safe cascade deletion.

Do not cascade-delete synchronization infrastructure when deleting a constant.

Initial target local database schema version: 1, provided no actual existing production schema requires migration.

Document separate versions for the application, specification, local schema, cloud schema, synchronization protocol, and backup format.

## 8. Cloud data design

Document the following generation-scoped Firestore structure:

owners/{owner_uid}/sync_state/current

owners/{owner_uid}/generations/{generation_id}/constants

owners/{owner_uid}/generations/{generation_id}/criteria_versions

owners/{owner_uid}/generations/{generation_id}/daily_records

owners/{owner_uid}/generations/{generation_id}/daily_excuses

owners/{owner_uid}/generations/{generation_id}/lifecycle_transitions

owners/{owner_uid}/generations/{generation_id}/time_checkpoint

owners/{owner_uid}/generations/{generation_id}/sync_operations

owners/{owner_uid}/generations/{generation_id}/tombstones

owners/{owner_uid}/backups/{backup_id}/chunks/{chunk_id}

Document deterministic entity keys and unique operation identifiers.

Document active_generation, cloud_revision, min_available_revision, cloud_schema_version, sync_protocol_version, maintenance_state, and updated_at.

Normal cloud writes must target the active generation only.

Staging-generation writes must be restricted to the restoration protocol.

No real Firebase project creation, deployment, credentials, or database initialization during IMP-00.

## 9. SDD-03 — Architecture and synchronization

Document the existing pure Dart domain services and repositories.

Preserve LogicalCalendar, TimeGuard, ScheduleResolver, CompletionEvaluator, WeeklyQuotaEvaluator, StatisticsCalculator, DailyConstantsService, and DailyConstantsRepository responsibilities.

Document the additional responsibilities of:

- AuthService.
- DeviceIdentityService.
- CloudRepository.
- FirestoreCloudRepository.
- SyncService.
- SyncOutboxRepository.
- ConflictResolver.
- BackupService.
- RestoreService.
- BackupCodec.

These are responsibilities, not mandatory separate classes when a simpler implementation is sufficient.

Document TRSP v1: Thawabiti Revision-Based Synchronization Protocol.

Required behavior:

- Local save before cloud synchronization.
- Atomic domain and outbox persistence.
- One active synchronization cycle per device.
- Incremental pull, conflict detection, safe local application, ordered push, confirmation, and final pull.
- Durable pending operations.
- Generation-aware writes.
- Entity and cloud revisions.
- Idempotent operation confirmation.
- No clock-based last-write-wins.
- No automatic addition of conflicting daily totals.
- No silent overwriting of pending local changes.
- No stale-operation replay after restoration.
- No automatic retry of permanent errors.
- Preserve independent operations when another operation conflicts.

Use bounded cloud transactions.

Document that transaction callbacks may be retried and must not produce uncontrolled local side effects.

Use SQLite as the authoritative local persistence mechanism, not a second uncontrolled Firestore offline-write queue.

## 10. Distributed deletion and temporal consistency

Permanent constant deletion:

- Archived constants only.
- Explicit confirmation.
- Online operation.
- Shared-state validation.
- Durable cloud tombstone as logical deletion commitment.
- Resumable bounded cleanup of cloud descendants.
- Atomic local cascade deletion.
- No resurrection by stale devices.
- No false claim of completed cleanup.

Historical backups may contain previously deleted data until retention cleanup.

Temporal consistency:

- Preserve the fixed logical calendar.
- Distinguish occurred_at, recorded_at, updated_at, and synced_at.
- Preserve previously accepted closure boundaries.
- Do not automatically publish implausible device-clock values.
- Use confirmed server time as an additional online validation signal.
- Never use server receipt time as historical occurrence time.
- Never reopen closed periods automatically.
- Preserve valid historical corrections.

Reconcile the existing time_checkpoint design with the approved closure-boundary semantics.

Do not silently strengthen or weaken existing time rules.

## 11. Backup and restoration protocol

Document:

- Best-effort weekly cloud backups.
- Four completed weekly backups.
- Two completed manual cloud backups as the initial engineering retention target.
- At least one pre-restore safety backup.
- Portable encrypted local export.
- Manifest and chunk integrity verification.
- Consistent source generation and source revision.
- No incomplete backup considered restorable.
- No copying authentication tokens.
- No blind replay of historical outbox operations.

Use application-managed Firestore documents, not paid managed backups, PITR, TTL, or managed restore services.

Document a conservative maximum backup chunk payload of 256 KiB.

Document backup manifest fields and completion states.

External encrypted export:

- .thawabiti file format.
- Authenticated encryption.
- AES-256-GCM as the target.
- Argon2id or a verified suitable password-based key derivation alternative.
- Random salt and unique nonce.
- User-controlled recovery passphrase.
- No custom cryptographic algorithms.
- No device-only recovery key.
- Android system file picker.
- No mandatory Google Drive API.

Exact cryptographic library and parameters must be verified during IMP-08C.

Historical restore:

- Verify backup.
- Resolve or preserve pending local changes.
- Create safety backup.
- Explicit user confirmation.
- Prepare a new data generation.
- Verify all staged data.
- Use a resumable maintenance state.
- Atomically switch active_generation.
- Reject stale-generation writes.
- Reinitialize other devices safely.
- Preserve accepted temporal closure.
- Clean inactive generations only after safe verification.

Document new-device recovery separately from historical restoration.

## 12. Spark limits and retention policy

Document the verified current free-tier limits, with official Firebase documentation references.

Reference:
https://firebase.google.com/docs/firestore/quotas

Current baseline:

- 1 GiB storage.
- 50,000 document reads per day.
- 20,000 document writes per day.
- 20,000 document deletes per day.
- 10 GiB monthly outbound transfer.
- One free database.

Reverify these limits before official publication.

No billing activation.

No paid Cloud Functions, managed backups, managed restore, TTL, or PITR.

Initial engineering defaults:

- Estimated daily application read budget: 30,000.
- Estimated daily application write budget: 10,000.
- Estimated daily application delete budget: 10,000.
- Pull page size: 100 documents.
- Cleanup batch target: up to 100 documents, reduced as necessary for request and Security Rules limits.
- Backup chunk payload: up to 256 KiB.
- Storage warning target: 60%.
- Nonessential cloud-backup suspension target: 80%.
- Synchronization operation-log retention target: 90 days.
- Incomplete-backup cleanup target: 7 days, excluding active work.
- Four weekly backups.
- Two manual cloud backups.
- At least one pre-restore safety backup.
- Constant tombstones retained for the generation lifetime.

These are tunable engineering defaults, not guaranteed project-wide usage counters.

Document safe compaction and min_available_revision.

A device older than the retained incremental history must recover a current shared snapshot without silently losing its pending changes.

Never automatically replay an operation whose previous acceptance can no longer be established.

Never delete a valid required backup before its replacement is verified.

If storage or quota is insufficient, preserve local functionality and report the cloud limitation.

## 13. SDD-04 — UI and localization

Preserve all SDD-04-A through SDD-04-P decisions.

Four primary pages:

- Today.
- Constants.
- History.
- Statistics.

Secondary screens and flows:

- Settings.
- Constant editor.
- Constant details.
- Authentication.
- Initial device recovery.
- Synchronization conflicts.
- Backup and restore.

Visual requirements:

- Liquid Glass-inspired design.
- Material 3 functional foundation.
- Emerald Green.
- Noto Sans Arabic and Noto Sans.
- Arabic default.
- English support.
- RTL and LTR.
- Light, Dark, and System themes.
- Full Glass, Reduced Glass, and Solid modes.
- Reusable Flutter glass components.
- No paid design or rendering service.
- No claim of native Apple Liquid Glass implementation.

Localize all UI strings, validation messages, authentication, synchronization, and backup messages.

Do not translate user-authored constant names, descriptions, excuses, or custom units.

Keep language and appearance preferences device-local.

Synchronization status must remain separate from completion status.

Do not add a fifth primary navigation page.

## 14. SDD-05 — Implementation plan

Document the approved 14 implementation stages:

IMP-00: Design Baseline.

IMP-01: Foundation Setup.

IMP-02: Domain and Logical Time.

IMP-03: Database and Persistence.

IMP-04: Constant Management.

IMP-05: Scheduling and Eligibility.

IMP-06: Recording and Evaluation.

IMP-07: Lifecycle and Corrections.

IMP-08: Statistics and Streaks.

IMP-08A: Authentication and Cloud.

IMP-08B: Synchronization Engine.

IMP-08C: Backup and Restore.

IMP-09: UI Implementation.

IMP-10: Acceptance and Release.

Milestones:

M1: IMP-00 through IMP-03.

M2: IMP-04 through IMP-06.

M3: IMP-07 through IMP-08.

M4: IMP-08A through IMP-08C.

M5: IMP-09.

M6: IMP-10.

Document dependencies, scoped deliverables, tests, and Definition of Done for every stage.

Design the persistence layer for synchronization from IMP-03 onward.

Do not claim that distributed deletion is complete before the cloud synchronization implementation.

Do not start IMP-01.

## 15. Acceptance matrix

Preserve AC01–AC15 and their complete approved scenarios.

Update affected scenarios for cloud synchronization, deletion, bilingual UI, and persistence.

Add:

AC16: Authorized account and rejected accounts.

AC17: Offline recording.

AC18: Synchronization after reconnection.

AC19: Interrupted synchronization and idempotent recovery.

AC20: Independent changes across two devices.

AC21: Explicit conflict resolution.

AC22: Distributed deletion and stale-device protection.

AC23: Cross-device temporal consistency.

AC24: New-device recovery.

AC25: Backup verification and historical restoration.

AC26: Firebase unavailability and free-quota exhaustion.

AC27: Firestore Security Rules.

AC28: Derived-result consistency after synchronization.

Include tests for stale generations, expired operation-log history, interrupted restore, incomplete backups, invalid checksums, and insufficient cloud capacity under the appropriate acceptance scenarios.

Include the 12 bilingual visual combinations:

2 languages × 2 explicit themes × 3 glass modes.

Verify System theme separately.

Use the real Redmi Note 8 Pro Android device during the relevant implementation and acceptance stages.

Use synthetic test data and Firebase Emulator Suite.

Do not mark future tests as passed.

## 16. Documentation changes

Update the existing official specification document, expected to be:

docs/03_DAILY_CONSTANTS.md

Create or update the unified detailed design document, expected to be:

docs/13_DAILY_CONSTANTS_DETAILED_DESIGN.md

Verify the filename and numbering first.

The unified design must contain:

- Document metadata and lifecycle status.
- Purpose and scope.
- Official references.
- Complete SDD-01 through SDD-05.
- CSDR-01 through CSDR-14 decision register.
- CSDD-01 through CSDD-12 decision register.
- Approved earlier decision references.
- Local database design.
- Cloud database design.
- Synchronization protocol.
- Conflict policies.
- Distributed deletion.
- Temporal consistency.
- Backup and restoration.
- Spark limits and retention.
- Acceptance matrix.
- Requirement traceability.
- Implementation dependencies.
- Deferred features.
- Known limitations.
- Definition of Done.

Update existing architecture, testing, roadmap, README, TODO, and changelog documents as required.

Expected related paths:

docs/09_ARCHITECTURE.md

docs/11_TESTING.md

docs/12_ROADMAP.md

TODO/00_BACKLOG.md

TODO/03_CORE_FEATURES.md

README.md

CHANGELOG.md

Avoid duplicated normative requirements across documents.

Use cross-references where appropriate.

Do not create unnecessary files or folders.

## 17. Source completeness and decision integrity

The owner has approved the design decisions listed in this prompt.

This prompt does not authorize invention of missing historical rules.

Compare against the actual repository and any available approved design transcripts.

If a required approved decision cannot be recovered:

- Identify the missing source precisely.
- Preserve the existing valid content.
- Report the gap.
- Do not invent the missing decision.
- Do not falsely close IMP-00.

Distinguish approved product requirements from tunable engineering defaults.

The new operational defaults include retention periods, manual-backup count, retry intervals, page sizes, chunk sizes, storage thresholds, and the TRSP naming convention.

If these defaults conflict with an approved requirement or cannot be implemented safely within Spark, report the conflict instead of silently changing the approved behavior.

## 18. Strict implementation restrictions

IMP-00 is documentation-only.

Do not:

- Implement Dart classes.
- Create database tables.
- Add Flutter dependencies.
- Run code generation.
- Create Firebase projects.
- Configure production Firebase credentials.
- Deploy Firestore Security Rules.
- Implement authentication.
- Implement synchronization.
- Implement backup or restoration.
- Implement UI screens.
- Change the existing Hello World application.
- Start IMP-01.
- Enable billing.

Application version metadata may be updated only when required by the repository's established versioning rules.

## 19. Verification

Before committing:

- Review the complete Git diff.
- Verify all changed files are within the authorized scope.
- Verify specification version 4.0.0.
- Verify original requirement preservation.
- Verify all approved decision references.
- Verify SDD-01 through SDD-05 completeness.
- Verify the nine-table local design.
- Verify generation-scoped Firestore design.
- Verify synchronization and restoration consistency.
- Verify Spark-only operation.
- Verify all 14 IMP stages.
- Verify all 28 acceptance scenarios.
- Verify documentation links and identifiers.
- Verify TODO and roadmap consistency.
- Verify that no secrets were introduced.
- Verify that application implementation was not changed.

Run the documentation and repository checks required by the project.

Report actual commands and results.

Do not claim that tests were executed if they were not.

Do not perform unrelated refactoring.

## 20. Versioning, Commit and Push

Follow the repository's approved versioning and Git workflow.

Determine the correct application version increment from the actual current version and established rules.

Do not guess the current version.

Keep specification version, application version, database schema version, synchronization protocol version, and backup format version independent.

Update CHANGELOG.md.

Stage only authorized IMP-00 changes.

Create a properly scoped commit.

Suggested commit message, subject to repository conventions:

docs: establish Thawabiti 4.0.0 offline-first design baseline

Push the commit to the authorized remote branch.

Verify the remote commit.

Never force-push.

Do not commit unrelated user changes.

If a blocker prevents a safe commit or push, report it explicitly.

## 21. Final execution report

Return a detailed report containing:

1. IMP-00 status: Completed or Blocked.
2. Previous and new application versions.
3. Specification version.
4. Files created or updated.
5. Approved decisions consolidated.
6. Original requirements preserved.
7. Local and cloud database design summary.
8. Synchronization protocol summary.
9. Backup and restore policy.
10. Spark limitations and engineering defaults.
11. IMP roadmap and acceptance matrix status.
12. Verification commands and actual results.
13. Git commit hash and message.
14. GitHub commit URL.
15. Push verification.
16. Working-tree status.
17. Blockers, limitations, assumptions, and unresolved discrepancies.
18. Confirmation that no application implementation was started.
19. Next authorized stage: IMP-01, awaiting explicit owner instruction.

Do not mark IMP-00 complete if required source material, documentation, verification, versioning, commit, or push is missing.

Stop after the IMP-00 report.

Do not execute IMP-01.

---

## ملاحظات التسليم بعد البرومبت

آخر حالة موثقة في المحادثة: main، app version 1.23.38+1، commit v1.0.44، https://github.com/AbderrahmaneSAOUDI/Thawabiti/commit/2be39606a5d9a55bb543dbe78795369cbc881a4b . لم يُعد التحقق من GitHub أثناء إعداد هذا الملف. المواصفة الرسمية في ذلك التحديث بقيت 3.0.0، والسياسة المالية ونطاق السحابة مسجلان في docs/10_SYNC_AND_BACKUP.md وAGENTS.md. الرقم 13 مستخدم لوثيقة هيكل المشروع؛ تحقق من المسار قبل إنشاء وثيقة التصميم.

الاسم TRSP v1، نافذة 90 يومًا، نسختان يدويتان، تنظيف سبعة أيام، أحجام الدفعات والأجزاء والميزانيات إعدادات هندسية من المسودة. اختيار المكتبة ومعاملات التشفير يحتاج تحققًا عمليًا. لم تُختبر معاملات Firestore أو قواعد الأمان أو الاستعادة أو الاستهلاك الفعلي. لا تدّع اكتمال IMP-00 إذا تعذر استرجاع النصوص الأصلية. هذا الأرشيف لا يعيد فتح أي قرار ولا يجيز بدء البرمجة.
