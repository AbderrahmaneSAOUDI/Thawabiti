# Completed

- [x] 2026-12-24 — Tested the portable agents kit on Fedora. Five packaging tests, seven skill validations, 38 project Python tests, analysis and 230 Flutter tests passed in the working tree. In an isolated trusted project Codex discovered the hook pending trust and Gemini loaded both startup paths. Verified 41 archived files against f4def15.
- [x] 2026-12-24 — Gemini CLI 0.72.1 loaded the project settings, AGENTS import and seven shared skills. Its planner and runner executed startup and resume locally on Fedora. 38 Python tests, 230 Flutter tests and analysis passed in the working tree. Usage fixtures only, no live model request.
- [x] 2026-12-24 — Verified local Codex counters and bounded map retrieval. IMP-08A search returned 1826 bytes vs 4238 with full matching lines. 35 Python tests, 228 Flutter tests and analysis passed on Fedora.
- [x] 2026-12-24 — Codex project configuration read back at 3500 tokens per tool output. Verified startup and resume commands directly, bounded output and failure status. 32 Python tests and 228 Flutter tests passed on Fedora, analysis clean. Automatic SessionStart awaits trust.
- [x] 2026-12-24 — Verified batched Git history reads on 111 commits and 11 isolated tests, including constant subprocess count.
- [x] 2026-11-26 — Drafted the proposed Arabic Daily Constants methodology and product specification (revision 0.1.0), added core feature tasks and backlog tracking. No original specialized reference was found in the searched workspace paths; business decisions and owner approval remain pending.

- [x] 2026-11-26 — Added four project rules, six validated skills, and the code and test maps. Verified the version helper with nine isolated tests on Windows. [Hook activation](01_SETUP.md) remains open.

- [x] 2026-11-26 - Drafted the project overview and vision and initialized the phased project backlog; foundation document approval remains pending.

- [x] 2026-11-27 — Completed the repository and placeholder feature scaffold, initialized Flutter inside `app/` (Android target with Web also technically configured without expanding product scope), replaced the default counter app with a minimal centered `Hello World` screen, removed the sample counter test, verified `flutter analyze`, `flutter build web`, `flutter build apk --debug`, and a temporary `Hello World` widget test, and updated the app version to `1.2.1+1`. Physical Android device, Windows 11, and Antigravity Stop hook checks remain open.

- [x] 2026-11-26 — Recorded the project owner's official approval of the project overview and vision, both revision 1.0.0. Established project decision priorities, documented the unique project value proposition, defined feature acceptance criteria, added seven measurable success targets that remain untested, established the official documentation lifecycle and approval rules, and reconciled the foundation backlog against the repository and prior verification records.

## TASK 04.2

سجل اعتماد المالك بتاريخ 2026-11-30. أكد صاحب المشروع صراحةً في طلب `TASK 04.2` بعنوان `Finalize and Approve the Daily Constants Specification` اعتماد DC-D01–DC-D15 ونطاق `BalancedMVP`، وفوّض إصدار أول [مواصفة رسمية للثوابت اليومية](../docs/03_DAILY_CONSTANTS.md) بالمراجعة `1.0.0`. اقتصر التفويض على التوثيق والتخطيط والتحقق والإصدار وGit.

- [x] إصدار المواصفة بحالة APPROVED وتوثيق نطاق Balanced MVP والقرارات المؤجلة أو المستبعدة.
- [x] تحديث برومبت الميزة والإحالات ومهارة الثوابت، وتوثيق 20 مسألة تصميم تقني، ونشر ترتيب المراحل المعلقة في [خارطة الطريق](../docs/12_ROADMAP.md).
- [x] اجتازت المواصفة فحص القرارات والروابط، ونجحت اختبارات أداة الإصدار التسعة. تقدّم إصدار التطبيق من `1.5.3+1` إلى `1.5.4+1` مرة واحدة. أعادت المحاولة بالمعرف نفسه النتيجة دون تعديل الملف.

