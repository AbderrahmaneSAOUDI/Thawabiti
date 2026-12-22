# تعليمات العمل على نظام الثوابت اليومية

المرجع الوحيد للسلوك هو [المواصفة المعتمدة 4.0.0](../docs/03_DAILY_CONSTANTS.md). لا تستعمل TD أو IDR السابقة كمتطلبات تنفيذية مستقلة؛ [سجل المراجعة](../docs/15_TSR_PUSR_REVIEW.md) للتتبع التاريخي فقط.

- طبّق نطاق المهمة المأذون بها من [قائمة المهام](../TODO/03_CORE_FEATURES.md) ومبادئ الاستخدام الشخصي PUSR. لا تصميم استباقي.
- احفظ الحقائق والمعايير التاريخية. التقييم Strict، التقويم ثابت، سجل يومي واحد، التصحيح غير محدود، الانتقالات فورية مع حماية استحقاق اليوم، الحذف اليدوي بعد الأرشفة، النتائج عند الطلب.
- Android للإنتاج وWeb للمعاينة ببيانات اصطناعية. لا تبعية مدفوعة أو خدمات خارجية إلزامية.
- استعمل [مهارة الثوابت](../.agents/skills/daily-constants/SKILL.md) و[شروط القبول](../docs/03_DAILY_CONSTANTS.md#شروط-قبول-mvp). لا تبدأ التنفيذ دون تفويض.
- اتبع [AGENTS.md](../AGENTS.md) وقواعد الإصدار وGit.

## Approved UI addendum

Follow [SDD-04-J–P](../docs/07_UI_DESIGN.md) for Liquid Glass-inspired Flutter UI, Arabic RTL and English LTR only, persistent preferences and visual acceptance. IMP-00 baseline is in [unified SDD](../docs/17_DAILY_CONSTANTS_DETAILED_DESIGN.md). Follow Spark/no billing; no IMP-01 or later stage without explicit owner authorization.
