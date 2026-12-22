# ثوابتي — التصميم التفصيلي الموحد SDD-01–05

**إصدار الوثيقة:** 1.0.1

**الحالة:** APPROVED — المعاني المسترجعة وفق التفويض، لا ادعاء نص تاريخي كامل.  
**تاريخ الاعتماد:** 2026-12-22  
**جهة الاعتماد:** صاحب المشروع  
**مرجع الاعتماد:** [IMP-00](../TODO/99_COMPLETED.md#imp-00) مع تحديث إحالات التنفيذ وفق [IMP-01-FINAL](../TODO/99_COMPLETED.md#imp-01-final).

المواصفة [4.0.0](03_DAILY_CONSTANTS.md) أعلى مرجع؛ ثم هذا التصميم ثم [خطة IMP](12_ROADMAP.md)، ثم التاريخ. [الأرشيف](16_DAILY_CONSTANTS_DESIGN_ARCHIVE.md) محفوظ دون تعديل. يتطلب تنفيذ كل مرحلة تفويضًا مستقلًا.

## التتبع ومصادر التوحيد

| المصدر | المصير |
|---|---|
| DC-D01–15 وTD-01–20 | [1.20.0 التاريخية](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/b2f1afe873e4cadae77daa6e8e8ed3562e561240/docs/03_DAILY_CONSTANTS.md)، 636 قاعدة TD؛ لا إعادة تفعيل المستبدل |
| IDR / TSR / PUSR | [IDR](14_INTEGRATED_DESIGN_REVIEW.md)، [TSR/PUSR](15_TSR_PUSR_REVIEW.md)، [التتبع](15_TSR_PUSR_TRACEABILITY.csv) |
| SDD-01–05 / SDD-04-A–P / SDD-05-A–J | معانٍ مسترجعة أدناه، لا نص حرفي كامل |
| CSDR-01–14 | اعتماد جماعي؛ النصوص الفردية مفقودة |
| CSDD-01–12 | اعتماد جماعي؛ النصوص الفردية مفقودة |
| سياسة التكلفة | [السياسة](10_SYNC_AND_BACKUP.md) وSEC05 |
| 3.0.0 → 4.0.0 | 49 قاعدة حرفيًا و21 مواءمة (P01، P03، T03، T04، T05، R05، L05، V03، ST03، ST06، D01، D02، D03، D05، D06، D07، A01، A03، A04، U01، U02). 35 قاعدة AUTH/SYNC/BK/SEC من §4 في البرومبت المسترجع، دون إسنادها إلى معرف قرار تاريخي مفقود. |

| مجموعات 4.0.0 | التصميم والقبول |
|---|---|
| P01–04 | SDD-05، SEC، AC15–16 وAC26 |
| T01–06 | SDD-03/TRSP، AC01/13/23 |
| S01–06 / M01–08 | SDD-01/02/03، AC02–06/08 |
| R01–06 / E01–06 / Q01–06 | SDD-03/TRSP، AC03–08/17–21 |
| L01–05 / V01–04 | SDD-02/03/TRSP، AC09–12/21–22 |
| ST01–06 | SDD-03/04، AC11/28 |
| D01–07 / A01–04 | SDD-02/03، AC14/17–28 |
| U01–02 | SDD-04، AC15 |
| AUTH01–04 / SEC01–05 | SDD-03/Cloud، AC16/26/27 |
| SYNC01–16 | TRSP، AC17–23/26/28 |
| BK01–10 | النسخ والاستعادة، AC24–26 |

## SDD-01–05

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

الجداول الستة أعلاه جداول المجال، وتضاف التقنية الثلاثة. الاستبعاد القديم للمصادقة والسحابة مستبدل. حذف ثابت نهائي يتطلب اتصالًا وفق L05/SYNC12. ملحق [SDD-04-J–P](07_UI_DESIGN.md) محفوظ.

## نماذج التخزين التفصيلية — متطلبات تقنية من البرومبت المسترجع

### SDD-01 — Domain model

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

### SDD-02 — Database design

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

المفاتيح الحتمية السحابية حسب الهوية الدلالية المحلية (الثابت UUID؛ السجل والعذر ثابت+تاريخ؛ المعيار ثابت+رقم إصدار؛ الانتقال ثابت+رقم انتقال؛ نقطة الزمن singleton). الترميز الحرفي والقيود التفصيلية تُثبت وتُختبر في IMP-03/08B دون تغيير المعنى. accepted_through حد إغلاق مقبول وفق T04/T05/SYNC13 وليس أكبر ساعة جهاز اعتباطية.

## المزامنة والنسخ والاستعادة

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

## خدمات المزامنة والحذف — متطلبات تقنية من البرومبت المسترجع

### SDD-03 — Architecture and synchronization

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

### Distributed deletion and temporal consistency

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

## الخطة والقبول

تحدّد [خطة 14 مرحلة و6 نقاط إنجاز](12_ROADMAP.md) ترتيب التنفيذ. يحتفظ IMP-01 بمشروع Firebase القائم وتهيئة Android الاختيارية المعطّلة افتراضيًا. يحيل IMP01-D02 إنشاء Firestore Standard وتسجيل Android وإعداده والتحقق من الاتصال والتهيئة إلى [مهام IMP-08A](../TODO/01_SETUP.md#imp-08a) مع المصادقة والأمان. يبقى Web للمعاينة الاصطناعية فقط.

تخص [نتائج التأسيس](11_TESTING.md#imp-01) الإصدارات المختبرة فقط. تبقى [AC01–28](03_DAILY_CONSTANTS.md#شروط-قبول-mvp) بانتظار اختبارات القبول.

## الحدود والفجوات

- النص الفردي CSDR/CSDD وبعض نصوص SDD الأصلية وصياغة 4.0.0 الحرفية مفقودة؛ التفويض الجديد يسمح بتوحيد المعاني، لا ادعاء استرجاعها أو اختراع قرارات.
- نافذة 90 يومًا، تنظيف 7 أيام، نسختان يدويتان، ميزانيات ودفعات وأجزاء وعتبات وretry واسم TRSP إعدادات هندسية قابلة للضبط؛ لا تغيير للضمانات أو ادعاء عداد رسمي. 
- الحد المقترح 2^53-1 ليس قاعدة مجال جديدة؛ تحقق دقة التمثيل وعدم الفقد في IMP-02/03. اختيار وضع الزجاج تلقائيًا/يدويًا غير محسوم؛ IMP-09. مكتبة التشفير ومعاملات KDF تتحقق في IMP-08C.
- UID الفعلي وعدم ربط الفوترة، المعاملات وحدود Security Rules، توافق النسخ والتنظيف وتبديل الجيل والتحقق الزمني اختبارات تنفيذية مؤجلة إلى IMP-08A–08C. لا ضمان نجاحها؛ توقف وأبلغ عند تعذر ضمان أو تعارض حقيقي أو طلب دفع. لا تفعيل فوترة. لا إعادة إرسال مجهولة القبول، ولا نشر حد إغلاق غير معقول.
- لا استعادة لتعديل لم يُرفع ولم يُصدر، ولا ضمان السحابة عند انقطاع الاتصال أو استمرار المجانية للأبد. لا ميزات تجارية أو تذكيرات أو SMART أو كبسولات أو PWA أو تقارير متقدمة.