تعذّر تشغيل `flutter analyze` من `app/` في بيئة Windows لهذه المهمة بسبب غياب الأمر `flutter`. يظل [التحقق من MVP](03_CORE_FEATURES.md#08-التحقق-وقبول-mvp) معلقًا. بقي التطبيق في حالة تهيئة Flutter، ولم تُنفّذ وظائف الثوابت اليومية.

## Windows development setup

- [x] 2026-11-30 — Installed Flutter 3.47.9 and Dart 3.13.7 on Windows 11, verified the user PATH, and ran `flutter analyze` from `app/` with no issues.
- [x] 2026-11-30 — Verified OpenJDK 17, Android SDK Platform 36, Build-Tools 36.0.0, and ADB detection and authorization of a physical Android 11 phone. The phone launch check is tracked in [Setup](01_SETUP.md).
- [x] 2026-11-30 — Built the Windows Android debug APK from application version `1.5.4+1` and verified its package metadata and signature. ADB showed no attached phone after the build, so runtime verification remains open.
- [x] 2026-11-30 — Installed debug APK `1.5.4+1` on a Redmi Note 8 Pro running Android 11. ADB reported a successful launch, and the foreground UI hierarchy contained `Hello World`.

## TD-01

- [x] 2026-12-01 — اعتمد صاحب المشروع صراحةً الخيار C — HistoricalTemporalContext والقواعد TD-01-R01 إلى TD-01-R13، بلا ملاحظات، وطلب تسجيل القرار والانتقال إلى TD-02.
- [x] روجع التوافق مع DC-D06 وDC-D07 وDC-D08 وDC-D13 ونطاق Balanced MVP؛ سُجل القرار في [المواصفة الرسمية](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#td-01) بالمراجعة 1.1.0. لا تغيير في قرارات المنتج؛ لا تنفيذ للميزة ولا اعتماد لـ TD-02.
- [x] تحقق حساب الإصدار 1.6.7+1 وإعادة المحاولة بالمعرف نفسه باستخدام نسخة مطابقة من أداة الإصدار في بيئة معزولة وملف إصدار تجريبي. لم يُفحص سجل الاستلام المحلي على جهاز المالك. اختبارات Flutter والميزة معلقة؛ لم تتغير شيفرة التطبيق.

## TD-02

- [x] 2026-12-07 — اعتمد صاحب المشروع صراحةً الخيار C — AdaptiveDayTransition والقواعد TD-02-R01 إلى TD-02-R15، بلا ملاحظات، وطلب تسجيل القرار وتحديث الإصدار وGit والانتقال إلى TD-03.
- [x] روجع التوافق مع DC-D06 وDC-D07 وDC-D13 وTD-01 ونطاق Balanced MVP؛ سُجل القرار في [المواصفة الرسمية](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#td-02) بالمراجعة 1.2.0. تظل نهاية الفترة الجارية قابلة للتكييف حتى الإغلاق، ثم تُصان حدودها التاريخية. لا تغيير في نطاق المنتج أو تنفيذ للميزة أو اعتماد لـ TD-03.
- [x] تحقق الإصدار 1.12.8+1 عبر المعاينة والإكمال وإعادة المحاولة بالمعرف نفسه في بيئة معزولة باستخدام نسخة من أداة الإصدار مطابقة لمعرف Git blob في المستودع وملف إصدار تجريبي. لم يُفحص سجل الاستلام على حاسوب المالك؛ Flutter غير متاح في بيئة التنفيذ، ولم تتغير شيفرة التطبيق أو تُنفذ اختبارات الميزة.

## TD-03

- [x] 2026-12-07 — اعتمد صاحب المشروع صراحةً الخيار C — DeterministicDSTResolution والقواعد TD-03-R01 إلى TD-03-R17، بلا ملاحظات، وطلب تسجيل القرار وتحديث الإصدار وGit والانتقال إلى TD-04.
- [x] روجع التوافق مع DC-D02 وDC-D06 وDC-D07 وTD-01 وTD-02 ونطاق Balanced MVP؛ سُجل القرار في [المواصفة الرسمية](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#td-03) بالمراجعة 1.3.0. لا تغيير في نطاق المنتج أو تنفيذ للميزة أو اعتماد لـ TD-04.
- [x] تحقق الإصدار 1.12.9+1 باستخدام نسخة من أداة الإصدار تطابق Git blob `103dfc80c40c45dff4a1e111ea9a459bbcbfecdd`، مع ملف إصدار تجريبي ومعاينة وإكمال وإعادة محاولة ناجحة بالمعرف نفسه بتاريخ 2026-12-07 في بيئة معزولة. لم يُفحص سجل الاستلام المحلي على حاسوب المالك. لم تتغير شيفرة Flutter؛ لم تُنفذ اختبارات الميزة أو تحليل Flutter لعدم توفره.

## TD-04

- [x] 2026-12-07 — اعتمد صاحب المشروع صراحةً الخيار C — FixedElapsedCorrectionWindow والقواعد TD-04-R01 إلى TD-04-R20، بلا ملاحظات، وطلب تسجيل القرار وتحديث الإصدار وGit والانتقال إلى TD-05.
- [x] روجع التوافق مع DC-D06–DC-D09 وDC-D13–DC-D14 وTD-01–TD-03 ونطاق Balanced MVP؛ سُجل القرار في [المواصفة الرسمية](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#td-04) بالمراجعة 1.4.0. لا تغيير في نطاق المنتج أو تنفيذ للميزة أو اعتماد لـ TD-05.
- [x] تحقق الإصدار 1.12.10+1 في بيئة معزولة باستخدام نسخة من أداة الإصدار طابقت Git blob `103dfc80c40c45dff4a1e111ea9a459bbcbfecdd`، وملف إصدار تجريبي، واختبار المعاينة والإكمال وإعادة المحاولة بالمعرف نفسه بتاريخ 2026-12-07. لم يُفحص سجل الاستلام على حاسوب المالك؛ لم تتغير شيفرة Flutter ولم تُنفذ اختبارات الميزة أو تحليل Flutter لعدم توفره.

## TD-05

- [x] 2026-12-07 — اعتمد صاحب المشروع صراحةً الخيار C — DualLevelQuotaCorrection والقواعد TD-05-R01 إلى TD-05-R22، بلا ملاحظات، وطلب تسجيل القرار وتحديث الإصدار وGit والانتقال إلى TD-06.
- [x] روجع التوافق مع DC-D03 وDC-D08–DC-D11 وDC-D13 وTD-01 وTD-04 ونطاق Balanced MVP؛ سُجل القرار في [المواصفة الرسمية](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#td-05) بالمراجعة 1.5.0. لا تغيير في نطاق المنتج أو تنفيذ للميزة أو اعتماد لـ TD-06.
- [x] تحقق الإصدار 1.12.11+1 في بيئة معزولة باستخدام نسخة من أداة الإصدار طابقت Git blob `103dfc80c40c45dff4a1e111ea9a459bbcbfecdd`، وملف إصدار تجريبي، ومعاينة وإكمال وإعادة محاولة ناجحة بالمعرف نفسه بتاريخ 2026-12-07. لم يُفحص سجل الاستلام المحلي على حاسوب المالك؛ لم تتغير شيفرة Flutter ولم تُنفذ اختبارات الميزة أو تحليل Flutter لعدم توفره.

## TD-06

- [x] 2026-12-12 — اعتمد صاحب المشروع صراحةً الخيار C — AvailableDaysQuotaAdjustment والقواعد TD-06-R01 إلى TD-06-R22، بلا ملاحظات، وطلب تسجيل القرار وتحديث الإصدار وGit والانتقال إلى TD-07.
- [x] روجع التوافق مع DC-D03 وDC-D09–DC-D13 وTD-04 وTD-05 ونطاق Balanced MVP؛ سُجل القرار في [المواصفة الرسمية](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#td-06) بالمراجعة 1.6.0. لا تغيير في نطاق المنتج أو تنفيذ للميزة أو اعتماد لـ TD-07.
- [x] تحقق الإصدار 1.17.12+1 بتاريخ 2026-12-12 في بيئة معزولة باستخدام نسخة من أداة الإصدار تطابق Git blob `103dfc80c40c45dff4a1e111ea9a459bbcbfecdd` وملف إصدار تجريبي؛ نجحت المعاينة والإكمال وإعادة المحاولة بالمعرف نفسه دون زيادة ثانية. لم يُفحص سجل الاستلام المحلي على حاسوب المالك؛ لم تتغير شيفرة Flutter ولم تُنفذ اختبارات الميزة أو تحليل Flutter لعدم توفره.

## TD-07

- [x] 2026-12-13 — اعتمد صاحب المشروع صراحةً الخيار C — BestEligibleDaysAggregation والقواعد TD-07-R01 إلى TD-07-R27، بلا ملاحظات، وطلب تسجيل القرار وتحديث الإصدار وGit والانتقال إلى TD-08.
- [x] روجع التوافق مع DC-D03 وDC-D05 وDC-D09–DC-D13 وTD-05 وTD-06 ونطاق Balanced MVP؛ سُجل القرار في [المواصفة الرسمية](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#td-07) بالمراجعة 1.7.0. لا تغيير في نطاق المنتج أو تنفيذ للميزة أو اعتماد لـ TD-08.
- [x] تحقق الإصدار 1.18.13+1 بتطبيق أداة الإصدار المطابقة لـ Git blob `103dfc80c40c45dff4a1e111ea9a459bbcbfecdd` على ملف إصدار تجريبي في بيئة معزولة، باستخدام لحظة 2026-12-13T14:37:00+01:00؛ نجحت المعاينة والإكمال وإعادة المحاولة بالمعرف نفسه. لم يُفحص سجل الاستلام المحلي على حاسوب المالك. لم تتغير شيفرة Flutter ولم تُنفذ اختبارات الميزة أو تحليل Flutter.

## TD-08

- [x] 2026-12-13 — اعتمد صاحب المشروع صراحةً الخيار C — SafeBoundaryRecurrenceTransition والقواعد TD-08-R01 إلى TD-08-R30، بلا ملاحظات، وطلب تسجيل القرار وتحديث الإصدار وGit والانتقال إلى TD-09.
- [x] روجع التوافق مع DC-D03 وDC-D11 وDC-D13 وTD-01–TD-07 ونطاق Balanced MVP؛ سُجل القرار في [المواصفة الرسمية](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#td-08) بالمراجعة 1.8.0. لا تغيير في نطاق المنتج أو تنفيذ للميزة أو اعتماد لـ TD-09.
- [x] تحقق الإصدار 1.18.14+1 باستخدام نسخة من أداة الإصدار تطابق Git blob `103dfc80c40c45dff4a1e111ea9a459bbcbfecdd`، وملف إصدار تجريبي في بيئة معزولة بتاريخ 2026-12-13 بتوقيت Europe/Berlin؛ نجحت المعاينة والإكمال وإعادة المحاولة بالمعرف نفسه. لم يُفحص سجل الاستلام المحلي على حاسوب المالك. لم تتغير شيفرة Flutter ولم تُنفذ اختبارات الميزة أو تحليل Flutter.

## TD-09

- [x] 2026-12-13 — اعتمد صاحب المشروع صراحةً الخيار C — TypeAwareMeasurementValidation والقواعد TD-09-R01 إلى TD-09-R33، بلا ملاحظات، وطلب تسجيل القرار وتحديث الإصدار وGit والانتقال إلى TD-10.
- [x] روجع التوافق مع DC-D02 وDC-D04 وDC-D05 وDC-D13 وTD-01 وTD-03 وTD-07 ونطاق Balanced MVP؛ سُجل القرار ومصفوفتا التوافق في [المواصفة الرسمية](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#td-09) بالمراجعة 1.9.0. لا تغيير في نطاق المنتج أو تنفيذ للميزة أو اعتماد لـ TD-10.
- [x] حُسب إصدار التطبيق 1.18.15+1 وفق قاعدة الإصدار وتاريخ 2026-12-13 في Europe/Berlin (18 يومًا من 2026-11-25، وزيادة PATCH مرة واحدة، مع حفظ MAJOR وBUILD). اقتصر التنفيذ على واجهة GitHub؛ روجع مصدر أداة الإصدار ولم تُشغّل أداة Python الأصلية أو سجل الاستلام المحلي في هذه المهمة. لم تتغير شيفرة Flutter ولم تُنفذ اختبارات الميزة أو تحليل Flutter.

## TD-10

- [x] 2026-12-13 — اعتمد صاحب المشروع صراحةً الخيار C — LogicalDayAnchoredTimeComparison والقواعد TD-10-R01 إلى TD-10-R33، بلا ملاحظات، وطلب تسجيل القرار وتحديث الإصدار وGit والانتقال إلى TD-11.
- [x] روجع التوافق مع DC-D02 وDC-D05–DC-D07 وDC-D13 وTD-01–TD-03 وTD-09 ونطاق Balanced MVP؛ سُجل القرار في [المواصفة الرسمية](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#td-10) بالمراجعة 1.10.0. لا تغيير في نطاق المنتج أو تنفيذ للميزة أو اعتماد لـ TD-11.
- [x] تحقق الإصدار 1.18.16+1 في بيئة معزولة بملف إصدار تجريبي ونسخة من أداة الإصدار تطابق Git blob `103dfc80c40c45dff4a1e111ea9a459bbcbfecdd`؛ نجحت أوامر preview وcomplete وإعادة complete بالمعرف نفسه مع --expect، دون زيادة ثانية. لم يُفحص سجل الاستلام أو حالة Git المحلية على حاسوب المالك؛ تم التحديث عبر GitHub. لم تتغير شيفرة Flutter ولم تُنفذ اختبارات الميزة أو تحليل Flutter.

## TD-11

- [x] 2026-12-13 — اعتمد صاحب المشروع صراحةً الخيار C — ExplicitAbstinenceConfirmation والقواعد TD-11-R01 إلى TD-11-R32، بلا ملاحظات، وطلب تسجيل القرار وتحديث الإصدار وGit والانتقال إلى TD-12.
- [x] روجع التوافق مع DC-D02 وDC-D04–DC-D06 وDC-D08–DC-D12 وTD-04–TD-07 وTD-09 ونطاق Balanced MVP؛ سُجل القرار في [المواصفة الرسمية](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#td-11) بالمراجعة 1.11.0. لا تغيير في نطاق المنتج أو تنفيذ للميزة أو اعتماد لـ TD-12.
- [x] حُقق الإصدار 1.18.17+1 عبر دالة prompt_version الأصلية بنسخة تطابق Git blob `103dfc80c40c45dff4a1e111ea9a459bbcbfecdd` في بيئة معزولة وملف إصدار تجريبي، مع لحظة اختبار من 2026-12-13 بتوقيت Europe/Berlin ومعرف ثابت خاص بالمهمة داخل البيئة المعزولة؛ نجحت المعاينة والإكمال وإعادة الإكمال مع expect دون زيادة ثانية. نُقلت قيمة الإصدار الناتجة إلى manifest المستودع. لم يتوفر معرف الإرسال الأصلي من Antigravity أو سجل الاستلام المحلي أو حالة Git على حاسوب المالك؛ تم التحديث عبر GitHub. لم تتغير شيفرة Flutter ولم تُنفذ اختبارات الميزة أو تحليل Flutter.

## TD-12

- [x] 2026-12-13 — اعتمد صاحب المشروع صراحةً الخيار C — EligibilitySetResolution والقواعد TD-12-R01 إلى TD-12-R30، بلا ملاحظات، وطلب تسجيل القرار وتحديث الإصدار وGit والانتقال إلى TD-13.
- [x] روجع التوافق مع DC-D04 وDC-D09–DC-D12 وTD-04–TD-07 وTD-11 ونطاق Balanced MVP؛ سُجل القرار في [المواصفة الرسمية](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#td-12) بالمراجعة 1.12.0. لا تغيير في نطاق المنتج أو تنفيذ للميزة أو اعتماد لـ TD-13.
- [x] حُقق الإصدار 1.18.18+1 بدالة prompt_version الأصلية من نسخة طابقت Git blob `103dfc80c40c45dff4a1e111ea9a459bbcbfecdd` في بيئة معزولة وملف إصدار تجريبي، مع لحظة اختبار 2026-12-13T14:37:00+01:00 ومعرف ثابت خاص بالمهمة في تلك البيئة؛ نجحت المعاينة والإكمال وإعادة الإكمال مع expect، وتحقق محتوى الملف دون زيادة ثانية. نُقلت القيمة الناتجة إلى manifest عبر GitHub. لم يتوفر معرف Antigravity الأصلي أو سجل الاستلام المحلي أو حالة Git على حاسوب المالك. لم تتغير شيفرة Flutter ولم تُنفذ اختبارات الميزة أو تحليل Flutter.

## TD-13

- [x] 2026-12-13 — اعتمد صاحب المشروع صراحةً الخيار C — LifecycleAwareQuotaContinuity والقواعد TD-13-R01 إلى TD-13-R38، بلا ملاحظات، وطلب تسجيل القرار وتحديث الإصدار وGit والانتقال إلى TD-14. تتضمن R20–R22 الخيار الفرعي C3 لملكية الحصة.
- [x] روجع التوافق مع DC-D03 وDC-D08 وDC-D11–DC-D14 وTD-05–TD-08 وTD-12 ونطاق Balanced MVP؛ سُجل القرار في [المواصفة الرسمية](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#td-13) بالمراجعة 1.13.0. لا تغيير في نطاق المنتج أو تنفيذ للميزة أو اعتماد لـ TD-14.
- [x] حُقق الإصدار 1.18.19+1 بتشغيل نسخة أداة الإصدار المطابقة لـ Git blob `103dfc80c40c45dff4a1e111ea9a459bbcbfecdd` في بيئة معزولة وملف إصدار تجريبي بتاريخ 2026-12-13 بتوقيت Europe/Berlin؛ نجحت preview وcomplete وإعادة complete مع --expect بالمعرف الثابت نفسه دون زيادة ثانية. نُقلت القيمة الناتجة إلى manifest عبر GitHub. لم يتوفر معرف Antigravity الأصلي أو سجل الاستلام المحلي أو حالة Git على حاسوب المالك. لم تتغير شيفرة Flutter ولم تُنفذ اختبارات الميزة أو تحليل Flutter لعدم توفره.

## TD-14

- [x] 2026-12-13 — اعتمد صاحب المشروع صراحةً الخيار C — FixedElapsedTrashRetention والقواعد TD-14-R01 إلى TD-14-R35، بلا ملاحظات، وطلب تسجيل القرار وتحديث الإصدار وGit والانتقال إلى TD-15.
- [x] روجع التوافق مع DC-D07 وDC-D08 وDC-D14 وTD-01 وTD-04 وTD-05 وTD-13 ونطاق Balanced MVP؛ سُجل القرار في [المواصفة الرسمية](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#td-14) بالمراجعة 1.14.0. لا تنفيذ للميزة أو اعتماد لـ TD-15.
- [x] حُقق الإصدار 1.18.20+1 في بيئة معزولة بتاريخ 2026-12-13 بتوقيت Europe/Berlin باستخدام نسخة أداة الإصدار المطابقة لـ Git blob `103dfc80c40c45dff4a1e111ea9a459bbcbfecdd` وملف إصدار تجريبي؛ نجحت أوامر preview وcomplete وإعادة complete مع --expect بالمعرف الثابت نفسه، وتحقق محتوى الملف دون زيادة ثانية. نُقلت النتيجة إلى manifest عبر GitHub. لم يتوفر سجل الاستلام المحلي أو معرف Antigravity الأصلي أو حالة Git على حاسوب المالك. لم تتغير شيفرة Flutter، ولم تُنفذ اختبارات الميزة أو تحليل Flutter لعدم توفره.

## TD-15

- [x] 2026-12-13 — اعتمد صاحب المشروع صراحةً الخيار C — LifecycleAwareHistoricalReporting والقواعد TD-15-R01 إلى TD-15-R37، بلا ملاحظات، وطلب تسجيل القرار وتحديث الإصدار وGit والانتقال إلى TD-16. تتضمن R15–R18 الخيار الفرعي C2 لإسناد الحصة إلى آخر يوم منطقي.
- [x] روجع التوافق مع DC-D08 وDC-D10 وDC-D11 وDC-D13 وDC-D14 وTD-01 وTD-07 وTD-08 وTD-13 وTD-14 ونطاق Balanced MVP؛ سُجل القرار في [المواصفة الرسمية](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#td-15) بالمراجعة 1.15.0. لا تنفيذ للميزة أو اعتماد لـ TD-16.
- [x] تحقق الإصدار 1.18.21+1 في بيئة معزولة بتاريخ 2026-12-13 بتوقيت Europe/Berlin؛ طابق git hash-object لأداة الإصدار Git blob `103dfc80c40c45dff4a1e111ea9a459bbcbfecdd`، ونجحت أوامر preview وcomplete وإعادة complete مع --expect بالمعرف الثابت نفسه على manifest تجريبي دون زيادة ثانية. نُقلت القيمة الناتجة إلى manifest المستودع عبر GitHub. لم يتوفر سجل الاستلام المحلي أو معرف Antigravity الأصلي أو حالة Git على حاسوب المالك؛ لم تتغير شيفرة Flutter ولم تُنفذ اختبارات الميزة أو تحليل Flutter لعدم توفره.

## TD-16

- [x] 2026-12-13 — اعتمد صاحب المشروع صراحةً الخيار C — DriftRelationalPersistence والقواعد TD-16-R01 إلى TD-16-R50، بلا ملاحظات، وطلب تسجيل القرار وتحديث الإصدار وGit والانتقال إلى TD-17.
- [x] روجع التوافق مع قيود AGENTS.md وlocal-data ومهارة database-migration وDC-D08 وDC-D13–DC-D15 وTD-01 وTD-07 وTD-09 وTD-13–TD-15 ونطاق Balanced MVP؛ سُجل القرار في [المواصفة الرسمية](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#td-16) بالمراجعة 1.16.0. لا اعتماد لـ TD-17 أو مخطط SQL نهائي أو تثبيت للمكتبات. تبقى وثيقة قاعدة البيانات ومهامها للتصميم التفصيلي والتنفيذ.
- [x] تحقق الإصدار 1.18.22+1 بتاريخ 2026-12-13 بتوقيت Europe/Berlin في بيئة معزولة وmanifest تجريبي؛ طابق git hash-object لأداة الإصدار Git blob `103dfc80c40c45dff4a1e111ea9a459bbcbfecdd`، ونجحت أوامر preview وcomplete وإعادة complete مع --expect بالمعرف الثابت نفسه وتحقق محتوى الملف. نُقلت النتيجة إلى manifest المستودع عبر GitHub. لم يتوفر معرف Antigravity الأصلي أو سجل الاستلام المحلي أو حالة Git على حاسوب المالك؛ لم تتغير شيفرة Flutter ولم تُنفذ اختبارات الميزة أو تحليل Flutter لعدم توفره.

## TD-17

- [x] 2026-12-13 — اعتمد صاحب المشروع صراحةً الخيار C — PragmaticFeatureFirstArchitecture مع الخيار الفرعي S3 — Riverpod والقواعد TD-17-R01 إلى TD-17-R50، بلا ملاحظات، وطلب تسجيل القرار وتحديث الإصدار وGit والانتقال إلى TD-18.
- [x] روجع التوافق مع AGENTS.md وflutter-quality وDC-D04 وDC-D06 وDC-D10–DC-D15 وTD-15 وTD-16 ونطاق Balanced MVP؛ سُجل القرار في [المواصفة الرسمية](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#td-17) بالمراجعة 1.17.0، وحُدثت خريطة الشيفرة لتمييز التصميم المعتمد عن التنفيذ غير الموجود. لا اعتماد لـ TD-18 أو تثبيت مكتبات أو إعادة هيكلة فعلية.
- [x] تحقق الإصدار 1.18.23+1 بتاريخ 2026-12-13 بتوقيت Europe/Berlin باستخدام نسخة أداة الإصدار المطابقة لـ Git blob `103dfc80c40c45dff4a1e111ea9a459bbcbfecdd` وmanifest تجريبي في بيئة معزولة؛ نجحت أوامر preview وcomplete وإعادة complete مع --expect بالمعرف الثابت نفسه وتحقق محتوى الملف دون زيادة ثانية. نُقلت القيمة إلى manifest المستودع عبر GitHub. لم يتوفر معرف Antigravity الأصلي أو سجل الاستلام المحلي أو حالة Git على حاسوب المالك؛ لم تتغير شيفرة Flutter ولم تُنفذ اختبارات الميزة أو تحليل Flutter لعدم توفره.

## TD-18

- [x] 2026-12-13 — اعتمد صاحب المشروع صراحةً الخيار C — PlatformAwareLocalPersistence والقواعد TD-18-R01 إلى TD-18-R40، بلا ملاحظات، وطلب تسجيل القرار وتحديث الإصدار وGit والانتقال إلى TD-19.
- [x] روجع التوافق مع AGENTS.md وlocal-data وDC-D14 وDC-D15 وTD-16 وTD-17 ونطاق Balanced MVP؛ سُجل القرار في [المواصفة الرسمية](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#td-18) بالمراجعة 1.18.0، وحُدثت خريطة الشيفرة لتمييز استراتيجية المنصات المعتمدة عن التنفيذ المعلق. لا اعتماد لـ TD-19 أو تثبيت مكتبات أو تغيير إعدادات المنصات.
- [x] تحقق الإصدار 1.18.24+1 بتاريخ 2026-12-13 بتوقيت Europe/Berlin في بيئة معزولة وmanifest تجريبي؛ طابق git hash-object لأداة الإصدار Git blob `103dfc80c40c45dff4a1e111ea9a459bbcbfecdd`، ونجحت أوامر preview وcomplete وإعادة complete مع --expect بالمعرف الثابت نفسه، وتحقق محتوى الملف دون زيادة ثانية. نُقلت القيمة إلى manifest المستودع عبر GitHub. لم يتوفر معرف Antigravity الأصلي أو سجل الاستلام المحلي أو حالة Git على حاسوب المالك؛ لم تتغير شيفرة Flutter ولم تُنفذ اختبارات الميزة أو تحليل Flutter لعدم توفره.

## TD-19

- [x] 2026-12-13 — اعتمد صاحب المشروع صراحةً الخيار C — DeterministicChronologicalCatchUp مع الخيار الفرعي C2 — LastKnownZoneUntilObservation والقواعد TD-19-R01 إلى TD-19-R52، بلا ملاحظات، وطلب تسجيل القرار وتحديث الإصدار وGit والانتقال إلى TD-20.
- [x] روجع التوافق مع DC-D06 وDC-D07 وDC-D12–DC-D15 وTD-01–TD-08 وTD-11–TD-18 ونطاق Balanced MVP؛ سُجل القرار في [المواصفة الرسمية](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#td-19) بالمراجعة 1.19.0، وحُدثت خريطة الشيفرة. لا تنفيذ للاستدراك أو اعتماد لـ TD-20.
- [x] تحقق الإصدار 1.18.25+1 بتاريخ 2026-12-13 بتوقيت Europe/Berlin باستخدام نسخة أداة الإصدار المطابقة لـ Git blob `103dfc80c40c45dff4a1e111ea9a459bbcbfecdd` وmanifest تجريبي في بيئة معزولة؛ نجحت أوامر preview وcomplete وإعادة complete مع --expect بالمعرف الثابت نفسه وتحقق محتوى الملف دون زيادة ثانية. نُقلت القيمة إلى manifest المستودع عبر GitHub. لم يتوفر معرف Antigravity الأصلي أو سجل الاستلام المحلي أو حالة Git على حاسوب المالك؛ لم تتغير شيفرة Flutter ولم تُنفذ اختبارات الميزة أو تحليل Flutter لعدم توفره.

## TD-20

- [x] 2026-12-13 — اعتمد صاحب المشروع صراحةً الخيار C — LifecycleAwareDeferredReminders مع الخيار الفرعي C2 — BestEffortLocalScheduling والقواعد TD-20-R01 إلى TD-20-R40، بلا ملاحظات، وطلب تسجيل القرار وتحديث الإصدار وGit ومراجعة اكتمال القرارات وتحديد الخطوة التالية دون بدء البرمجة.
- [x] روجع التوافق مع DC-D12–DC-D15 وTD-01–TD-03 وTD-13 وTD-14 وTD-16–TD-19 ونطاق Balanced MVP؛ سُجل القرار في [المواصفة الرسمية](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#td-20) بالمراجعة 1.20.0. التذكيرات مؤجلة؛ لا اعتماد لتنفيذها أو تثبيت مكتباتها أو صلاحياتها.
- [x] تحقق اكتمال سجل اعتماد القرارات العشرين وقواعدها الـ636 وتفرد معرفاتها وحفظ القواعد السابقة، ووجود قرارات المنتج الخمسة عشر وسجلات الاعتماد. حُدثت خريطة الشيفرة وTODO لتمييز اكتمال القرارات عن مراجعة الاتساق الشاملة والتصميم التفصيلي والتنفيذ المعلق. الخطوة التالية مراجعة التصميم المتكامل دون تنفيذ؛ لا اعتماد تلقائي لأي تغيير جوهري.
- [x] تحقق الإصدار 1.18.26+1 بتاريخ 2026-12-13 بتوقيت Europe/Berlin باستخدام نسخة أداة الإصدار المطابقة لـ Git blob `103dfc80c40c45dff4a1e111ea9a459bbcbfecdd` وmanifest تجريبي في بيئة معزولة؛ نجحت أوامر preview وcomplete وإعادة complete مع --expect بالمعرف الثابت نفسه وتحقق محتوى الملف دون زيادة ثانية. نُقلت القيمة إلى manifest المستودع عبر GitHub. لم يتوفر معرف Antigravity الأصلي أو سجل الاستلام المحلي أو حالة Git على حاسوب المالك؛ لم تتغير شيفرة Flutter ولم تُنفذ اختبارات الميزة أو تحليل Flutter لعدم توفره.

## Integrated Design Review

- [x] 2026-12-13 — إجراء جولة المراجعة التوثيقية الأولى لـ DC-D01–DC-D15 وTD-01–TD-20؛ تحقق 636 صف قاعدة متسلسلة وفريدة. سجلت 23 ملاحظة في [تقرير IN REVIEW](../docs/14_INTEGRATED_DESIGN_REVIEW.md). حسم المالك وإغلاق الملاحظات والتصميم التفصيلي والتنفيذ والاختبارات معلقة.
- [x] تحقق أداة الإصدار المطابقة لـ Git blob `103dfc80c40c45dff4a1e111ea9a459bbcbfecdd` على manifest تجريبي: preview وcomplete وإعادة complete بالمعرف نفسه أعادت 1.18.27+1 دون زيادة ثانية. لم تتوفر حالة Git المحلية أو معرف Antigravity وسجل استلامه. لا تغييرات برمجية أو اعتماد قواعد جديدة.

## IDR-01

- [x] 2026-12-14 — اعتماد صريح من صاحب المشروع: «اعتماد الخيار C — ConservativeTimeVerifiedRetention مع C2 — VerifiedElapsedTimeOnly وC3 — ManualResolutionOnUncertainty والقواعد IDR-01-R01 إلى IDR-01-R40». ملاحظاتي: لا توجد. توثيق [المواصفة 2.0.0](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#idr-01) وتحديث سجل المراجعة؛ لا تنفيذ برمجي أو اختبارات ميزة. اختير MAJOR لأن شرط الاستعادة والحذف تغير سلوكيًا. تحقق الإصدار في بيئة معزولة؛ سجل Antigravity المحلي غير متاح.

## IDR-02

- [x] 2026-12-14 — قرار المالك: اعتماد الخيار C — OwnershipAwareHybridDeletion مع C1 — ExplicitOwnershipMatrix وC2 — RestrictedSharedDataDeletion وC3 — TwoPhaseDurableDeletion وC4 — TransactionalDerivedInvalidation والقواعد IDR-02-R01 إلى IDR-02-R50. ملاحظاتي: لا توجد. [المواصفة 2.1.0](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#idr-02). حُفظ نص القواعد وتسميات المالك مع بيان التكافؤ وعدم إسقاط ضمانات الدورة. لا تنفيذ. إصدار MINOR لإضافة تصميم متوافق.

## IDR-03

- [x] 2026-12-14 — قرار المالك: اعتماد الخيار C — DeferredBoundaryTransition مع C1 — NextLogicalDayActivation وC2 — SingleBridgingLogicalDay وC2a — UnrestrictedTransition وC3 — ReplaceablePendingBoundaryChange وC4 — HistoricalBoundaryVersioning وC5 — DeterministicBoundaryTransitionOrdering والقواعد IDR-03-R01 إلى IDR-03-R50. ملاحظاتي: لا توجد. [المواصفة 2.2.0](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#idr-03). إصدار MINOR لاستكمال فجوة تصميمية دون تعديل القواعد السابقة. لا تنفيذ.

## IDR-04

- [x] 2026-12-14 — قرار المالك: اعتماد الخيار C — DeferredWeekBoundaryTransition مع C1 — NextOriginalWeekEndActivation وC2 — SingleShortBridgingWeek وC3 — AvailableDaysTransitionQuota وC4 — ReplaceablePendingWeekChange وC5 — HistoricalWeekCalendarVersioning وC6 — DeterministicCombinedBoundaryOrdering وS1 — EqualQuotaUnit وV2 — IndependentWeekCalendarVersion والقواعد IDR-04-R01 إلى IDR-04-R50. ملاحظاتي: لا توجد. [المواصفة 2.3.0](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#idr-04). إصدار MINOR لاستكمال فجوة تصميمية دون تعديل القواعد السابقة. لا تنفيذ.

## IDR-05

- [x] 2026-12-14 — قرار المالك: اعتماد الخيار C — ExplicitStartDateActivation مع C1 — NextLogicalDayDefault وC2 — ExplicitSameDayActivation وC3 — FutureLogicalDateActivation وC4 — NoRetroactiveActivation وC5 — FullTargetPartialFirstDay وC6 — ImmutableActivatedStartDate وC7 — ProspectiveEndDateManagement وC8 — LifecycleIndependentActivityRange وP1 — RejectPastStart وB3 — EditableUntilActivation وE2 — InactiveByDateRange وH2 — PostActivationCreditOnly والقواعد IDR-05-R01 إلى IDR-05-R60. ملاحظاتي: لا توجد. [المواصفة 2.4.0](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#idr-05). إصدار MINOR لاستكمال فجوة تصميمية دون تعديل القواعد السابقة. لا تنفيذ.

## IDR-06

- [x] 2026-12-14 — قرار المالك: اعتماد الخيار C — MeasurementAwareCompletionEntries مع C1 — AdditiveQuantitativeEntries وC2 — SingleBooleanValue وC3 — SingleSelectedTimeOccurrence وC4 — AbstinenceEvidenceEntries وC5 — ExplicitEntryMutation وC6 — StableEntryIdentityAndIdempotency وC7 — HistoricalCorrectionBoundaries وC8 — AtomicAggregationAndEvaluation وC9 — MinimalCurrentEntryHistory وQ1 — AdditiveOnly وT4 — SingleExplicitOccurrence وD1 — ManualDurationAmounts وH1 — CurrentEntriesOnly والقواعد IDR-06-R01 إلى IDR-06-R60. ملاحظاتي: لا توجد. [المواصفة 2.5.0](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#idr-06). إصدار MINOR لاستكمال فجوة تصميمية دون تعديل القواعد السابقة. لا تنفيذ.

## IDR-07

- [x] 2026-12-15 — قرار المالك: اعتماد الخيار C — OpportunityAwareEligibilityWithCompletionProtection مع C1 إلى C9 وC10 — ExistingTravelExclusionPrecedence وW1 — AnyNonEmptyOpportunity وS3 — NotScheduledWithTemporalReason وE2 — ReversibleOpenPeriodEligibility وT3 — OpeningBoundaryAnchoredTarget والقواعد المعدلة IDR-07-R01 إلى IDR-07-R65. أوافق على أولوية الاستبعاد الإلزامي وفق TD-10-R24 حتى عند وجود إنجاز صحيح، مع حفظ بياناته ومرجعيته، ودون تعديل TD-10-R24 أو أي قاعدة سابقة. ملاحظاتي: لا توجد. [المواصفة 2.6.0](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/131fd2b0672c96d79f4beafa346faf54c037943b/docs/03_DAILY_CONSTANTS.md#idr-07). إصدار MINOR لاستكمال فجوة تصميمية. لا تنفيذ.

## TSR PUSR 3.0.0

- [x] 2026-12-17 — اعتمد صاحب المشروع صراحةً مسودة 3.0.0 بقوله «اعتمد وأكمل» بعد تسجيل اختيارات TSR الـ37 وPUSR-A إلى PUSR-D. اعتماد 70 قاعدة موحدة واستبدال الأحكام المتعارضة في 2.6.0، بما فيها TD-10-R24 وأحكام القفل والسلة والانتقالات المؤجلة؛ لا تغيير لمتطلبات المشروع غير المتأثرة. [المواصفة المعتمدة](../docs/03_DAILY_CONSTANTS.md)، [سجل المراجعة](../docs/15_TSR_PUSR_REVIEW.md)، [مصفوفة 1011 قاعدة](../docs/15_TSR_PUSR_TRACEABILITY.csv).
- [x] تحقق بنيوي من 70 معرّفًا جديدًا و1011 معرّفًا قديمًا فريدًا ووجهاتها؛ 15 شرط قبول معلقًا. لا اختبارات تنفيذية ولا تصميم SQL نهائي ولا تعديل شيفرة التطبيق. الخطوة التالية التصميم التفصيلي البسيط للبيانات والواجهات حسب قائمة المهام.

## SDD-04-J-P

- [x] 2026-12-18 — سجل اعتماد المالك للقرارات SDD-04-J إلى SDD-04-P في [ملحق الواجهة](../docs/07_UI_DESIGN.md).
- نص الاعتماد: «أعتمد جميع القرارات SDD-04-J إلى SDD-04-P. ادمج Liquid Glass ودعم العربية والإنجليزية وRTL/LTR في التصميم التفصيلي الموحد، وحدّث خطة IMP-00، واكتب البرومبت الكامل لتنفيذ IMP-00 في Antigravity دون بدء البرمجة.»
- تحديث تمهيدي قبل IMP-00؛ لا تثبيت كامل للتصميم ولا برمجة.

## Zero-Cost & No-Billing Policy

- [x] 2026-12-18 — اعتماد المالك وتسجيل [سياسة عدم الفوترة ونطاق Offline-First + Cloud Sync](../docs/10_SYNC_AND_BACKUP.md) قبل IMP-00. لا إعداد Firebase ولا برمجة؛ المواصفة 4.0.0 والتصميم الكامل ما زالا بانتظار IMP-00.

## IMP-00

- [x] 2026-12-22 — تثبيت خط أساس المواصفة 4.0.0 والتصميم SDD-01–05 و14 مرحلة/6 نقاط إنجاز وAC01–28، دون تنفيذ.
- نص تفويض المالك: «أعتمد المستودع الحالي والأرشيف المسترجع أساسًا لتوحيد المواصفة 4.0.0 والتصميم التفصيلي. أسمح بإعادة صياغة القواعد اعتمادًا على المعاني الموثقة دون اختراع قرارات أو تغيير مضمونها، مع تسجيل النصوص التاريخية المفقودة والإبلاغ عن الفجوات الحقيقية. أكمل IMP-00 وفق هذا التفويض ولا تبدأ IMP-01.»
- المصادر: [3.0.0 قبل التوحيد](https://github.com/AbderrahmaneSAOUDI/Thawabiti/blob/f9d38563c6580a5e514c1e4386832fcb84df21a9/docs/03_DAILY_CONSTANTS.md)، [الأرشيف](../docs/16_DAILY_CONSTANTS_DESIGN_ARCHIVE.md)، [4.0.0](../docs/03_DAILY_CONSTANTS.md)، [SDD](../docs/17_DAILY_CONSTANTS_DETAILED_DESIGN.md)، [الخطة](../docs/12_ROADMAP.md).
- تحقق بنيوي: جميع معرّفات 70 قاعدة سابقة محفوظة؛ 49 نصًا مطابقًا و21 مواءمة؛ 35 قاعدة جديدة، 105 في 17 مجموعة؛ 28 معيار قبول و14 مرحلة. قواعد S/M/E/Q بلا تعديل. نصوص CSDR/CSDD الفردية مفقودة، وتفاصيل هندسية مؤجلة للتحقق في مراحلها؛ لا ادعاء استعادة النص الحرفي أو اجتياز اختبار تطبيقي. تمت مراجعة حصص Spark من مصادر Firebase الرسمية. IMP-01 ينتظر إذنًا.

- تحقق أداة الإصدار الأصلية في بيئة مؤقتة بمطابقة blob `103dfc80c40c45dff4a1e111ea9a459bbcbfecdd`؛ `preview` و`complete --expect 1.27.41+1` وإعادة `complete` بالمعرف نفسه أعادت 1.27.41+1. سجل Antigravity المحلي غير متاح. تحقق Git عن بعد، لا نتائج اختبارات مستقبلية.

## IMP-01 — نتائج التأسيس الأولية

- [x] 2026-12-22 — أذن المالك بالتأسيس فقط، ثم اختار `com.saoudi.thawabiti` وطلب إنشاء `thawabiti-personal` والتحقق قبل الربط. أُنشئ المشروع وتُحقّق من الملكية وغياب الفوترة والحاويات. [سجل التحقق](../docs/10_SYNC_AND_BACKUP.md).
- [x] تطبيق 1.27.42+1 على Fedora باستخدام Flutter 3.50.2 وDart 3.14.2. نجحت أوامر `flutter doctor -v` عند الإعادة و`flutter pub get` و`flutter gen-l10n` وفحص تنسيق ملفات Dart المعدّلة و`flutter analyze`. نجحت الاختبارات الثلاثة في `flutter test` و`flutter test --platform chrome` وبناء `flutter build web`. [خريطة الاختبارات](../docs/11_TESTING.md).
- [x] نجح `flutter build apk --debug` ثم التحقق باستخدام `aapt dump badging` و`apksigner verify`. الحزمة `com.saoudi.thawabiti`، نشاط التشغيل `MainActivity`، الإصدار 1.27.42 ورقم البناء 1، توقيع v2. أظهر البناء تحذيرات دعم مستقبلي تخص Gradle 9.3.1 وAGP 9.1.1 وKotlin 2.4.10 واستعمال إضافة Kotlin في firebase_core.
- اعتُبر تأجيل إنشاء Firestore وربط Android عائقًا في التأسيس الأول. نقل المالك المسؤولية لاحقًا إلى IMP-08A بموجب IMP01-D02.
- [x] 2026-12-22 — أفاد صاحب المشروع «اختبرت تطبيق ثوابتي الإصدار 1.27.42+1 على Redmi Note 8 Pro بنظام Android 11 ونجحت جميع اختبارات التأسيس الستة.» سجّل [v1.27.43](https://github.com/AbderrahmaneSAOUDI/Thawabiti/commit/88051a3586f96a36f7a7ad4773855df55850b342) نجاح التثبيت عبر ADB والفتح دون انهيار، وظهور «مرحبًا بك في ثوابتي» باتجاه عربي صحيح في لقطة الشاشة، وعودة التحية بعد الإيقاف القسري وإعادة الفتح ثم في وضع الطيران، وإعادة وضع الطيران إلى حالته السابقة. نتيجة المالك 6/6 تخص `com.saoudi.thawabiti` بالإصدار 1.27.42+1 فقط.

## IMP-01-FINAL

اعتمد صاحب المشروع في طلب 2026-12-22 القرارات الخمسة الآتية لنطاق التأسيس فقط.

| القرار | المضمون المعتمد |
|---|---|
| IMP01-D01 | تتبّع `app/pubspec.lock` في Git لتثبيت اعتماديات التطبيق. |
| IMP01-D02 | نقل إنشاء Firestore Standard وتسجيل Android وإعداده وربطه والتحقق من التهيئة إلى [IMP-08A](01_SETUP.md#imp-08a) مع إعادة التحقق من الملكية وSpark وغياب الفوترة. |
| IMP01-D03 | اشتراط نجاح الفحوص الستة وظهور الاسم الصحيح على هاتف Android حقيقي للإصدار المصحّح قبل إغلاق IMP-01. |
| IMP01-D04 | اعتماد اسم المشغّل «ثوابتي» للعربية وThawabiti للإنجليزية عبر موارد Android الأصلية. |
| IMP01-D05 | تحديث خارطة الطريق والوثائق والمهام وفق حالة التنفيذ والتحقق الفعلية. |

- [x] انتقل التطبيق من 1.27.43+1 إلى 1.27.44+1 بأداة الإصدار الأصلية. نجحت اختبارات الأداة التسعة. أُدرج `app/pubspec.lock` في Git وبقيت بصمته مطابقة بعد الحل العادي و`--enforce-lockfile` والبناء. لم تتغير إصدارات الحزم الـ76.
- [x] على Fedora باستخدام Flutter 3.50.2 وDart 3.14.2 نجح توليد الترجمات وفحص التنسيق والتحليل، ونجحت الاختبارات الثلاثة على كل من VM وChrome وبناء Web الاصطناعي وبناء Android Debug. بقيت تحذيرات الدعم المستقبلي لأدوات Android وإضافة Kotlin في firebase_core.
- [x] أثبتت أدوات Android 36.0.0 أن `app/build/app/outputs/flutter-apk/app-debug.apk` يحمل الاسم الافتراضي Thawabiti والعربي «ثوابتي» للنشاط `com.saoudi.thawabiti.MainActivity` دون اسم مستقل للنشاط. الحزمة `com.saoudi.thawabiti` والإصدار 1.27.44 والبناء 1 وminSdk 24 والتوقيع v2 صالح. بصمة SHA-256 للحزمة المحلية `9fb464048883bc87dc7dcd6756be7ea3491163a3cb28cd6336828eff2a22fe28`.
- [x] حُدّثت الخطة إلى 1.1.0 وإحالات التصميم إلى 1.0.1. بقيت المواصفة 4.0.0 بقواعدها الـ105 ومعاييرها الـ28، والمراحل الـ14 ونقاط الإنجاز الست والجداول التسعة وسياسة عدم الفوترة. لا فحص سحابي جديد ولا تعديل موارد. بقيت التهيئة معطّلة افتراضيًا.
- عند الالتزام `v1.27.44` كانت حالة **IMP-01 — BLOCKED** بانتظار الفحوص الستة والتحقق من اسم المشغّل على الهاتف للإصدار 1.27.44+1. لم يظهر جهاز Android بعد البناء في `adb devices -l` أو `flutter devices`. لم يُعتمد أي معيار AC01–AC28 ولم يبدأ IMP-02.

## IMP-01-CLOSURE

- [x] **IMP-01 — COMPLETED** في 2026-12-22 بتفويض صريح من صاحب المشروع بعد [القبول على الهاتف](../docs/11_TESTING.md#imp-01) بنتيجة **PASSED — 7/7**.

> أؤكد نجاح جميع اختبارات القبول السبعة للإصدار 1.27.44+1 على Redmi Note 8 Pro بنظام Android 11، بما فيها اسم التطبيق الصحيح.

اختبر المالك حزمة Debug بالمعرّف `com.saoudi.thawabiti` من التزام التأسيس `412ba58db4417dbc3a9d5f633bdfeed34a58bb30` المطابق في ملفاته للالتزام [v1.27.44](https://github.com/AbderrahmaneSAOUDI/Thawabiti/commit/0f8cc10bac3c8004d2ea605b680271640d8d1acc). نجح التثبيت والتشغيل دون انهيار، وظهرت «مرحبًا بك في ثوابتي» بالاتجاه الصحيح من اليمين إلى اليسار. نجحت إعادة الفتح بعد الإغلاق والتشغيل في وضع الطيران مع تعطيل Wi-Fi، وطابق الاسم في المشغّل لغة نظام Android.

وثّق [IMP-01-FINAL](#imp-01-final) نتائج الاختبارات الآلية والبناء وفحص الحزمة التي أجراها Codex سابقًا. وبحسب طلب الإغلاق، راجع ChatGPT التصحيحات على GitHub بصورة مستقلة وقَبِل تنفيذها. أجرى المالك فحوص الهاتف السبعة.

| القرار | الحالة النهائية | دليل الإغلاق |
|---|---|---|
| IMP01-D01 | COMPLETED | يتتبّع Git ملف `app/pubspec.lock` ونجح حل الاعتماديات دون تغيير بصمته. |
| IMP01-D02 | COMPLETED | أُسند إنشاء Firestore Standard وتسجيل Android وإعداد Firebase إلى [IMP-08A](01_SETUP.md#imp-08a) مع المصادقة والأمان. |
| IMP01-D03 | COMPLETED | نجحت فحوص المالك السبعة للإصدار `1.27.44+1` على الهاتف الفعلي. |
| IMP01-D04 | COMPLETED | أكّد فحص الحزمة موردي «ثوابتي» وThawabiti وقَبِل المالك الاسم في المشغّل حسب لغة النظام. |
| IMP01-D05 | COMPLETED | حُدّثت [خارطة الطريق](../docs/12_ROADMAP.md) والوثائق وقوائم المهام لتسجيل الإغلاق. |

الإصدار `1.27.45+1` إداري فقط. اقتصر تغيير التطبيق على رقم الإصدار، ولم يُبنَ هذا الإصدار أو يُختبر على الهاتف. تبقى M1 مفتوحة حتى اكتمال IMP-02 وIMP-03، ولم يُعتمد اجتياز AC01–AC28. المرحلة التالية **IMP-02 — NOT STARTED — AWAITING EXPLICIT OWNER AUTHORIZATION**.

## Unified commit version — 2026-12-22

- [x] اعتمد صاحب المشروع توحيد إصدار الالتزام مع القيمة الكاملة في `app/pubspec.yaml` بما فيها `+BUILD`. أُلغي عدّاد الالتزامات المستقل بدءًا من هذا الالتزام؛ الصيغة `vMAJOR.MINOR.PATCH+BUILD: short description`. راجع [قاعدة Git](../.agents/rules/git-workflow.md#commit-message-format) و[قاعدة الإصدار](../.agents/rules/versioning.md). لا إعادة كتابة للتاريخ، ولا تغيير لإصدارات الوثائق المستقلة.
- [x] تحقّق من أداة الإصدار الأصلية بمطابقة blob `103dfc80c40c45dff4a1e111ea9a459bbcbfecdd` في بيئة مؤقتة بملف manifest مصغّر مطابق لقيمة البداية؛ أعاد `preview` و`complete --expect 1.27.46+1` وإعادة `complete` بنفس معرف الطلب `unified-commit-version-20261222-333908bf7ebaef35` القيمة `1.27.46+1`. سجل Antigravity المحلي غير متاح. الإصدار إداري فقط؛ لا بناء أو اختبار هاتف جديد. IMP-01 مكتملة، وIMP-02 تنتظر إذنًا مستقلًا.

## Unified commit version correction — 2026-12-22

- [x] صحّح صاحب المشروع [قاعدة Git](../.agents/rules/git-workflow.md#commit-message-format) بدءًا من هذا الالتزام. يُشتق العنوان `vMAJOR.MINOR.PATCH: short description` من إصدار `app/pubspec.yaml` في الالتزام نفسه، مع استبعاد `+BUILD` من البادئة فقط. بقي العدّاد المستقل ملغى، وحُفظت عناوين الالتزامات السابقة واستقلال مراجعات الوثائق.
- [x] وُحّدت التعليمات وإجراءات الالتزام وتجهيز الإصدار. نجحت اختبارات أداة الإصدار التسعة، وسجّلت الأداة زيادة واحدة من `1.27.46+1` إلى `1.27.47+1` بمعرّف طلب ثابت. بقي رقم بناء Android عند `1`. التغيير إداري فقط. بقي قبول IMP-01 بنتيجة 7/7 كما هو، ولم تبدأ IMP-02.

## Git history versions — 2026-12-22

- [x] بطلب من المالك، امتدت [قاعدة الإصدار](../.agents/rules/git-workflow.md#commit-message-format) إلى كل التزام منذ إنشاء `app/pubspec.yaml`. استُخدم إصدار الملف في كل التزام دون `+BUILD`، مع السماح بتكرار الإصدار.
- [x] صُحّحت 48 بادئة. طابقت الالتزامات الـ49 التي تحتوي على الملف إصداراتها، وبقيت الالتزامات الخمسة الأولى كما هي. تطابقت أشجار الملفات والمؤلفون والمنفّذون والتواريخ والأوصاف في الالتزامات الـ54 مع النسخة الاحتياطية. حُدّث 46 رابطًا إلى المحتوى ذاته، وحُفظ الأرشيف الأصلي.
- [x] نجحت اختبارات [فحص الالتزامات](../scripts/check_commit_version_test.py) الأربعة واختبارات أداة الإصدار التسعة. سجّلت الأداة الإصدار `1.27.48+1` مرة واحدة عند تكرار الطلب بالمعرّف نفسه.

## IMP-02

**2026-12-22 — BLOCKED**. أذن المالك بتنفيذ أساس المجال والزمن المنطقي فقط وتصحيح بادئة عنوان التزام الشعار الأخير. يقتصر هذا السجل على ما أمكن التحقق منه.

- [x] تطابقت `main` المحلية والمنشورة عند `8fa940eae787280323048a7ed2f9539cb36794a9` والأب `939251385a82e8ff7082bcfba94b8b59f05582d3`. حُفظ المرجع المحلي `refs/recovery/imp-02-logo-8fa940e`. أصبح العنوان `v1.27.48: add logo` في [الالتزام المصحح](https://github.com/AbderrahmaneSAOUDI/Thawabiti/commit/3f2543be619d6ec0855ad4515231762d9ccf5af8). تغيّر بايت واحد فقط، وبقيت الشجرة `06c1eb7012a9f59cf7e5c13d54c0cfc65f64019b` متطابقة بما فيها الشعارات الخمسة والأرشيف. بعد النشر باستخدام `--force-with-lease` للمعرّف الأصلي، نجح تدقيق الالتزامات الـ51 ذات ملف الإصدار وبقيت الخمسة الأقدم كما هي.
- [x] نُفذت [الكيانات الستة والتقويم والساعة والحماية المحلية](../docs/09_ARCHITECTURE.md#imp-02) بلغة Dart. فُحصت استيرادات الملفات الـ12، وبقيت قراءة ساعة النظام محصورة في `SystemClock`. لم تتغيّر واجهة IMP-01 أو إعدادات Firebase أو موارد السحابة.
- [x] اجتازت [اختبارات المجال الـ37](../docs/11_TESTING.md#imp-02) التشغيل على Dart VM في منطقتين زمنيتين وعلى Chrome باستخدام Dart2JS. تحققت دقة الحد المقترح 2^53 − 1. ما زال التحقق من التخزين والحفظ الذري مطلوبًا في IMP-03. تبقى حماية الخادم والأجهزة المتعددة في IMP-08B.
- [x] انتقل إصدار التطبيق بأداة المشروع من `1.27.48+1` إلى `1.27.49+1` بمعرّف الطلب الثابت `imp-02-d8854f4c-26e6-45a5-9809-88acda4526ab`. نجحت اختبارات أداة الإصدار التسعة واختبارات فاحص الالتزامات الأربعة. لم تُحتسب إعادة تسمية التزام الشعار طلبًا جديدًا.
- [x] نجح التحقق من ملف القفل وتوليد الترجمة وفحص التنسيق والتحليل و37 اختبار مجال موجّهًا. نجح 40/40 في كل من Flutter VM وChrome، بما فيها اختبارات IMP-01 الثلاثة. نجح بناء Web الاصطناعي وAndroid Debug وفحص بيانات الحزمة وتوقيعها. [تفاصيل الفحوص والتحذيرات](../docs/11_TESTING.md#imp-02).
- بعد البناء لم يعرض `adb devices -l` أي جهاز، واقتصر `flutter devices` على Linux وChrome. بقي التثبيت والتشغيل وإعادة الفتح دون اتصال على الهاتف الفعلي معلّقًا. لا يُنقل قبول IMP-01 إلى هذه الحزمة. التغطية جزئية لمعايير AC01/03/06/13، ولا إغلاق لـM1 أو بدء لـIMP-03. اقتصر تعديل خارطة الطريق على حالة التنفيذ دون تغيير مراجعتها أو قواعدها المعتمدة.

## IMP-02-CLOSURE

**2026-12-23 — IMP-02 — COMPLETED**

- [x] أكّد صاحب المشروع نجاح [الفحوص الأربعة التي أجراها في 2026-12-22](../docs/11_TESTING.md#imp-02) على Redmi Note 8 Pro بنظام Android 11 لحزمة Debug `com.saoudi.thawabiti`، الإصدار `1.27.49+1` من الالتزام `2129aa853751f87abac7d4e5846e1faae093f2f8`. نجح التثبيت والتحقق من الإصدار، والتشغيل دون انهيار، والتحية العربية باتجاه RTL، والإغلاق وإعادة الفتح في وضع الطيران مع تعطيل Wi-Fi. بذلك اكتمل القبول 4/4 بعد انقطاع USB عند 3/4.
- [x] اقتصرت فحوص الهاتف على واجهة التطبيق. راجع ChatGPT تنفيذ المجال والزمن المنطقي على GitHub بصورة مستقلة وقبله ضمن نطاق المرحلة. تبقى نتائج اختبارات Codex والبناء السابقة موثقة أعلاه. لم تُعد عند الإغلاق. الإصدار `1.28.50+1` إداري فقط ولم يُبنَ أو يُثبّت أو يُختبر على الهاتف.
- [x] بقيت تغطية AC01 وAC03 وAC06 وAC13 جزئية دون اعتماد اجتياز أي معيار من AC01–AC28. تبقى M1 مفتوحة. المرحلة التالية **IMP-03 — NOT STARTED — AWAITING EXPLICIT OWNER AUTHORIZATION**.

### مسؤوليات مؤجلة وفق الخطة

- IMP-03 لتنفيذ الجداول التسعة وقيودها، والتحقق من الحد المقترح `2^53 - 1` عبر SQLite، وحفظ `TimeCheckpoint` بصورة دائمة وذرية قبل إظهار الفترات المغلقة حديثًا.
- IMP-04 لإدارة الثوابت والتحقق من علاقة التفعيل بالمعايير الأولية وحماية التاريخ عند إصدار نسخ المعايير.
- IMP-05 لتحديد المعايير الأصلية والجدولة والأهلية وفرصة قياس Time في اليوم الأول.
- IMP-06 وIMP-07 للتسجيل والتقييم والتصحيح والتحقق السياقي عند الحفظ وعمليات دورة الحياة المعتمدة.
- IMP-08B للتحقق الزمني بتأكيد الخادم وحماية الإغلاق عبر الأجهزة ومزامنة نقطة التحقق.

## اتصال الهاتف أثناء الاختبار — 2026-12-23

- [x] اكتمل [فحص إعادة التشغيل المنفصل](../docs/11_TESTING.md#imp-02) للحزمة المثبّتة `1.27.49+1` على Redmi Note 8 Pro. ظهرت التحية العربية بعد الإيقاف القسري دون شبكة. تأكد لاحقًا عمل Wi-Fi ونقطة الاتصال وخروج الهاتف من وضع الطيران.
- [x] بناءً على توجيه المالك، حُدّثت [إجراءات التحقق](../.agents/skills/verify-changes/SKILL.md) للحفاظ على اتصال الهاتف والحاسوب وفصل المحاكاة عن اختبار الهاتف الفعلي. الإصدار `1.28.51+1` إداري فقط. لم تُبنَ حزمة بديلة ولم تبدأ IMP-03.

## IMP-03

**2026-12-23 — IMPLEMENTED — AWAITING VERIFICATION / OWNER ACCEPTANCE**

- [x] أذن المالك بأساس التخزين المحلي فقط. تطابق الفرعان عند `cc958c944f096cb01fc8c2e0112b22771e48d2ce`. نجح التحليل و40 اختبارًا قبل التعديل. لم يظهر مخطط إنتاجي سابق.
- [x] نُفّذ [المخطط المحلي 1](../docs/08_DATABASE.md#imp-03) والجداول التسعة والمفاتيح والفهرس والتحقق من سلامة الفتح. حُفظت نماذج IMP-02 دون تعديل، وتحققت دقة التمثيل حتى `2^53 - 1` عبر SQLite وDrift وJSON.
- [x] ثبتت ذرية الحقائق وoutbox والترتيب المحلي وثبات الهوية وإعادة الطلب والحماية الزمنية. نجح اختبار التراجع عند فشل الإنشاء المحاكى وإعادة المحاولة، وإعادة فتح ملفات اصطناعية دون فقد المعلق. لم يُنفّذ إرسال أو تأكيد سحابي.
- [x] نجحت [الفحوص الآلية](../docs/11_TESTING.md#imp-03) بما فيها 35 اختبار تخزين و76/76 على Flutter VM و41/41 مشتركة على Chrome، وبناء Android Debug وWeb بالإصدار `1.28.52+1` بعد `1.28.51+1`. معرّف الطلب الثابت `2464e83d-9282-4a23-a7ba-a857a507311c`.
- بقي [قبول الهاتف والعمل دون اتصال فعليًا ومراجعة المالك](06_TESTING.md) معلقًا. لا تعديل للاتصال أو السحابة أو الفوترة. التغطية جزئية لـAC01 وAC03 وAC06 وAC13 وAC14 وAC17، ولا إغلاق لأي معيار كامل أو لـM1. لم تبدأ IMP-04.

## IMP-03 — Physical Android Verification — 2026-12-23

- [x] نجحت [ستة فحوص من سبعة](../docs/11_TESTING.md#imp-03) على Redmi Note 8 Pro بنظام Android 11 للإصدار `1.28.52+1` من الالتزام `698d31eb9996d6417cdb655be287484c61b78642`. شملت التثبيت مع حفظ البيانات والإصدار والتشغيل البارد والتحية العربية واتجاه RTL وإعادة الفتح واختبار SQLite المعزول. أُعيدت الحزمة الأصلية وتطابقت بصمتها ونجح تشغيلها مجددًا.
- الإصدار `1.28.53+1` إداري فقط ولم يُبنَ أو يُثبّت. بقي التحقق الفعلي دون اتصال وقبول المالك معلّقين. لم تُغلق IMP-03 أو M1 ولم تبدأ IMP-04.

## IMP03-D01

**Physical Offline Acceptance Deferral — APPROVED BY OWNER — 2026-12-23**

بموجب تفويض صاحب المشروع الصريح «IMP-03 & Milestone M1 — Official Closure»، اعتمد المالك تنفيذ IMP-03 و[نتائج الهاتف](../docs/11_TESTING.md#imp-03) للإصدار `1.28.52+1` بنتيجة **6/7 PASSED**. أجّل الاختبار السابع، وهو العمل الفعلي دون اتصال على Android، حفاظًا على اتصال الإنترنت المشترك دون تعطيل Wi-Fi أو Hotspot أو بيانات الهاتف.

**PENDING — DEFERRED TO IMP-10**. يخص الاستثناء توقيت هذا الاختبار وحده لإغلاق IMP-03 وM1. لا يُعد نجاحًا أو إلغاءً للاختبار أو إثباتًا لجميع متطلبات العمل دون اتصال، ولا يمتد إلى مراحل أو اختبارات أخرى. يبقى [الاختبار إلزاميًا قبل إغلاق IMP-10](06_TESTING.md#imp-10).

- [x] **IMP-03 — COMPLETED — OWNER ACCEPTED**. قبل المالك نتائج التحقق المسجلة في [59e655d](https://github.com/AbderrahmaneSAOUDI/Thawabiti/commit/59e655d0c766532e27a0e9149d21e814a7595267).
- [x] **Milestone M1 — COMPLETED**. اكتملت IMP-00 وIMP-01 وIMP-02 وIMP-03. لم تُغلق أي نقطة إنجاز أخرى. IMP-04 — NOT STARTED — NOT AUTHORIZED.
- انتقل الإصدار الإداري من `1.28.53+1` إلى `1.28.54+1` دون بناء أو تثبيت أو اختبار على الهاتف. تبقى AC01 وAC03 وAC06 وAC13 وAC14 وAC17 جزئية، ولم يُعتمد اجتياز أي معيار جديد.

## IMP-04 — 2026-12-23

- [x] تنفيذ [خدمة إدارة الثوابت والمعايير](../docs/09_ARCHITECTURE.md#imp-04) وحماية التاريخ والتفعيل وإعادة المحاولة ضمن [المخطط الحالي](../docs/08_DATABASE.md#imp-04).
- [x] اجتاز الإصدار `1.28.55+1` [الفحوص الآلية واختباري التكامل على Redmi](../docs/11_TESTING.md#imp-04). أُعيد تثبيت الحزمة الأصلية وتحقّق ثبات قاعدة المستخدم.

- [x] 2026-12-23 — إصلاح [IMP04-R01](../docs/11_TESTING.md#imp04-r01) في `1.28.56+1` والتحقق من الإلغاء المؤكد وحماية التاريخ والمعاملة وإعادة الطلب.

### IMP04-CLOSURE

**2026-12-23 · IMP-04 — COMPLETED — OWNER ACCEPTED**

- [x] اعتمد المالك صراحةً في طلب الإغلاق والهوية تنفيذ `1.28.55+1` وتصحيح IMP04-R01 في `1.28.56+1`. نجح [التحقق من التحديثين والتكامل والهوية](../docs/11_TESTING.md#imp04-closure). بقي `1.28.57+1` مثبتًا مع بيانات المستخدم.
- اكتملت IMP-00 إلى IMP-04 (5/14) وM1. تبقى M2 مفتوحة (1/3). لم تبدأ IMP-05 أو IMP-06 أو IMP-09 ولم يُمنح تفويض لها.
- AC01 وAC02 وAC03 وAC06 وAC10 وAC13 وAC14 وAC17 جزئية. لا اجتياز لـAC15 بمجرد تحديث الأيقونات. يبقى [IMP03-D01](#imp03-d01) ساريًا حتى اختبار Offline الحقيقي في IMP-10.


## IMP05-closure

2026-12-23 — قرر مالك المشروع رسميًا قبول وإغلاق **IMP-05 — Scheduling & Eligibility** وقبول **IMP05-R01** والتحقق النهائي على هاتف Android الحقيقي. يشمل القبول التنفيذ واختبارات التكامل المعزولة والمحافظة على التطبيق الشخصي وقاعدة بياناته أثناء الاختبار والتحديث الموضعي، ضمن نطاق الأدلة المثبتة في [سجل الاختبار](../docs/11_TESTING.md#imp05-r01).

**IMP-05 — COMPLETED — OWNER ACCEPTED** · **IMP05-R01 — VERIFIED — OWNER ACCEPTED**. تبقى M2 مفتوحة ولم تبدأ IMP-06 أو المراحل اللاحقة. يظل IMP03-D01 مؤجلًا إلى IMP-10.

## IMP06-R01 — OWNER ACCEPTED

**2026-12-23 — `IMP06-R01 — VERIFIED — OWNER ACCEPTED`.** Authority: Project Owner. Based on recorded commits `5cd81c3`, `b471481b39b6e5ee3cefb323f29db15095922e61`, `26d62adf7303f090d28a4a2342df8408c4c3a682`, and `62afcf69860f16a20ef2dc17d920552f2405a424` for `1.28.63+1`.

| Finding | Accepted Status | Scope |
| --- | --- | --- |
| IMP06-F01 | FIXED — OWNER ACCEPTED | Future weeks without actual completion result or unnecessary checkpoint/Outbox updates |
| IMP06-F02 | FIXED — OWNER ACCEPTED | Exact Duration (`ms`, `min`, `h`) and Quantity (`mL ↔ L`, `m ↔ km`) conversions preserving original storage units |
| IMP06-F03 | VERIFIED — OWNER ACCEPTED | Recorded automated verification evidence |
| IMP06-F04 | VERIFIED — OWNER ACCEPTED | Physical Android verification within recorded limits |

## IMP06-closure

**2026-12-23 — `IMP-06 — COMPLETED — OWNER ACCEPTED`.** Authority: Project Owner.

اعتمد المالك صراحةً تنفيذ Recording و`CompletionEvaluator` و`WeeklyQuotaEvaluator` والتحويل الدقيق للوحدات والتكامل مع `DailyConstantsService` و`DailyConstantsRepository` والمعاملات الذرية وسلامة Outbox وهوية التسجيل وإعادة المحاولة واستخدام المعايير التاريخية والتكامل مع الجدولة والأهلية و`IMP06-R01`، ضمن أدلة `1.28.63+1` في [سجل الاختبارات](../docs/11_TESTING.md#imp-06--imp06-r01-owner-acceptance--2026-12-23). التحية ظهرت، وأكد المالك اسم المشغل والأيقونة. جرى التحقق من RTL آليًا؛ الشاشة الحالية لا تحتوي عناصر اتجاهية للفحص البصري الأوسع. تبقى `AC03/04/06/07/08` **PARTIAL**.

## M2-closure

**2026-12-23 — `M2 — COMPLETED — OWNER ACCEPTED`.** Authority: Project Owner.

تكتمل M2 باكتمال وقبول مراحلها الثلاث: `IMP-04` و`IMP-05` و`IMP-06`. تحافظ M1 على حالتها `COMPLETED`. اكتملت **7/14 مرحلة (50% بعدد المراحل)**، وتبقى 7 مراحل (M3–M6). لا يُعد إغلاق M2 قبولًا نهائيًا للـMVP. **`IMP03-D01 — PENDING — DEFERRED TO IMP-10`**. **`IMP-07 — NOT STARTED — NOT AUTHORIZED`**.

## COMMIT-NUMBERING-01

**2026-12-23 — قرار المالك المعتمد:** ابتداءً من الالتزام التالي لـ`62afcf69860f16a20ef2dc17d920552f2405a424`، يستخدم العنوان رقمًا متسلسلًا مستقلًا مشتقًا من تاريخ Git الخطي الكامل: `C<SEQUENCE> | vMAJOR.MINOR.PATCH: short description`، بدءًا بـC0075. إصدار التطبيق من manifest الخاص بالالتزام دون `+BUILD`؛ لا عدّاد يدوي. تبقى الالتزامات الـ74 السابقة وعناوينها دون تغيير. لا يجيز هذا القرار إعادة كتابة التاريخ أو الدفع القسري. المرجع التنفيذي [قاعدة Git](../.agents/rules/git-workflow.md#commit-message-format).

## AIM-01

- [x] اعتمد المالك في طلبه بتاريخ 2026-12-23 وضع التنفيذ المتسارع AIM-01، وفوّض صراحة IMP-07 وIMP-08 بالترتيب ضمن AIM-01-A. يشمل التفويض التنفيذ والاختبار والتصحيح والتوثيق والإصدار وCommit وPush، مع الحفاظ على التبعيات ومعايير القبول.
- يسمح بالتفويض على مستوى دفعة مسماة، والتنفيذ والتصحيح الذاتي، والتحقق المرحلي، وتجميع فحوص الهاتف عندما لا تكون تبعية إلزامية، وتوثيق الأدلة الضرورية دون تكرار. لا يثبت التحقق قبول المالك. تُعزل العوائق في العمل المتأثر؛ عُدلت لاحقًا سياسة الإصدار إلى زيادة لكل commit.
- فُوضت AIM-01-B لاحقًا وفق [قرار إغلاق M3](#m3-closure)؛ AIM-01-C غير مفوضة. لا تعديل للمواصفة 4.0.0 أو التصميم 1.0.1.

## IMP07-D01

اعتمد صاحب المشروع في 2026-12-23 الخيار A: عند تناقض الساعة تعلق العمليات التي تحتاج وقتًا موثوقًا حتى استعادة الثقة، وتبقى قراءة التاريخ والحقائق متاحة. يعود التصحيح التاريخي غير المحدود بعد استعادة الثقة دون إعادة فتح فترة مغلقة، ودون اختلاق طوابع أو تصحيحات مؤجلة أو تغيير Schema 1. ينسجم ذلك مع T03 للطوابع الفعلية، وT04 لتعليق العمليات المعتمدة على الوقت، وT05 للإغلاق، وR04 للتصحيح غير المحدود، وR06 للتحقق عند الحفظ. لا يحل القرار محل تحقق الخادم والحد المشترك في SYNC13 وAC23، المؤجل إلى IMP-08B والقبول الشامل.

## AIM-02

- [x] اعتمد صاحب المشروع في 2026-12-23 نشر نقاط حفظ مرحلية مستقلة للوحدات المستقرة المختبرة، مع فحص كل Commit وPush وترقيمه من التاريخ. لا تعني نقاط الحفظ قبول المرحلة أو الدفعة؛ عُدلت سياسة الإصدار لاحقًا لتزيد PATCH لكل commit بمعرّف مستقل، ويُستأنف من آخر نقطة منشورة. تحفظ الملفات غير المرتبطة وتستبعد الأسرار والبيانات الشخصية والكود غير المستقر.

## M3 closure

**2026-12-23 — COMPLETED — OWNER ACCEPTED.** قبل المالك صراحة IMP07-D01 الخيار A وIMP-07 وIMP-08 وأغلق AIM-01-A وM3؛ وفوّض IMP-08A ثم IMP-08B ثم IMP-08C ضمن AIM-01-B دون قبول M4 مسبقًا. اكتملت 9/14 مرحلة. AIM-01-C غير مفوضة.

الأدلة: Flutter VM 199، Python 24، Chrome statistics 4، Android integration المعزول 4/4، التحليل وبناء Android وWeb ناجحة. ثُبت APK الإنتاج `1.28.74+1` مع تشغيل بارد وحفظ هوية التثبيت ولقطة قاعدة البيانات ضمن [حدود الأدلة](../docs/11_TESTING.md#aim-01-a--android-build-evidence) دون تغيير الاتصال؛ بيئة التكامل `1.28.76+1` والتوثيق `1.28.77+1` ليسا APK الإنتاج المختبر. لا تمثل البصمات تدقيقًا شاملًا ولا اختُبرت جميع مسارات IMP-07/08 على واجهة الإنتاج. تبقى AC11 للواجهة وAC12 الموزع وAC23 المشترك وIMP03-D01 في IMP-10 وسائر التغطية غير المثبتة معلقة.

## AIM-03

**2026-12-24 — قرار المالك المعتمد:** تقديم IMP-09 Local UI بعد IMP-08A، والسماح بالتطوير المحلي المستقل والاختبارات الاصطناعية أثناء انتظار الهاتف أو تفاعل المالك للمصادقة. يتبع التسليم المحلي الآمن تنفيذ IMP-08B ثم IMP-08C وإكمال IMP-09 Cloud Integration. IMP-10 يحتاج تفويضًا منفصلًا. الحزمتان جزء من IMP-09 وليستا مرحلتين جديدتين؛ تحفظ المراحل الأربع عشرة وقواعد المجال والقبول وسياسة عدم الفوترة. لا تُفعّل المزامنة أو تُنسب بيانات محلية إلى حساب غير معتمد، ولا يتاح الحذف النهائي قبل بروتوكوله الموزع. AIM-01 وAIM-02 مستمران.

## M4-M5-closure

**2026-12-25 — `IMP-08A` · `IMP-08B` · `IMP-08C` · `AIM-03` · `IMP-09` — COMPLETED — OWNER ACCEPTED.**
**`M4 — COMPLETED — OWNER ACCEPTED` (3/3)** · **`M5 — COMPLETED — OWNER ACCEPTED` (1/1)**.
**Authority:** Project Owner. Based on verified commit `b3a4cccb2c5e816d3fdf31f6575e16fd9e384d1e` (`1.30.142+1`), installed in place on Redmi Note 8 Pro (`com.saoudi.thawabiti`, `userId=10841`, `firstInstallTime=2026-12-25 14:02:59`, `APK SHA-256: 0855df0682c9f37234e35ef554d72594cfca21e4eeb2a284602a1f8c91b6ec85`, v2 signature `55787f49...` / `d7803b09...`), and deployed Firestore ruleset `projects/thawabiti-personal/rulesets/6caf19de-52c5-4a14-a0b3-27c1eac445a6` (`security/firestore_trsp_v1.rules.template`, `SHA-256: 1128822c58e0b35eab4586d3f29adb8d3e119bfaeea7796509b97a415e6f5320`, rendered remote match `f330d0e4...`, Spark free plan / unlinked billing, no UID printed or committed).

- **التقدم الفعلي (وفق `Roadmap 1.1.0` / `docs/12_ROADMAP.md` دون احتساب `AIM-03` مرحلة إضافية):** **`13/14` مرحلة (`92.9%`)**. تبقى مرحلة واحدة فقط: **`IMP-10` (M6) — NOT STARTED — NOT AUTHORIZED**. لا يُعد هذا قبولًا نهائيًا لجميع مراحل MVP.
- **الأدلة المثبتة:**
  - `flutter analyze`: `0` ملاحظات؛ `flutter test --no-pub`: `+289 ~1`؛ `multidevice_criteria_sync_test.dart` أمام محاكي Firebase الحقيقي (`deviceA`/`deviceB`/`deviceC`): `1/1` (`290/290` مجتمعة)؛ `firestore_trsp_rules_emulator_test.py`: خروج `0`؛ `prepare_firestore_rules_test.py`: `2/2`؛ `final_readiness_phone_test.dart`: `1/1` (`PHONE_EXPORT_ARGON2_MS=3526`)؛ `cloud_firestore_emulator_test.dart`: `1/1` (`ARGON2ID_PROD_MS=851`, `conflicts=0`).
  - التحقق الحي على `1.30.142+1`: `Sync completed.` (`Pending operations: 0`, `Conflicts: 0`, `Last pulled revision: 16`)، وتطابق SQLite ↔ Firestore (`daily_constants=2`, `criteria_versions=3`, `daily_records=1`, `daily_excuses=1`, `lifecycle_transitions=7`, `time_checkpoint=1`, `sync_outbox=0`, `sync_operations=16`, `tombstones=0`, `last_version_no_invariants_broken=0`)، وصفر استثناءات للتطبيق.
  - النسخ والتصدير المشفر: `3` نسخ سحابية `Complete` (`1 weekly` + `2 manual`) وتصدير SAF حقيقي `thawabiti-2026-12-25-1811.thawabiti` (`Argon2id` + `AES-256-GCM`, `4734` bytes, `PLAINTEXT_LEAKS: []`).
- **الحدود والبنود المؤجلة رسميًا:**
  - **`IMP03-D01 — PENDING — DEFERRED TO IMP-10`** (لم يُجرَ فحص الانقطاع الفيزيائي دون اتصال على الهاتف؛ لا يُعتبر ناجحًا أو waived).
  - اختبار تعدد الأجهزة أُجري على محاكي Firebase لا على هاتفين فيزيائيين؛ لم تُنفَّذ استعادة مدمرة على قاعدة الإنتاج؛ الفحص البصري اليدوي لكل 12 تركيبة زجاج + `2×` text scale وأنواع القياس الستة مغطى آليًا فقط؛ تقدير Spark `1 GiB` محلي تقريبي؛ توقيع `release` لا يزال بمفتاح debug محلي قبل أي توزيع غير محلي؛ تحذيرا المترجم `1047`/`1057` و`Phenotype.API` و`CtaUtils` وملاحظتا UX/TalkBack غير معيقة.
  - حوفظ على `Specification 4.0.0`، `Detailed Design 1.0.1`، `Roadmap 1.1.0`، `Schema 1`، و`Zero-Cost & No-Billing`.
  - إصدار الهاتف المثبّت: **`1.30.142+1`** (`b3a4cccb2c5e816d3fdf31f6575e16fd9e384d1e`). نقطة حفظ التوثيق: **`1.30.143+1`**.

## M6-MVP-closure

**2026-12-25 — `IMP-10` · `M6` · `MVP` — COMPLETED — OWNER ACCEPTED.**
**`M6 — COMPLETED — OWNER ACCEPTED` (1/1)** · **التقدم النهائي: `14/14` مرحلة (`100%`)** (دون احتساب `AIM-03` مرحلة إضافية).
**Authority:** Project Owner (`yes` على طلب الإغلاق النهائي بعد اكتمال جميع البوابات والأدلة في `1.30.146+1` / `16bcfbbce0fb1ae57543c2742739a0c3420d0f3f`).

- **الأدلة المثبتة عند الإغلاق:**
  - **إصدار الهاتف المثبّت:** `1.30.142+1` (`com.saoudi.thawabiti`، `Redmi Note 8 Pro` / Android 11 / API 30، `userId=10841`، دون تغيير في `app/lib/` أو `security/` أو `Schema 1` منذ `1.30.142+1`).
  - **نقطة حفظ الأدلة:** `1.30.146+1` (`16bcfbbce0fb1ae57543c2742739a0c3420d0f3f`)؛ **نقطة حفظ الإغلاق الرسمي:** `1.30.147+1`.
  - **الفحوص الآلية وWeb وAndroid المعزول والأمان:** `flutter analyze --no-pub` (`0` ملاحظات)، `flutter test --no-pub` (`+289 ~1`؛ `multidevice_criteria_sync_test.dart` نجح `1/1` أمام المحاكي في `1.30.142+1`)، `scripts/*_test.py` (`11/11`)، `build/web` نظيف (`WEB_SECRET_OR_FIREBASE_LEAKS: []`)، Chrome (`17/17`)، `imp10_acceptance_phone_test.dart` (`1/1`: `combos=12` عند `320×640` و`2×`، `db_ms=1460`، `argon2_enc_ms=917`، `ui_matrix_ms=13298`، مع حفظ `com.saoudi.thawabiti`)، `ac12_emu_check.py` (تراجع فشل المعاملة `403/404`، استئناف التنظيف، ورفض إحياء الأبناء `403`)، و`sync_engine_test.dart` (`5/5`).
  - **`AC01` حيًا على الهاتف:** `TZ=Asia/Tokyo` و`America/New_York` (`8/8` لكل منهما) + الهاتف الحي تحت `Asia/Tokyo` (`Sat Dec 26 03:13 JST 2026`) مع ثبات `time_checkpoint` عند `2026-12-25T00:00:00+01:00` وإعادة `Africa/Algiers` (`auto_time_zone=1`).
  - **`IMP03-D01` — CLOSED — VERIFIED & OWNER ACCEPTED:** انقطاع حقيقي على الهاتف (`Active default network: none`، فشل `ping 8.8.8.8` و`firestore.googleapis.com`)، تنفيذ 4 عمليات على `MVP - اختبار ثوابتي` (إعادة التفعيل، `+1` إلى `4`، تصحيح إلى `1` بحالة `Excused provisionally`، تحديث العذر `offline-excuse-test`)، بقاء الحقائق وصفوف `sync_outbox` (`17..20`) بعد `am force-stop`/`start` (`4690 ms`) وبعد إعادة إقلاع الهاتف الكاملة دون اتصال (`BOOT_COMPLETED: 1`، `UPTIME: 213.19s`، `4095 ms`)، ثم عودة الاتصال والمزامنة دون تكرار أو تعارض (`Sync completed.`، `Pending: 0`، `Conflicts: 0`، `rev=21`) وإعادة الأرشفة (`tombstones: 0`) وتطابق `SQLite ↔ Firestore` الكامل (`daily_constants=2`, `criteria_versions=3`, `daily_records=1`, `daily_excuses=1`, `lifecycle_transitions=9`, `time_checkpoint=1`, `sync_outbox=0`, `sync_operations=21`, `broken_invariants=0`).
- **القرارات والحدود الموثّقة:**
  - **`AC14` (ترحيل المخطط):** اعتمد المالك رسميًا تصنيف بند الترحيل الفعلي بأنه **`N/A` في الإصدار الحالي** لأن `Schema 1` هو المخطط الوحيد المعتمد؛ لا يلغي القرار اختبارات الترحيل عند اعتماد مخطط جديد مستقبلًا.
  - حوفظ على `Specification 4.0.0`، `Detailed Design 1.0.1`، `Roadmap 1.1.0`، `Schema 1`، و`Zero-Cost & No-Billing` (خطة `Spark` المجانية، `freeTier: true`، `~0.0%` من `1 GiB`).
  - ملاحظات غير حاجبة موثّقة: توقيع `release` ما زال بمفتاح debug محلي قبل أي توزيع غير محلي؛ بادئة TalkBack `0, Completed cloud backups`؛ تحذيرا مترجم القواعد `1047`/`1057`؛ تحذيرات Gradle/AGP/`firebase_core` المستقبلية؛ اختبار تعدد الأجهزة على محاكي Firebase (`PUSR` بهاتف فعلي واحد)؛ العمليات المدمرة (`AC12`/`AC22`/`AC25`) مختبرة على قواعد معزولة ومحاكي لا على بيانات الإنتاج الشخصية.
