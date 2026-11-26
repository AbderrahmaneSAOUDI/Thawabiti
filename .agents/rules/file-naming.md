---
trigger: model_decision
description: Load when naming or moving source files, tests, or numbered project documents.
---

# File names

Use descriptive English `snake_case` names. Follow the `egy-tracker` role prefixes.

| Role | Source | Matching test |
| --- | --- | --- |
| Model | `mod_daily_constant.dart` | `mod_daily_constant_test.dart` |
| Screen | `s_today.dart` | `s_today_test.dart` |
| View model | `vm_today.dart` | `vm_today_test.dart` |
| UI component | `c_daily_constant_tile.dart` | `c_daily_constant_tile_test.dart` |

Mirror the source's feature path in tests. Preserve the existing numbered
Markdown filenames and numbering convention in `docs/` and `TODO/`.
