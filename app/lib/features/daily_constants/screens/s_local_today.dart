import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../models/mod_measurement.dart';
import '../services/schedule_resolver.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../services/daily_constants_service.dart';
import 's_today_overview.dart';

/// Local facts only; the caller must enforce device initialization.
final class LocalToday extends StatefulWidget {
  const LocalToday({super.key, required this.service});
  final DailyConstantsService service;
  @override
  State<LocalToday> createState() => _LocalTodayState();
}

final class _LocalTodayState extends State<LocalToday> {
  late var facts = widget.service.todayFacts();
  Future<void> record(ScheduledDay day) async {
    await showDialog<void>(
      context: context,
      builder: (context) => switch (day.criteria!.measurement.type) {
        MeasurementType.boolean => _BooleanRecording(
          service: widget.service,
          day: day,
        ),
        MeasurementType.abstinence => _AbstinenceRecording(
          service: widget.service,
          day: day,
        ),
        _ => _NumericRecording(service: widget.service, day: day),
      },
    );
    if (mounted) {
      setState(() {
        facts = widget.service.todayFacts();
      });
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: facts,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(
          child: Text(AppLocalizations.of(context).storageUnavailable),
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final result = snapshot.requireData;
      return TodayOverview(
        snapshot: result.snapshot,
        dailyResults: result.daily,
        weeklyResults: result.weekly,
        onRecord: record,
      );
    },
  );
}

final class _BooleanRecording extends StatefulWidget {
  const _BooleanRecording({required this.service, required this.day});
  final DailyConstantsService service;
  final ScheduledDay day;
  @override
  State<_BooleanRecording> createState() => _BooleanRecordingState();
}

final class _BooleanRecordingState extends State<_BooleanRecording> {
  bool? value;
  bool confirmed = false;
  bool saving = false;
  bool failed = false;
  String operationId = const Uuid().v4();
  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    final partial = widget.day.periodStart! > widget.day.dayStart;
    return AlertDialog(
      title: Text(labels.recordBoolean),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RadioGroup<bool>(
            groupValue: value,
            onChanged: (v) {
              if (saving) return;
              setState(() {
                value = v;
                operationId = const Uuid().v4();
              });
            },
            child: Column(
              children: [
                RadioListTile<bool>(
                  value: true,
                  title: Text(labels.booleanYes),
                ),
                RadioListTile<bool>(
                  value: false,
                  title: Text(labels.booleanNo),
                ),
              ],
            ),
          ),
          if (partial)
            CheckboxListTile(
              value: confirmed,
              onChanged: saving
                  ? null
                  : (v) => setState(() {
                      confirmed = v ?? false;
                      operationId = const Uuid().v4();
                    }),
              title: Text(labels.recordAfterActivation),
            ),
          if (failed) Text(labels.constantSaveFailed),
        ],
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: Text(labels.cancel),
        ),
        TextButton(
          onPressed: saving || value == null || (partial && !confirmed)
              ? null
              : () async {
                  setState(() {
                    saving = true;
                    failed = false;
                  });
                  try {
                    await widget.service.setDailyValue(
                      operationId: operationId,
                      id: widget.day.constantId,
                      date: widget.day.date,
                      value: value!,
                      confirmAfterActivation: confirmed,
                    );
                    if (context.mounted) Navigator.pop(context);
                  } catch (_) {
                    if (mounted) {
                      setState(() {
                        saving = false;
                        failed = true;
                      });
                    }
                  }
                },
          child: Text(labels.save),
        ),
      ],
    );
  }
}

final class _NumericRecording extends StatefulWidget {
  const _NumericRecording({required this.service, required this.day});
  final DailyConstantsService service;
  final ScheduledDay day;
  @override
  State<_NumericRecording> createState() => _NumericRecordingState();
}

