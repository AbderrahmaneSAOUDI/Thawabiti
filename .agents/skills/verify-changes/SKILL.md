---
name: verify-changes
description: Load when verifying a change or preparing evidence from Flutter tests and a physical Android phone.
---

# Verify changes

Select checks from the [test map](../../../docs/11_TESTING.md) that exercise the
changed behavior. Run the focused test first. When the Flutter project and SDK
are available, run `flutter analyze` and `flutter test` from `app/`.

For affected Android flows, select the physical phone with `flutter devices`,
then use `flutter run -d DEVICE_ID`. Switch the app or phone locale to Arabic.
Exercise the changed screen with a long Arabic label and enlarged text. Check
RTL reading order, navigation, alignment, and clipping.

Never turn off Wi-Fi or the hotspot on the phone or development machine.
Do not enable airplane mode or otherwise interrupt the shared internet connection.
When available, simulate network loss for the app alone. Report simulated
results separately from physical offline checks.

When offline testing is possible without disconnecting the shared connection,
create or edit a synthetic record. Force-stop and reopen the app without
clearing its data. Check that the same value and completion state survive
and another edit succeeds offline.
Report commands, results, and any device checks still pending.
