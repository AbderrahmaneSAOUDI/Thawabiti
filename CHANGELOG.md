# Changelog

- 2026-12-25: (`1.30.147+1`) سُجّل القبول الرسمي النهائي للمالك وإغلاق **`IMP-10`** و**`M6`** و**`MVP`** (**`14/14` مرحلة = `100%`**، [M6-MVP-closure](TODO/99_COMPLETED.md#m6-mvp-closure)) وإغلاق `IMP03-D01` بعد اجتياز جميع معايير `AC01–AC28` (مع تصنيف ترحيل `AC14` بأنه `N/A` ضمن `Schema 1` بقرار المالك). توثيق فقط؛ إصدار الهاتف المثبّت `1.30.142+1` وإصدار المستودع النهائي `1.30.147+1`.

- 2026-12-25: (`1.30.146+1`) اكتملت بوابة القبول الفيزيائي النهائية دون اتصال (`IMP03-D01` و`AC14` و`AC17` و`AC18`) على `Redmi Note 8 Pro` (`com.saoudi.thawabiti` `1.30.142+1`) مع بقاء `app/lib/` و`security/` و`Schema 1` دون تغيير: إثبات انقطاع حقيقي (`Active default network: none`، فشل `ping 8.8.8.8` و`firestore.googleapis.com`)، تنفيذ 4 عمليات محلية على `MVP - اختبار ثوابتي` (إعادة التفعيل، `+1` إلى `4`، تصحيح إلى `1` بحالة `Excused provisionally`، تحديث العذر `offline-excuse-test`)، بقاء الحقائق وصفوف `sync_outbox` (`17..20`) بعد `am force-stop`/`start` (`4690 ms`) وبعد إعادة تشغيل الهاتف الكاملة دون اتصال (`UPTIME: 213.19s`، `4095 ms`)، ثم عودة الاتصال والمزامنة دون تكرار/تعارض (`Sync completed.`، `Pending: 0`، `Conflicts: 0`، `rev=21`) وإعادة الأرشفة (`tombstones: 0`) وتطابق `SQLite ↔ Firestore` الكامل (`broken_invariants=0`). وُثق قرار المالك بأن ترحيل `AC14` هو `N/A` ضمن `Schema 1` الحالي. بانتظار قرار المالك النهائي لإغلاق `IMP-10` و`M6` و`MVP`.

- 2026-12-25: (`1.30.145+1`) استُكملت فحوص `IMP-10` المتبقية دون تغيير `app/lib/` أو `security/` أو `Schema 1`: تحقق `AC01` حيًا على الهاتف تحت `Asia/Tokyo` (`Sat Dec 26 03:13 JST 2026`) مع ثبات `time_checkpoint` عند `2026-12-25T00:00:00+01:00` وإعادة `Africa/Algiers` (`auto_time_zone=1`) إضافةً إلى `logical_calendar_test.dart` تحت `TZ=Asia/Tokyo` و`TZ=America/New_York` (`8/8` لكل منهما)، واستُكملت فجوات `AC12` في `sync_engine_test.dart` (`5/5`) وعلى محاكي Firebase بقواعد `TRSP v1` (تراجع فشل المعاملة، استئناف التنظيف على دفعتين، ورفض إحياء الأبناء `403`) دون أي حذف من الإنتاج، ووُثّق تقييم شرط ترحيل `AC14` صراحةً ضمن `Schema 1`. يبقى **`IMP03-D01`** معلقًا بانتظار بيئة العزل الفيزيائي.

- 2026-12-25: (`1.30.144+1`) نقطة حفظ `IMP-10` (بتفويض المالك، دون إغلاق `IMP-10` أو `M6`): أُضيف واجتاز اختبار القبول الشامل المعزول على Android (`app/integration_test/imp10_acceptance_phone_test.dart`: `1/1`، `combos=12` عند `320×640` و`2×`، `db_ms=1460`، `argon2_enc_ms=917`، `ui_matrix_ms=13298`، مع حفظ `com.saoudi.thawabiti`)، واكتمل بناء معاينة Web الاصطناعية الخالية من التسريب (`WEB_SECRET_OR_FIREBASE_LEAKS: []`) واختبارات Chrome (`17/17`) وفحوص Python/المحاكيات/الأمان (`11/11`) و`flutter analyze` (`0` ملاحظات) و`flutter test` (`+289 ~1`). لا تغيير في `app/lib/` أو `security/`؛ يبقى **`IMP03-D01 — PENDING — DEFERRED`** بانتظار بيئة انقطاع اتصال مستقلة وآمنة من المالك.

- 2026-12-25: (`1.30.143+1`) سُجّل قبول المالك الرسمي وإغلاق `IMP-08A` و`IMP-08B` و`IMP-08C` و`AIM-03` و`IMP-09` وإنجازَي `M4` و`M5` (**`13/14` مرحلة = `92.9%`**، دون احتساب `AIM-03` مرحلة إضافية) بعد تثبيت `1.30.142+1` (`b3a4cccb2c5e816d3fdf31f6575e16fd9e384d1e`، `SHA-256: 0855df06...`) موضعيًا على الهاتف والتحقق من تطابق SQLite وFirestore (`Pending: 0`, `Conflicts: 0`, `rev=16`, `last_version_no_invariants_broken=0`). بقيت `IMP-10` غير مبدوءة وغير مفوضة و`IMP03-D01 — PENDING — DEFERRED TO IMP-10`. توثيق فقط؛ إصدار الهاتف المثبّت `1.30.142+1` وإصدار المستودع `1.30.143+1`.

- 2026-12-25: (`1.30.142+1`) أُغلقت فجوتا مزامنة `criteria_versions` و`removedVersion` عند تعدد الأجهزة ضمن TRSP v1 دون تغيير قواعد Firestore: تجلب `FirestoreCloudRepository.pullChanges` قائمة `criteriaList` مع عمليات `daily_constants`، وتنفّذ `applyMutation` حذفًا ذريًا مستقلًا مع tombstone (`${opId}__cv`، مع فحص `baseRevision`) قبل تحديث `constants/{id}` عند إلغاء معيار مستقبلي (`removedVersion > 1`)، وتحفظ `SyncStore.applySafeRemoteChange` رتابة `last_version_no`؛ تحقَّق ذلك باختبار ثلاث قواعد SQLite اصطناعية أمام محاكي Firebase الفعلي (`multidevice_criteria_sync_test.dart`: `1/1`) وحُدّث سجل الاختبارات (`docs/11_TESTING.md`) مع إبقاء `IMP03-D01 — PENDING — DEFERRED TO IMP-10`.

- 2026-12-25: (`1.30.141+1`) حُمي عدّاد `daily_constants.last_version_no` في `SyncStore.applySafeRemoteChange` من التراجع عند دمج تعديل تفاصيل سحابي أقدم فوق إصدار معايير محلي أحدث (`nameVsCriteria`)، لمنع كسر ثابت `constantFrom` وخطأ فتح التخزين المحلي؛ أُضيف اختبار انحدار في `firestore_mapping_test.dart`.

- 2026-12-25: (`1.30.140+1`) أُصلح تعارض المراجعة الذاتي داخل دورة المزامنة الواحدة في `SyncEngine` (`confirmedDeps` لتحديث `baseRevision` في الذاكرة للعمليات التابعة لنفس الكيان المؤكدة للتو)، وأُكمل اختبار `cloud_firestore_emulator_test.dart` الفعلي على الهاتف (`unit: 'صفحة'` + مسارات `applyChange`/`applyRecording` الفعلية عبر `SyncEngine`: نجح `1/1` دون أي تعارض، `ARGON2ID_PROD_MS=851`).

- 2026-12-25: (`1.30.139+1`) أُصلحت عيوب مزامنة Firestore الحقيقية المكتشفة أثناء القبول الحي على `thawabiti-personal`: استخراج حقل `fact` لسجلات `daily_records` و`daily_excuses` في `extractFirestoreEntityBody` و`ConflictResolver._sameFact` بدل تجاهله، وإرجاع `entityKey` بالصيغة المحلية (`localEntityKeyFromFirestore`) لتطابق `sync_metadata` و`pendingForEntity`، وتحديث `baseRevision` للعمليات التابعة لنفس الكيان في `SyncStore.markConfirmed` لمنع التعارض الذاتي، وحفظ `localSequence` الأصلي في `replaceWithConflictResolution`، وتتبع `pushCursor` في `SyncEngine` مع اختيار أعلى مراجعة معروفة للكيان في `CloudBackupSettings._resolveConflict`، وإضافة اختبارات انحدار في `firestore_mapping_test.dart` و`cloud_firestore_emulator_test.dart`.

- 2026-12-25: (`1.30.138+1`) أُصلح خطأ مؤكد في `ConstantsManagement` (`s_constants_management.dart`) حيث كانت 5 استدعاءات `setState(() => constants = widget.service.schedule())` تعيد `Future` إلى `setState()` فيُعرض خطأ كاذب (`Could not save the constant...`) بعد نجاح الحفظ في SQLite عند الإنشاء والتحرير وتعديل/إلغاء المعايير وتغيير دورة الحياة؛ أُضيف اختبار انحدار في `constants_management_test.dart`.

- 2026-12-25: (`1.30.137+1`) أُغلقت آخر نافذة توقف في `DeviceOnboardingService` بدمج `applyValidatedSnapshot` و`DeviceInitService.beginInitialization` في معاملة SQLite ذرية واحدة مع اختبار انحدار يثبت التراجع الكامل عند فشل `beginInitialization`. نجحت `flutter analyze` (0 ملاحظات) و`flutter test` (`284/284`)، وتُحقق قراءةً عبر `firebase` CLI من `thawabiti-personal` وقاعدة `(default)` (`FIRESTORE_NATIVE`، `STANDARD`، `europe-west1`، `freeTier: true`، PITR معطل) والتطبيق الوحيد `com.saoudi.thawabiti`.

- 2026-12-25: (`1.30.136+1`) حُوّلت تهيئة الجهاز في `DeviceInitService` و`DeviceOnboardingService` إلى مرحلتين (`beginInitialization` ثم المزامنة/الاستعادة ثم `markInitialized`) دون رفع Schema 1 لمنع تجاوز التهيئة بعد التوقف المفاجئ، مع فرض `ownerMismatch` قبل الجاهزية، والاستئناف دون تكرار العمليات أو فقدان `sync_outbox`، والتحقق من مطابقة `sourceGeneration`/`sourceRevision` بين اللقطة وManifest والسحابة، ومنع الكتابة فوق البيانات المحلية المعلقة، وأُغلق تسرب بوابة `THAWABITI_FIREBASE_CONFIGURED` في `cloud_providers.dart` و`GoogleFirebaseGateway` حتى مع وجود `Firebase.apps`، وأُضيف قفل تزامن داخل `BackupService` و`DeviceOnboardingService`. نجحت `flutter analyze` (0 ملاحظات) و`flutter test` (`283/283`) وبناء `app-prod-debug.apk`؛ حُجب تثبيت اختبار الهاتف المعزول مؤقتًا بنافذة USB على MIUI.

- 2026-12-25: (`1.30.135+1`) رُبطت تفضيلات العرض (`ar`/`en` و`Light`/`Dark`/`System` و`GlassLevel`) بمصدر واحد (`displayPreferencesProvider`) في `main.dart` و`CloudBackupSettings` مع تنبيه أخطاء الحفظ، وأُصلح تسابق تهيئة Firebase عبر `firebaseInitializedProvider`، وحُدّثت `DeviceOnboardingService` لسحب البيانات السحابية أو الاستعادة قبل إعلان الجاهزية مع التراجع عند الفشل، واستُبدلت القيمة الوهمية `storageUtilization: 0` بتقدير Spark مجاني أمين مع تعليق النسخ غير الضروري عند 80% وصيانة النسخ الأسبوعي والاحتفاظ، وأُصلحت ثغرة `logical_week` وانتقال حذف النسخ العالقة (`Preparing -> Failed -> delete`) في قواعد TRSP v1 و`BackupService`، وتحققت `flutter analyze` (0 ملاحظات) و`flutter test` (`280/280`) ومحاكي القواعد، وجُهزت حزمة اعتماد التشغيل الحقيقي في `security/README.md` وبُني `app-prod-debug.apk`.

- 2026-12-25: أضيفت شاشة تسجيل الدخول والتهيئة `OwnerSetupScreen` وخدمة `DeviceOnboardingService`، وعولج تحويل `Map<String, dynamic>` في حل التعارضات، وأضيف تأكيد الاستيراد المشفر ورسائل الخطأ التفصيلية و`_CloudBackupSettingsRoute` و`onDataChanged`، وحُزمت أدلة مراجعة القواعد (`security/README.md`)، ونجح اختبار تكامل `cloud_firestore` الفعلي و`constants_management_test.dart` وقياس `Argon2id` (`849 ms`) على Redmi Note 8 Pro ضمن الحزمة المعزولة `com.saoudi.thawabiti.integration`.

- 2026-12-25: أُضيف محوّلا `FirestoreCloudRepository` و`FirestoreBackupCloudRepository` الفعليان (`cloud_firestore: 7.3.0` مع تعطيل الكاش المحلي ليبقى SQLite المرجع الوحيد)، ومنتقي الملفات `DeviceBackupFilePicker` (`file_picker: 13.6.3`)، وشاشة الإعدادات الثانوية `CloudBackupSettings` وربطها بالبوابة الإنتاجية في `main.dart`.

- 2026-12-25: أُغلقت فجوتا TRSP v1 في قواعد Firestore (`security/firestore_trsp_v1.rules.template`) و`SyncStore` واختبارات المحاكي الدائمة: استخدام معرّفات tombstone مقيدة بـ `deletion_revision` لدعم إعادة حذف نفس اليوم خلال 90 يومًا، ودعم الحذف المستقل لإصدار المعيار المستقبلي الملغى (`version_no > 1`) مع بقاء `v1` محميًا.

- 2026-12-25: أُضيف جوهر `IMP-08C` للنسخ الاحتياطي السحابي المجزأ (<= 256 KiB) والنسخة الخارجية المشفرة `AES-256-GCM + Argon2id` عبر حزمة `cryptography: ^2.9.0` (Apache-2.0) وخدمات الاستعادة الخارجية والتاريخية والاحتفاظ دون إعادة فتح الفترات المغلقة.

- 2026-12-25: أُضيف جوهر بروتوكول المزامنة TRSP v1 (`SyncEngine` و`ConflictResolver` و`SyncStore` و`CloudRepository`) مع استرداد عمليات `Sending` وحماية التوليد والميزانية التقديرية والحذف الموزع المتسلسل واختباراته.

- 2026-12-25: أُضيف قالب قواعد Firestore لبروتوكول TRSP v1 (`security/firestore_trsp_v1.rules.template`) مع اختبار محاكي دائم (`scripts/firestore_trsp_rules_emulator_test.py`) وأداة توليد محلية غير طابعة للـ UID (`scripts/prepare_firestore_rules.py`) دون نشر سحابي.

- 2026-12-25: أضيفت `DeviceInitService` و`OwnerBinding` وبوابة التهيئة `deviceInitGateProvider` وربطت `main.dart` بـ `LocalWorkspace` فقط عند تطابق ربط المالك المعتمد وتهيئة الجيل وسلامة الساعة دون تجاوز البوابة.

- 2026-12-25: أُدرجت خطوط `NotoSansArabic` و`NotoSans` المحلية (متغيرة، رخصة Apache-2.0) ضمن `app/assets/fonts/` و`buildThawabitiTheme` مع fallback ثنائي اللغة دون تنزيل خارجي.

- 2026-12-25: أضيفت مستويات الزجاج (`Full Glass` و`Reduced Glass` و`Solid`) مع حفظها في `DisplayPreferences` ومكونات `GlassTheme`/`GlassBackdrop`/`GlassSurface`/`GlassCard`/`GlassAppBar`/`GlassNavigationBar`/`GlassLevelMenu` وربطها بالشاشات المحلية والمعاينة التجريبية مع معالجة التفاف شريط التنبيه وارتفاع الشريطين على الشاشات الضيقة بنص مضاعف.

- 2026-12-25: أضيف اختيار لون الثابت وأيقونته في الإنشاء والتعديل وعرضهما في الإدارة واليوم والسجل دون تغيير إصدار المعايير.

- 2026-12-25: أصبح السجل المغلق قابلًا للقراءة عند تناقض الساعة مع تعطيل إجراءات التعديل؛ لا تعرض الفترات غير المغلقة حتى تصحيح الساعة.

- 2026-12-25: يعرض تعديل العذر في السجل سببه المحفوظ ويحافظ على النص عند إعادة الحفظ.

- 2026-12-25: نجح اختبار Android معزول لتسجيل قيمة اصطناعية واستمرارها بعد إغلاق SQLite وإعادة فتحها وعرضها في السجل؛ وأضيف تحذير دائم بأن بيانات المعاينة مؤقتة.

- 2026-12-25: حُفظت خيارات لغة ومظهر المعاينة الاصطناعية محليًا بمفتاح منفصل، مع تبديل فوري وLight/Dark/System واختبار الاستعادة.

- 2026-12-25: رُبط عرض الإحصاءات المحلية بلقطة SQLite وملاحظة ساعة واحدة لجميع الثوابت. اختار المالك حساب Google واعتمده؛ تفاصيل تحقق الهاتف وقيد اختلاف بصمة قاعدة البيانات في سجل الاختبار.

- 2026-12-25: أضيف اختيار وحدات الإدخال المتوافقة والتحويل الدقيق وتعديل الإجمالي المحفوظ بوحدة واحدة لقياسات Count وDuration وQuantity.

- 2026-12-25: أضيف تسجيل Time الفعلي والسجل المحلي وتصحيح التسجيل والأعذار والتأكيد النهائي للامتناع، وربط الشاشات الأربع بخدمات محلية مع مدخل Android تجريبي مستقل بقاعدة مؤقتة؛ ربط الإنتاج وتهيئة المالك معلقان.

- 2026-12-25: أضيف تسجيل مخالفة الامتناع وتصحيحها في مكوّن اليوم المحلي دون اعتبار غياب المخالفة تأكيدًا للنجاح؛ التأكيد النهائي والسجل وربط Android ما زالت معلقة.

- 2026-12-24: أضيف تعيين إجماليات Count وDuration وQuantity من مكوّن اليوم المحلي بالوحدة المخزنة؛ تبقى الزيادة والنقصان والتحويلات الواجهية قيد التنفيذ.

- 2026-12-24: أضيف تسجيل Boolean من مكوّن اليوم المحلي مع تأكيد فترة التفعيل عند الحاجة والاحتفاظ بالمدخل عند فشل الحفظ.

- 2026-12-24: أضيف مكوّن قراءة اليوم من SQLite بتقييم يومي وأسبوعي متسق في معاملة واحدة؛ واجهة التسجيل وتحديث العرض وربط Android ما زالت معلقة.

- 2026-12-24: أضيف عرض دورة الحياة والأرشيف والإيقاف والاستئناف والأرشفة وإعادة التفعيل عبر خدمات SQLite، مع تعليق الإجراءات عند تعارض الساعة.

- 2026-12-24: أضيف إلغاء تغيير المعايير المستقبلي بعد معاينة وتأكيد الخدمة مع الحفاظ على المعايير الأصلية.

- 2026-12-24: أضيفت معاينة وتأكيد تعديل المعايير قبل التفعيل أو عند الحد الآمن، وتعديل الإصدار المستقبلي عبر خدمات المجال؛ تبقى واجهة الإلغاء قيد التنفيذ.

- 2026-12-24: أضيف تعديل اسم الثابت ووصفه محليًا دون إنشاء إصدار معايير؛ يبقى تعديل اللون والأيقونة والمعايير قيد التنفيذ.

- 2026-12-24: أضيف اختيار بداية اليوم بتأكيد معاينة المجال أو تاريخ مستقبلي، مع بقاء الغد افتراضيًا؛ عند فقد فرصة Time يظهر ذلك قبل التأكيد.

- 2026-12-24: أضيف إنشاء Time مع Before وAt وAfter والتحقق من الحدود المستحيلة؛ يبدأ الثابت غدًا، ولا يزال التسجيل وربط Android معلقين.

- 2026-12-24: أضيف إنشاء Duration بالمللي ثانية وQuantity بوحدة التخزين الصحيحة محليًا، مع دعم الأرقام العربية والتحقق العددي؛ تبقى التحويلات في واجهة الإنشاء غير منفذة.

- 2026-12-24 — جُمعت أدوات Codex وGemini في [حزمة محمولة](agents/README.md) للمشاريع الجديدة مع أرشيف ثوابتي الأصلي ودليل عربي.
- 2026-12-24 — شارك Gemini CLI تعليمات ثوابتي ومهاراتها وملخص الجلسة، مع حد للمخرجات وقياس محلي للاستهلاك عند الطلب.
- 2026-12-24: أضيف إنشاء ثابت Count محليًا مع المقارنة والهدف ووحدة العد والتحقق من المدخلات؛ يبقى ربط Android وبقية القياسات والتسجيل معلقًا.

- 2026-12-24 — أضيف بحث مختصر في خرائط المشروع وقياس محلي عند الطلب لزمن استجابة Codex واستهلاك التوكنات.
- 2026-12-24 — اختُصرت تعليمات Codex ونُقلت تفاصيل حوكمة الوثائق إلى قاعدة عند الطلب. أضيف ملخص جلسة اختياري وأداة لاختصار نتائج الفحوص.
- 2026-12-24 — جُمعت قراءات سجل Git مع الحفاظ على فحص الإصدار لكل التزام.
- 2026-12-24: أُضيف عرض نتائج المجال والتقدم اليومي والأسبوعي إلى شاشة اليوم الاصطناعية، بما في ذلك الحالات المبدئية والوحدات والتقدم فوق 100٪. لا تزال عمليات التسجيل وبيانات Android الفعلية غير مربوطة بالواجهة.

- 2026-12-24: أضيف عرض إحصاءات اصطناعي يستخدم حسابات المجال للنسبة العامة ونسب الثوابت والسلاسل، ويميّز غياب النتائج عن الصفر. ربط الإحصاءات ببيانات المستخدم وواجهة Android ما زال معلقًا.

- 2026-12-24: أضيف حفظ اللغة والمظهر واستعادتهما محليًا في معاينة Web الاصطناعية، مع التبديل الفوري وخيارات النظام والفاتح والداكن. لا يفتح ذلك قاعدة المستخدم، ولا يحقق بعد إعدادات الزجاج أو واجهة Android النهائية.

- 2026-12-24: تعرض معاينة الثوابت الاصطناعية حالة دورة الحياة من محلّل الجدولة، وتخفي الحالة عند تعارض الساعة. تبقى إدارة الثوابت الفعلية وبوابات Android غير مكتملة.

- 2026-12-24: اعتمد المالك AIM-03 لتقديم حزمة IMP-09 المحلية، مع استمرار IMP-08A وعدم تجاوز المصادقة أو التهيئة الآمنة. تُستكمل IMP-08B وIMP-08C وتكامل IMP-09 السحابي لاحقًا؛ IMP-10 يحتاج تفويضًا منفصلًا، ولا تُضاف مراحل جديدة.

- 2026-12-24: أضيف مدخل تشخيصي صريح لاكتشاف UID على Android دون اعتماد تلقائي، وفحص للجلسة المستعادة يتطلب تحديث الرمز ويعلّق الوصول السحابي عند انقطاع الشبكة. اختبار Google الفعلي وربط المالك والجهاز وقواعد الإنتاج ما زالت معلقة.

- 2026-12-24: أضيفت خدمة مصادقة Android أولية تعتمد Google وFirebase، تفصل اكتشاف UID عن اعتماده وتغلق الجلسة عند الرفض أو فشل الدخول. تتطلب حماية الإنتاج قواعد Firestore معتمدة واختبارات مصادقة وUID مالك معتمدًا؛ لم تكتمل IMP-08A.

- 2026-12-23: بموجب IMP08A-D01 فُعّلت Firestore API وأُنشئت قاعدة `(default)` المجانية الوحيدة بإصدار Standard في `europe-west1` بعد جرد فارغ مكتمل؛ بقيت الفوترة معطلة وغير مرتبطة. قواعد الأمان والمصادقة وربط Android لم تكتمل.

- 2026-12-23: قبل المالك IMP07-D01 وIMP-07 وIMP-08 وأغلق M3 وAIM-01-A ضمن حدود الأدلة، وفوّض AIM-01-B دون قبول مسبق لـM4. تبقى AC11 على واجهة الإنتاج وAC12 وAC23 وIMP03-D01 والتغطية الأخرى غير المثبتة معلقة.

- 2026-12-23: اعتمد المالك AIM-01 ودفعة التنفيذ المحلية IMP-07 ثم IMP-08؛ كان تفويض الدفعات اللاحقة معلقًا حتى القرار أعلاه.
- 2026-12-23: اعتمد المالك IMP07-D01 الخيار A لمعالجة التصحيح عند تناقض الساعة؛ تفاصيل القرار في سجل المهام المكتملة.
- 2026-12-23: اعتمد المالك AIM-02 لنشر نقاط حفظ مرحلية مختبرة مع زيادة PATCH لكل نقطة وفق قرار المالك اللاحق أو اعتبارها قبولًا.

## 1.28.73+1 - 2026-12-23

- Owner corrected commit naming: removed the separate C-number, renumbered the nine commits after `62afcf6` as `1.28.64` through `1.28.72`, and required one PATCH increment per future commit. The earlier history remains unchanged. Android acceptance remains at `1.28.63+1`.

## 1.28.64+1 - 2026-12-23

- Adopted **COMMIT-NUMBERING-01** after transition commit `62afcf69860f16a20ef2dc17d920552f2405a424`: new Git commit subjects use `C<SEQUENCE> | vMAJOR.MINOR.PATCH: short description` starting at `C0075`, derived from complete linear Git history with no manual counter and no history rewrite. Updated `scripts/check_commit_version.py`, `scripts/check_commit_version_test.py` (13/13; 27/27 total Python script suite), and active project rules/skills.
- Recorded owner acceptance of **[IMP06-R01](TODO/99_COMPLETED.md#imp06-r01--owner-accepted)** (`F01`–`F02` FIXED, `F03`–`F04` VERIFIED), **[IMP-06 closure](TODO/99_COMPLETED.md#imp06-closure)**, and **[Milestone M2 closure](TODO/99_COMPLETED.md#m2-closure)** (`7/14` stages, `50%`).
- Administrative repository version only: accepted physical Android version remains **`1.28.63+1`**; `1.28.64+1` was not rebuilt or installed. `AC03/04/06/07/08` remain **PARTIAL**. `IMP03-D01` remains **PENDING — DEFERRED TO IMP-10**. `IMP-07` is not started or authorized.

## 1.28.63+1 — IMP06-R01 verification in progress

- Hardened future-week evaluation and added owner-authorized exact `mL`/`L`, `m`/`km`, and duration conversion while preserving original storage units. Local tests and isolated Android integration passed; an in-place update preserved installation identity and local data. Cold launch and visual verification remain pending.

## 1.28.62+1 — IMP-06 verification in progress

- Added daily recording, derived Strict evaluation and weekly quotas on the existing nine-table schema, with atomic local outbox operations and durable retries. See [architecture](docs/09_ARCHITECTURE.md#imp-06--implementation-and-verification-in-progress) and [acceptance limits](TODO/IMP06_ACCEPTANCE_MATRIX.md).
- Automated tests and final Android prod/Web builds passed; physical Android verification and owner acceptance remain pending. IMP03-D01 remains deferred to IMP-10, M2 remains open and IMP-07 has not started.


## Owner acceptance — 2026-12-23

- Owner accepted and closed [IMP-05 and IMP05-R01](TODO/99_COMPLETED.md#imp05-closure), including the historical isolated Android verification and database preservation evidence. IMP-05 is COMPLETED — OWNER ACCEPTED; IMP05-R01 is VERIFIED — OWNER ACCEPTED.
- Six of 14 phases are complete (42.9% by phase count). M2 remains open; IMP-06 and later phases have not started. IMP03-D01 remains deferred to IMP-10.
## 1.28.60+1 - 2026-12-23

- Verified [IMP05-R01](docs/11_TESTING.md#imp05-r01) on physical Redmi Note 8 Pro (Android 11 / API 30 / ARM64). Installed `app-prod-debug.apk` (`com.saoudi.thawabiti`) via `adb install -r`, confirmed cold launch and local DB creation, and ran `scripts/run_android_integration.py` (`--flavor integration`, `com.saoudi.thawabiti.integration`) passing **3/3** while preserving `com.saoudi.thawabiti` unchanged (`userId`, `firstInstallTime`, version, and SQLite/WAL digest).
- Extended `scripts/run_android_integration.py` to include SQLite sidecar files (`*.sqlite-wal`, `*.sqlite-shm`, `*.sqlite-journal`) sorted deterministically in its in-memory digest check.
- Local regression checks passed: Python `18/18`, `flutter analyze` `0` issues, Flutter VM `148/148`, Flutter Chrome `88` passed (`7` native groups skipped). Status: `IMP05-R01 — VERIFIED`, `IMP-05 — AWAITING OWNER ACCEPTANCE`, `M2 — OPEN`, `IMP-06 — NOT STARTED`.

## 1.28.59+1 - 2026-12-23

- Implemented [IMP05-R01](docs/11_TESTING.md#imp05-r01) to permanently isolate Android integration tests under `com.saoudi.thawabiti.integration` (`--flavor integration`) with distinct labels (`Thawabiti Integration` / `ثوابتي اختبارات`), preserving the personal app under `com.saoudi.thawabiti` (`--flavor prod`).
- Added `scripts/run_android_integration.py` and its unit tests (`scripts/run_android_integration_test.py`) to enforce `--flavor integration` and verify pre/post package identity and local SQLite digest invariance without printing personal data.
- Verified 18/18 Python script tests and both `1.28.59+1` APK builds (`prod` and `integration`) with `aapt` and `apksigner`. Physical phone re-installation and isolated run verification remain pending while the phone is disconnected.

## 1.28.58+1 - 2026-12-23

- Implemented [IMP-05 scheduling and eligibility](docs/09_ARCHITECTURE.md#imp-05) with Pure Dart `ScheduleResolver`, original criteria lookup, deterministic lifecycle history resolution, current-day protection, `TimeTarget` opportunity checks, Saturday-anchored weekly quota derivation, bounded read-only future preview, and atomic repository snapshot refresh via `scheduleProvider`.
- Verified [Pure Dart VM/Chrome (84/84), Flutter VM (148/148), Flutter Chrome (88 passed, 7 native skipped), Android Debug and Web builds, and isolated Android SQLite integration tests (3/3)](docs/11_TESTING.md#imp-05). Preserved schema 1, IMP04-R01, branding assets and Zero-Cost policy.
- Status: `IMP-05 — IMPLEMENTED — AWAITING VERIFICATION / OWNER ACCEPTANCE`. M2 remains open; IMP-06 has not started. Real offline verification remains pending for IMP-10.

## 1.28.57+1 - 2026-12-23

- Closed [IMP-04](TODO/99_COMPLETED.md#imp04-closure) after owner acceptance of the implementation and IMP04-R01. Verified both Android updates on Redmi with unchanged local data.
- Applied the supplied Thawabiti icons to Android and the Web preview. M2 remains open.

## 1.28.56+1 - 2026-12-23

- Fixed [IMP04-R01](docs/11_TESTING.md#imp04-r01). Confirming cancellation later on the same logical day succeeds while the previewed criteria version remains unchanged and future. Receipt and schema 1 stay compatible.

## 1.28.55+1 - 2026-12-23

- Implemented [IMP-04 local constants and criteria management](docs/09_ARCHITECTURE.md#imp-04), including activation previews, protected version history, one future change and durable retries on schema 1.
- Verified [Android and Web builds, automated tests and isolated Android persistence](docs/11_TESTING.md#imp-04). Owner acceptance and M2 remain open. Physical offline verification remains pending for IMP-10.

## 1.28.54+1 - 2026-12-23

- Closed IMP-03 and M1 by owner decision [IMP03-D01](TODO/99_COMPLETED.md#imp03-d01). Android acceptance remains 6/7 on `1.28.52+1`. Real offline verification is [pending and required in IMP-10](TODO/06_TESTING.md#imp-10).
- Administrative update from `1.28.53+1` only. No build, installation or phone test. IMP-04 remains unauthorized.

## 1.28.53+1 - 2026-12-23

- Administrative record of [IMP-03 phone verification](docs/11_TESTING.md#imp-03) on 1.28.52+1. Six checks passed, including isolated SQLite reopen. Restored the original APK. Physical offline verification and owner acceptance remain pending. No build or installation of 1.28.53+1.

## 1.28.52+1 - 2026-12-23

- Implemented [IMP-03 local storage](docs/08_DATABASE.md#imp-03) with nine strict Drift/SQLite tables, private Android storage, safe startup and transactional schema creation. Added Arabic and English opening and failure messages. Web stays synthetic.
- Mapped IMP-02 facts without changing the domain. Preserved exact measurements, atomic local outbox operations, durable device identity, ordering and accepted boundaries. No cloud sync or permanent deletion workflow.
- [Verification](docs/11_TESTING.md#imp-03) passed on Fedora including 35 native storage tests, Android Debug packaging and Web build. Physical Android, real offline verification and owner acceptance remain pending. M1 is open. IMP-04 has not started.

## 1.28.51+1 - 2026-12-23

- Updated the [verification procedure](.agents/skills/verify-changes/SKILL.md) to preserve Wi-Fi and hotspot connectivity during testing. Recorded the separate [offline restart check](docs/11_TESTING.md#imp-02) on Debug `1.27.49+1`. This administrative update leaves the installed APK unchanged.

## 1.28.50+1 - 2026-12-23

- Closed IMP-02 after the owner [confirmed 4/4 Android checks](docs/11_TESTING.md#imp-02) on Debug `1.27.49+1`, including reopening offline. ChatGPT separately accepted the domain and logical-time source within scope.
- Administrative version only. No build or installation. M1 remains open and IMP-03 awaits explicit owner authorization.

## 1.27.49+1 - 2026-12-22

- Corrected only the logo commit prefix from v1.27.49 to v1.27.48 (`8fa940e` → `3f2543b`) to match its manifest. Preserved all files, metadata and ancestry. The correction consumed no application version.
- Implemented the [IMP-02 Pure Dart foundation](docs/09_ARCHITECTURE.md#imp-02) with six immutable entities, validated measurement and recurrence values, a fixed UTC+1 calendar, an injectable clock and monotonic local closure. The greeting, Firebase defaults and approved specifications are unchanged.
- Added 37 domain tests. The existing locked `test` package is now a direct development dependency. [Automated checks and both builds passed](docs/11_TESTING.md#imp-02). IMP-02 remains BLOCKED pending the physical Android smoke check. M1 remains open. IMP-03 has not started.

## 1.27.48+1 - 2026-12-22

- Extended the [Git version rule](.agents/rules/git-workflow.md#commit-message-format) to all commits since Flutter setup at the owner's request. Each subject uses the version in its own `app/pubspec.yaml`, excluding the Android build number. Added a read-only check for the index, individual commits and branch history.
- Corrected 48 prefixes in the range `bf0945d` through `4e7f176` (now `7bc5f74` through `e8ac0f0`). The last subject already matched. The five earlier commits predate the manifest. All historical file trees, authors, committers, timestamps and descriptions are unchanged.
- Updated current documentation links to the same files in the rewritten history. Preserved the design archive, original test evidence and specification revisions.

## 1.27.47+1 - 2026-12-22

- The owner corrected the Git prefix rule introduced in 1.27.46+1. Starting with this commit, use `vMAJOR.MINOR.PATCH: short description` from the commit's own `app/pubspec.yaml`. Keep `+BUILD` in the manifest for Android distribution. The separate commit counter remains retired.
- Updated the agent instructions and the commit and release procedures. Version calculations, document revisions and historical commits are unchanged. IMP-01 remains completed and IMP-02 has not started.

## 1.27.46+1 - 2026-12-22

- Owner-approved unified commit version: the full `app/pubspec.yaml` version, including `+BUILD`, is the mandatory `vVERSION: description` prefix of every new Git commit. Retired the independent commit counter and updated the agent rules and scoped commit/release procedures. The new policy applies to this commit onward; historical commits are not rewritten.
- Administrative change only: application source, dependencies, Android resources, approved specifications and IMP-01 acceptance are unchanged. IMP-02 remains unauthorized. No application build or device test was performed.

## 1.27.45+1 - 2026-12-22

- [IMP-01 — COMPLETED](TODO/99_COMPLETED.md#imp-01-closure). The project owner passed [all seven physical acceptance checks](docs/11_TESTING.md#imp-01) on the **1.27.44+1** Debug APK on Redmi Note 8 Pro, Android 11, including the launcher name. This closes IMP01-D01 through IMP01-D05.
- 1.27.45+1 records administrative closure only. Only the version field changed in the app. No new build or device test was performed. M1 and AC01–AC28 remain open. IMP-02 has not started and awaits explicit owner authorization.

## 1.27.44+1 - 2026-12-22

- IMP01-D01 — Track `app/pubspec.lock`. Both normal and enforced dependency resolution preserved all 76 packages and the original lockfile hash.
- IMP01-D02 — Assigned Firestore Standard creation and verification, Android registration, configuration and initialization testing to [IMP-08A](TODO/01_SETUP.md#imp-08a), alongside ownership, Spark and billing rechecks, authentication and security. No cloud changes or new live checks. Android initialization remains disabled by default and Web remains synthetic.
- IMP01-D03 — At this commit IMP-01 was **BLOCKED** pending the [six physical checks and launcher name verification](docs/11_TESTING.md#imp-01) on the corrected APK. The owner's earlier result covered 1.27.42+1 only.
- IMP01-D04 — Replaced the Android launcher label `app` with native resources for ثوابتي (Arabic) and Thawabiti (English and default). Preserved `com.saoudi.thawabiti`, build 1 and Flutter session localization.
- IMP01-D05 — Updated the roadmap to 1.1.0 for stage responsibilities and acceptance, and the detailed design to 1.0.1 for implementation references. Recorded the [five owner decisions](TODO/99_COMPLETED.md#imp-01-final). Specification 4.0.0 and AC01–AC28 are unchanged. IMP-02 has not started.
- Analysis, three tests on each of the VM and Chrome, and both builds passed on Fedora. Android tools confirmed both launcher labels, version 1.27.44, build 1, minimum SDK 24, MainActivity and the v2 signature. No physical Android device was connected for the corrected build.

## 1.27.43+1 - 2026-12-22

- [v1.27.43](https://github.com/AbderrahmaneSAOUDI/Thawabiti/commit/88051a3586f96a36f7a7ad4773855df55850b342) recorded the project owner's physical tests of **1.27.42+1** on Redmi Note 8 Pro, Android 11. All six passed for `com.saoudi.thawabiti` (installation, crash-free launch, Arabic greeting, RTL direction, close and reopen, and launch in airplane mode).

## 1.27.42+1 - 2026-12-22

- IMP-01 (BLOCKED). Added the Riverpod bootstrap, centered Material 3 greeting and generated Arabic RTL / English LTR localization. Language selection lasts for the current session. No settings, domain logic or persistence yet.
- Set the owner-selected Android ID and namespace to `com.saoudi.thawabiti`. Updated the Android Gradle and Kotlin plugins to the minimums enforced by Flutter 3.50.2. Kept build number 1.
- Created the owner-approved Firebase project `thawabiti-personal` without billing. Verified ownership and unlinked billing. Firestore is disabled, so its Standard edition could not be verified. The optional Android Firebase Core bootstrap remains disabled. Web stays synthetic.
- Verified analysis, three widget tests on both the VM and Chrome, the Web build and the signed Android debug APK. See [setup checks](TODO/01_SETUP.md#imp-01) for platform evidence. Physical Android launch and AC01–AC28 were pending at this commit.

## 1.27.41+1 - 2026-12-22

- Consolidated the owner-authorized specification 4.0.0, unified SDD, nine-table design, TRSP and backup/recovery design, 14 stages/6 milestones and AC01–AC28. Preserved 70 historical consolidated IDs (49 unchanged rules, 21 scope-aligned), added 35 rules; historical CSDR/CSDD individual texts remain missing and engineering verification is deferred to authorized stages. Verified current Spark limits from official sources and aligned the foundational overview/vision references with the approved Daily Constants cloud scope (other systems unchanged). IMP-00 documentation baseline established; no IMP-01 or application implementation.
- Verified the original version helper by matching Git blob 103dfc80c40c45dff4a1e111ea9a459bbcbfecdd; preview, completion and repeated completion with a stable request ID returned 1.27.41+1 in an isolated fixture. Applied only the version line to the remote manifest. Antigravity's local completion receipt and working tree are not available to the connector.

## 1.27.40+1 - 2026-12-22

- Preserved the owner's recovered IMP-00 design archive and available final prompt byte-for-byte as a non-normative reference in docs/16_DAILY_CONSTANTS_DESIGN_ARCHIVE.md. Updated the recovery log and open task. Individual CSDR/CSDD decisions and complete final specification/design/acceptance sources are still missing; IMP-00 remains blocked. No application code, dependencies, Firebase setup, approved specification, or acceptance criteria changed.
- Calculated the manifest version from the repository's Berlin calendar rule (27 days since 2026-11-25, patch 39 to 40, build unchanged). Original local helper execution and workspace completion receipt are unavailable in the connector workflow.

## 1.23.39+1 - 2026-12-18

- Recorded the IMP-00 source audit and blocker, verified official Firebase Spark limits, and identified the 3.0.0/cloud-scope conflict without changing approved requirements. IMP-00 remains open; full prior design and prompt must be recovered. No code, dependency, Firebase setup, acceptance matrix or specification change; IMP-01 not started.
- Verified the repository version helper (matching Git blob) with a temporary manifest fixture and repeated completion ID; applied its 1.23.39+1 result to the remote manifest. The Antigravity workspace receipt and local Git state are unavailable to the connector; only remote task-owned paths are committed.

## 1.23.38+1 - 2026-12-18

- Recorded owner-approved Zero-Cost & No-Billing Policy and Offline-First + Cloud Sync scope; updated agent constraints, README, roadmap and task records. IMP-00 remains pending; specification 3.0.0 unchanged pending consolidation into 4.0.0. No application source, dependencies or Firebase configuration changed.
- Version calculated from Berlin calendar (23 days) and one patch increment; local version helper and receipt unavailable in connector workflow.

## 1.23.37+1 - 2026-12-18

- Recorded owner-approved SDD-04-J–P Liquid Glass-inspired UI and Arabic/English localization requirements in the existing UI design document; updated project references, roadmap, tasks and planned AC15 checks before IMP-00. Specification 3.0.0, domain rules, application source and dependencies unchanged. IMP-00 and feature tests remain pending.
- Version calculated from Berlin calendar (23 days) and one patch increment; local Antigravity version-helper execution and receipt unavailable in connector workflow.

## 1.22.36+1 - 2026-12-17

- Approved Daily Constants specification 3.0.0 after owner TSR/PUSR approval: 70 consolidated rules, traceability for 1,011 historical rules, 15 acceptance scenarios. Supersedes conflicting 2.6.0 decisions; updates task lists, prompts, code map, roadmap and historical review status. Preserves existing application source and dependencies; no implementation or feature tests.
- Application version advanced from 1.22.35+1 according to the Berlin calendar (22 days) and one patch increment. Local Antigravity completion receipt and version-helper execution are unavailable in this connector workflow.

## 1.20.34+1 - 2026-12-15

- Recorded owner-approved IDR-07 (65 rules) in specification 2.6.0; preserved all prior rules, including TD-10-R24. Seven findings resolved in design; 16 remain. No implementation or feature tests.
- Version calculated according to the Berlin calendar and patch increment; local version helper and Antigravity receipt unavailable in this connector workflow.

## 1.19.33+1 - 2026-12-14

- Recorded owner-approved IDR-06 (MeasurementAwareCompletionEntries, C1–C9, Q1, T4, D1, H1, 60 rules) in specification 2.5.0. Preserved prior rules and MVP scope. Six findings resolved in design; 17 remain. No implementation or feature tests.
- Version calculated from Berlin date and prior manifest; local version helper execution and receipt unavailable in this connector workflow.

## 1.19.32+1 - 2026-12-14

- Recorded owner-approved IDR-05 (ExplicitStartDateActivation, C1–C8, P1, B3, E2 and H2, 60 rules) in specification 2.4.0. Preserved prior rules and MVP scope. Five findings resolved in design; 18 remain. No implementation or feature tests.
- Version calculated from Berlin date and prior manifest; local version helper execution and receipt unavailable in this connector workflow.

## 1.19.31+1 - 2026-12-14

- Recorded owner-approved IDR-04 (DeferredWeekBoundaryTransition, C1–C6, S1 and V2, 50 rules) in specification 2.3.0. Preserved prior rules and MVP scope. Four findings resolved in design; 19 remain. No implementation or feature tests.
- Version calculated from Berlin date and prior manifest; local version helper execution and receipt unavailable in this connector workflow.

## 1.19.30+1 - 2026-12-14

- Recorded owner-approved IDR-03 (DeferredBoundaryTransition, C1–C5 and C2a, 50 rules) in specification 2.2.0. Preserved prior rules and MVP scope. Three findings resolved in design; 20 remain. No implementation or feature tests.
- Version calculated from Berlin date and prior manifest; local version helper receipt unavailable in this connector workflow.

## 1.19.29+1 - 2026-12-14

- Recorded owner-approved IDR-02 (OwnershipAwareHybridDeletion, C1–C4, 50 rules) and conceptual ownership matrix in specification 2.1.0. Preserved all prior rules and retention-cycle retry safety. Both P0 findings resolved in design; 21 findings remain. No Flutter code or feature tests changed.
- Version calculated from the Berlin calendar date and prior manifest; local version helper receipt not available in this connector workflow.

## 1.19.28+1 - 2026-12-14

- Recorded owner-approved IDR-01 (C + C2 + C3, 40 rules) in Daily Constants specification 2.0.0. Reconciled trash expiration and restoration with verified elapsed time; preserved offline operation and MVP scope. Review remains open (22 findings). No Flutter code or feature tests changed.
- Verified version helper preview, completion and replay in an isolated workspace with matching script blob.

## 1.18.27+1 - 2026-12-13

- Recorded the initial [Integrated Design Review](docs/14_INTEGRATED_DESIGN_REVIEW.md) of the approved Daily Constants specification 1.20.0, covering all 15 product decisions and 636 technical rules. Classified 23 findings; owner resolutions and review closure remain pending. Updated task records and code-map status. No approved rule or Flutter code changed.
- Verified prompt version helper preview, completion and same-ID replay against an isolated manifest using the matching source blob. Feature implementation and acceptance tests remain pending.

## 1.18.26+1 - 2026-12-13

- Recorded owner approval of [TD-20 — LifecycleAwareDeferredReminders + BestEffortLocalScheduling](docs/03_DAILY_CONSTANTS.md#td-20), including C2 and TD-20-R01–R40, in specification revision 1.20.0. Reminders remain deferred; defined future lifecycle integration, local best-effort scheduling, permissions, reconciliation and privacy. Preserved Balanced MVP scope.
- Completed the approval register for TD-01–TD-20 (636 rules) and verified its structure. Updated the architecture map and task records; integrated design review, detailed design, implementation and acceptance tests remain pending. Verified version helper preview, completion and same-ID replay with the matching source blob in an isolated workspace. No dependencies installed or Flutter code changed.

## 1.18.25+1 - 2026-12-13

- Recorded owner approval of [TD-19 — DeterministicChronologicalCatchUp + LastKnownZoneUntilObservation](docs/03_DAILY_CONSTANTS.md#td-19), including C2 and TD-19-R01–R52, in specification revision 1.19.0. Defined ordered offline reconciliation, observed versus inferred temporal context, independent deadlines, durable checkpoints and retry safety. Updated the architecture map. Preserved Balanced MVP scope.
- Updated task and approval records; TD-20 and implementation remain pending. Verified version helper preview, completion and same-ID replay with the matching source blob in an isolated workspace. No dependencies installed or Flutter code changed.

## 1.18.24+1 - 2026-12-13

- Recorded owner approval of [TD-18 — PlatformAwareLocalPersistence](docs/03_DAILY_CONSTANTS.md#td-18), including TD-18-R01–R40, in specification revision 1.18.0. Defined native Android persistence, safe Web storage capability handling, local WebAssembly assets, test data isolation and independent Android acceptance. Updated the architecture map. Preserved Balanced MVP scope.
- Updated task and approval records; TD-19 and implementation remain pending. Verified version helper preview, completion and same-ID replay with the matching source blob in an isolated workspace. No dependencies installed or Flutter code changed.

## 1.18.23+1 - 2026-12-13

- Recorded owner approval of [TD-17 — PragmaticFeatureFirstArchitecture + Riverpod](docs/03_DAILY_CONSTANTS.md#td-17), including S3 and TD-17-R01–R50, in specification revision 1.17.0. Defined feature-first layering, practical MVVM, domain independence, state management, dependency injection, reliable commands and testability. Updated the code map to distinguish approved design from the unimplemented scaffold.
- Updated task and approval records; TD-18 and implementation remain pending. Verified version helper preview, completion and same-ID replay using the matching source blob in an isolated workspace. No dependencies installed or Flutter code changed.

## 1.18.22+1 - 2026-12-13

- Recorded owner approval of [TD-16 — DriftRelationalPersistence](docs/03_DAILY_CONSTANTS.md#td-16), including TD-16-R01–R50, in specification revision 1.16.0. Selected SQLite and Drift; defined identity, exact numeric persistence, atomic transactions, ownership, migrations, and privacy. Preserved Balanced MVP scope.
- Updated task and approval records; TD-17 and implementation remain pending. Verified version helper preview, completion and same-ID replay with the matching source blob in an isolated workspace. No dependencies installed or Flutter code changed.

## 1.18.21+1 - 2026-12-13

- Recorded owner approval of [TD-15 — LifecycleAwareHistoricalReporting](docs/03_DAILY_CONSTANTS.md#td-15), including TD-15-R01–R37, in specification revision 1.15.0. Defined lifecycle-aware report inclusion, last-logical-day quota attribution, equal aggregation, derived-statistic invalidation and preservation of future exported snapshots. Preserved Balanced MVP scope.
- Updated task and approval records; TD-16 and implementation remain pending. Verified version helper preview, completion and same-ID replay using the matching source blob in an isolated workspace. The owner's local receipt ledger was not accessed. No Flutter code changed.

## 1.18.20+1 - 2026-12-13

- Recorded owner approval of [TD-14 — FixedElapsedTrashRetention](docs/03_DAILY_CONSTANTS.md#td-14), including TD-14-R01–R35, in specification revision 1.14.0. Defined fixed 720-hour retention, exclusive restoration cutoff, independent correction windows, observed expiration, atomic purge and retry behavior. Preserved Balanced MVP scope.
- Updated task and approval records; TD-15 and implementation remain pending. Verified version helper preview, completion and same-ID replay with the matching source blob in an isolated workspace. The owner's local receipt ledger was not accessed. No Flutter code changed.

## 1.18.19+1 - 2026-12-13

- Recorded owner approval of [TD-13 — LifecycleAwareQuotaContinuity](docs/03_DAILY_CONSTANTS.md#td-13), including TD-13-R01–R38, in specification revision 1.13.0. Preserved quota identity and original closing boundaries across lifecycle transitions, assigned quota streak ownership to its originating segment, and defined trash, restoration and pending lifecycle requests. Preserved Balanced MVP scope.
- Updated task and approval records; TD-14 and implementation remain pending. Verified version helper preview, completion and same-ID replay with the matching source blob in an isolated workspace. The owner's local receipt ledger was not accessed. No Flutter code changed.

## 1.18.18+1 - 2026-12-13

- Recorded owner approval of [TD-12 — EligibilitySetResolution](docs/03_DAILY_CONSTANTS.md#td-12), including TD-12-R01–R30, in specification revision 1.12.0. Defined distinct-day eligibility, exclusion unions, completion protection, and empty-quota classification. Preserved Balanced MVP scope.
- Updated task and approval records; TD-13 and implementation remain pending. Verified version helper preview, completion and same-ID replay using the matching source blob in an isolated test workspace. The owner's local receipt ledger was not accessed. No Flutter code changed.

## 1.18.17+1 - 2026-12-13

- Recorded owner approval of [TD-11 — ExplicitAbstinenceConfirmation](docs/03_DAILY_CONSTANTS.md#td-11), including TD-11-R01–R32, in specification revision 1.11.0. Defined explicit post-closure confirmation, distinct failure origins, and correction and quota behavior. Preserved Balanced MVP scope.
- Updated task and approval records; TD-12 and implementation remain pending. Calculated version using the matching original helper in an isolated test workspace; preview, completion and same-ID replay passed. The owner's local receipt ledger was not accessed. No Flutter code changed.

## 1.18.16+1 - 2026-12-13

- Recorded owner approval of [TD-10 — LogicalDayAnchoredTimeComparison](docs/03_DAILY_CONSTANTS.md#td-10), including TD-10-R01–R33, in specification revision 1.10.0. Defined logical-day target anchoring, minute boundaries, DST, travel exceptions, and historical correction. Preserved Balanced MVP scope.
- Updated task and approval records; TD-11 and implementation remain pending. Verified version helper preview, completion and same-ID replay with the matching source blob in an isolated environment. No Flutter code changed.

## 1.18.15+1 - 2026-12-13

- Recorded owner approval of [TD-09 — TypeAwareMeasurementValidation](docs/03_DAILY_CONSTANTS.md#td-09), including TD-09-R01–R33 and both compatibility matrices, in approved specification revision 1.9.0. Defined measurement domains, zero-target rules, compatible policies, precision, and historical validation. Preserved Balanced MVP scope.
- Updated task and approval records; TD-10 and implementation remain pending. Calculated the manifest version from the approved version rule; the local Python helper and receipt ledger were not executed in this GitHub-only operation. No Flutter code changed.

## 1.18.14+1 - 2026-12-13

- Recorded owner approval of [TD-08 — SafeBoundaryRecurrenceTransition](docs/03_DAILY_CONSTANTS.md#td-08), including TD-08-R01–R30, in approved specification revision 1.8.0. Defined safe effective boundaries, partial first quotas, historical criteria, and streak unit continuity. Preserved Balanced MVP scope.
- Updated task and approval records; TD-09 and implementation remain pending. Verified version helper preview, completion and same-ID replay in an isolated environment using the matching source blob. No Flutter code changed.

## 1.18.13+1 - 2026-12-13

- Recorded owner approval of [TD-07 — BestEligibleDaysAggregation](docs/03_DAILY_CONSTANTS.md#td-07), including TD-07-R01–R27, in approved specification revision 1.7.0. Defined best eligible daily credits for quota evaluation, equal obligation aggregation across periods and criteria versions, and equal constant aggregation. Preserved Balanced MVP scope.
- Updated task and approval records; TD-08 and implementation remain pending. Verified version helper preview, completion and same-ID replay in an isolated environment using the matching source blob. No Flutter code changed.

## 1.17.12+1 - 2026-12-12

- Recorded owner approval of [TD-06 — AvailableDaysQuotaAdjustment](docs/03_DAILY_CONSTANTS.md#td-06), including TD-06-R01–R22, in approved specification revision 1.6.0. Capped partial-period quotas by distinct eligible days while preserving original period boundaries and criteria. Preserved Balanced MVP scope.
- Updated task and approval records; TD-07 and implementation remain pending. Verified version helper preview, completion and same-ID replay in an isolated environment using the matching source blob. No Flutter code changed.

## 1.12.11+1 - 2026-12-07

- Recorded owner approval of [TD-05 — DualLevelQuotaCorrection](docs/03_DAILY_CONSTANTS.md#td-05), including TD-05-R01–R22, in approved specification revision 1.5.0. Defined separate day and quota correction windows and consistent derived reevaluation without reopening locked days. Preserved Balanced MVP scope.
- Updated task and approval records; TD-06 and implementation remain pending. Verified version helper preview, completion and same-ID replay in an isolated environment against the matching Git blob. No Flutter code changed.

## 1.12.10+1 - 2026-12-07

- Recorded owner approval of [TD-04 — FixedElapsedCorrectionWindow](docs/03_DAILY_CONSTANTS.md#td-04), including TD-04-R01–R20, in approved specification revision 1.4.0. Established the fixed 720-hour elapsed correction window from original period end with an exclusive deadline, retaining TD-01–TD-03 and Balanced MVP scope.
- Updated task and approval records; TD-05 and implementation remain pending. Verified version helper preview, completion and same-ID replay against a matching source blob in an isolated environment. No Flutter code changed.

## 1.12.9+1 - 2026-12-07

- Recorded owner approval of [TD-03 — DeterministicDSTResolution](docs/03_DAILY_CONSTANTS.md#td-03), including TD-03-R01–R17, in approved specification revision 1.3.0. Preserved TD-01, TD-02 and Balanced MVP scope.
- Updated task and approval records; TD-04 and implementation remain pending. Verified version helper preview, completion and same-ID replay in an isolated environment. No Flutter code changed.

## 1.12.8+1 - 2026-12-07

- Recorded owner approval of [TD-02 — AdaptiveDayTransition](docs/03_DAILY_CONSTANTS.md#td-02), including TD-02-R01–R15, in approved specification revision 1.2.0. Clarified planned active-period end versus immutable closed-period boundaries; retained TD-01 and Balanced MVP scope.
- Updated core task and approval records; TD-03 and implementation remain pending. Verified the version helper preview, completion, and replay in an isolated environment. No Flutter code changed.

## 1.6.7+1 - 2026-12-01

- Recorded owner approval of [TD-01 — HistoricalTemporalContext](docs/03_DAILY_CONSTANTS.md#td-01), including TD-01-R01–R13, in approved specification revision 1.1.0. Preserved all product decisions and Balanced MVP scope.
- Updated core task and approval records. TD-02 and feature implementation remain pending. No Flutter code changed.

## 1.5.6+1 - 2026-11-30

- Verified installation and the `Hello World` screen on a physical Android 11 phone using the previously built `1.5.4+1` debug APK.

## 1.5.5+1 - 2026-11-30

- Verified Flutter 3.47.9 and Dart 3.13.7 on the Windows 11 user PATH. `flutter analyze` reported no issues.
- Prepared the Windows Android command-line toolchain and verified a signed debug APK build. ADB detected an authorized physical Android phone before it disconnected. The `Hello World` launch check remains pending.
- Recorded the general requirements task for the approved Balanced MVP in technical planning.

## 1.5.4+1 - 2026-11-30

- Concluded the Daily Constants product discussion and recorded the project owner's approval of DC-D01 through DC-D15 and the Balanced MVP scope.
- Finalized the [official Daily Constants specification](docs/03_DAILY_CONSTANTS.md) at revision 1.0.0. Documented deferred and excluded behavior, 20 open technical design matters, and 20 pending MVP acceptance conditions.
- Updated the feature prompt, Daily Constants skill, agent instructions, and references in the approved foundation documents.
- Recorded TASK 04.2 and the staged development roadmap in the TODO files. The existing Flutter setup and pending device verification records are preserved.
- Advanced the Flutter manifest from `1.5.3+1` to `1.5.4+1` with the existing prompt version helper. No Daily Constants functionality was implemented.

## 1.2.2+1 - 2026-11-27

- Updated the Git workflow to require the existing prompt-version procedure before the final commit, and corrected the repository visibility reference while retaining personal-data protections.
- Inspected the available local workspaces and Git history; restoration of the approved foundation and Daily Constants documents remains pending because the previous source was not found. The Flutter scaffold and its initialization records remain intact.

## 1.2.1+1 - 2026-11-27

- Initialized the complete repository and future placeholder directory/file structure across `docs/`, `design/`, `scripts/`, and `app/`.
- Initialized the Flutter project inside `app/` (`android` and `web` platforms; `web` technically configured alongside Android without changing the Android-only product scope), replaced the default counter app with a minimal centered `Hello World` screen, and removed the sample counter test.
- Verified `flutter pub get`, `flutter analyze`, `flutter build web`, `flutter build apk --debug`, and a temporary `Hello World` widget test; physical Android device checks, Windows 11 verification, and Antigravity Stop hook activation remain pending.

## Unreleased

- 2026-12-24: أضيف مكوّن إدارة ثوابت متصل بالخدمة المحلية لإنشاء ثابت يومي بنعم/لا يبدأ غدًا وعرض الثوابت. لم يُربط بمدخل Android قبل توافر بوابة التهيئة وربط المالك؛ بقية أنواع الثوابت والعمليات لم تكتمل.

- Recorded the project owner's official approval of the project overview and vision at document revision 1.0.0, resolving the earlier pending foundation approval recorded below.
- Established project decision priorities and documented the unique project value proposition.
- Defined criteria, outcomes, and approval rules for evaluating new features.
- Established seven measurable project success targets pending verification.
- Added the official documentation lifecycle and owner approval rules to `AGENTS.md`.
- Reconciled the foundation backlog with repository evidence and prior verification records.

- Drafted the proposed Arabic Daily Constants methodology and product specification (revision 0.1.0), with all product decisions and owner approval pending.
- Drafted the project overview and vision and initialized the phased development backlog; owner approval is pending.

- Added project-specific agent rules, task skills, and a tested prompt-version helper. Antigravity Stop activation is pending.