final class _NumericRecordingState extends State<_NumericRecording> {
  final input = TextEditingController();
  bool confirmed = false;
  bool saving = false;
  bool failed = false;
  String operationId = const Uuid().v4();
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    final partial = widget.day.periodStart! > widget.day.dayStart;
    final measurement = widget.day.criteria!.measurement;
    final unit = measurement.type == MeasurementType.duration
        ? 'ms'
        : measurement.unit!;
    return AlertDialog(
      title: Text(labels.recordTotal),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: input,
            enabled: !saving,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: '${labels.recordTotal} ($unit)',
            ),
            onChanged: (_) => setState(() {
              operationId = const Uuid().v4();
              failed = false;
            }),
          ),
          if (partial)
            CheckboxListTile(
              value: confirmed,
              onChanged: saving
                  ? null
                  : (v) => setState(() {
                      confirmed = v ?? false;
                      operationId = const Uuid().v4();
                    }),
              title: Text(labels.recordAfterActivation),
            ),
          if (failed) Text(labels.invalidRecording),
        ],
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: Text(labels.cancel),
        ),
        TextButton(
          onPressed: saving || (partial && !confirmed)
              ? null
              : () async {
                  final text = String.fromCharCodes(
                    input.text.trim().runes.map((c) {
                      if (c >= 0x0660 && c <= 0x0669) return c - 0x0660 + 0x30;
                      if (c >= 0x06f0 && c <= 0x06f9) return c - 0x06f0 + 0x30;
                      return c;
                    }),
                  );
                  final number = RegExp(r'^[0-9]+$').hasMatch(text)
                      ? int.tryParse(text)
                      : null;
                  if (number == null) {
                    setState(() => failed = true);
                    return;
                  }
                  setState(() {
                    saving = true;
                    failed = false;
                  });
                  try {
                    await widget.service.setDailyValue(
                      operationId: operationId,
                      id: widget.day.constantId,
                      date: widget.day.date,
                      value:
                          measurement.type == MeasurementType.quantity ||
                              measurement.type == MeasurementType.duration
                          ? text
                          : number,
                      unit: unit,
                      confirmAfterActivation: confirmed,
                    );
                    if (context.mounted) Navigator.pop(context);
                  } catch (_) {
                    if (mounted) {
                      setState(() {
                        saving = false;
                        failed = true;
                      });
                    }
                  }
                },
          child: Text(labels.save),
        ),
      ],
    );
  }
}

final class _AbstinenceRecording extends StatefulWidget {
  const _AbstinenceRecording({required this.service, required this.day});
  final DailyConstantsService service;
  final ScheduledDay day;
  @override
  State<_AbstinenceRecording> createState() => _AbstinenceRecordingState();
}

final class _AbstinenceRecordingState extends State<_AbstinenceRecording> {
  bool? violation;
  bool saving = false;
  bool failed = false;
  String operationId = const Uuid().v4();

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(labels.abstinenceRecordTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(labels.abstinenceRecordExplanation),
          RadioGroup<bool>(
            groupValue: violation,
            onChanged: (value) {
              if (saving) return;
              setState(() {
                violation = value;
                operationId = const Uuid().v4();
                failed = false;
              });
            },
            child: Column(
              children: [
                RadioListTile<bool>(
                  value: true,
                  title: Text(labels.abstinenceViolation),
                ),
                RadioListTile<bool>(
                  value: false,
                  title: Text(labels.abstinenceCorrectViolation),
                ),
              ],
            ),
          ),
          if (failed) Text(labels.constantSaveFailed),
        ],
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: Text(labels.cancel),
        ),
        TextButton(
          onPressed: saving || violation == null
              ? null
              : () async {
                  setState(() {
                    saving = true;
                    failed = false;
                  });
                  try {
                    await widget.service.setAbstinenceViolation(
                      operationId: operationId,
                      id: widget.day.constantId,
                      date: widget.day.date,
                      violation: violation!,
                    );
                    if (context.mounted) Navigator.pop(context);
                  } catch (_) {
                    if (mounted) {
                      setState(() {
                        saving = false;
                        failed = true;
                      });
                    }
                  }
                },
          child: Text(labels.save),
        ),
      ],
    );
  }
}
