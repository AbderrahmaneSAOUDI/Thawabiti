import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../models/mod_measurement.dart';
import '../models/mod_daily_record.dart';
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
    await showLocalRecording(context, widget.service, day);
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

/// Reused for eligible current and historical dates; service revalidates on save.
Future<void> showLocalRecording(
  BuildContext context,
  DailyConstantsService service,
  ScheduledDay day,
) async {
  DailyRecord? existing;
  try {
    final report = await service.measurementReport(
      day.constantId,
      day.date,
      day.date,
    );
    existing = report.days.single.record;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).storageUnavailable),
        ),
      );
    }
    return;
  }
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (context) => switch (day.criteria!.measurement.type) {
      MeasurementType.boolean => _BooleanRecording(
        service: service,
        day: day,
        existing: existing,
      ),
      MeasurementType.time => _TimeRecording(
        service: service,
        day: day,
        existing: existing,
      ),
      MeasurementType.abstinence => _AbstinenceRecording(
        service: service,
        day: day,
        existing: existing,
      ),
      _ => _NumericRecording(service: service, day: day, existing: existing),
    },
  );
}

final class _BooleanRecording extends StatefulWidget {
  const _BooleanRecording({
    required this.service,
    required this.day,
    required this.existing,
  });
  final DailyConstantsService service;
  final ScheduledDay day;
  final DailyRecord? existing;
  @override
  State<_BooleanRecording> createState() => _BooleanRecordingState();
}

final class _BooleanRecordingState extends State<_BooleanRecording> {
  late bool? value = widget.existing?.booleanValue;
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
  const _NumericRecording({
    required this.service,
    required this.day,
    required this.existing,
  });
  final DailyConstantsService service;
  final ScheduledDay day;
  final DailyRecord? existing;
  @override
  State<_NumericRecording> createState() => _NumericRecordingState();
}

final class _NumericRecordingState extends State<_NumericRecording> {
  late final input = TextEditingController(
    text: widget.existing?.numericValue?.toString(),
  );
  late String unit =
      widget.day.criteria!.measurement.type == MeasurementType.duration
      ? 'ms'
      : widget.day.criteria!.measurement.unit!;
  String? lastIntent;
  void resetIntent() {
    operationId = const Uuid().v4();
    lastIntent = null;
  }

  Future<void> adjust(int direction) async {
    final intent = 'adjust:$direction:$unit:$confirmed';
    if (lastIntent != intent) {
      resetIntent();
      lastIntent = intent;
    }
    setState(() {
      saving = true;
      failed = false;
    });
    try {
      await widget.service.adjustDailyValue(
        operationId: operationId,
        id: widget.day.constantId,
        date: widget.day.date,
        delta: widget.day.criteria!.measurement.type == MeasurementType.count
            ? direction
            : direction.toString(),
        unit: unit,
        confirmAfterActivation: confirmed,
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          failed = true;
        });
      }
    }
  }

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
    final units = switch (measurement.type) {
      MeasurementType.duration => ['ms', 'min', 'h'],
      MeasurementType.quantity
          when measurement.unit == 'mL' || measurement.unit == 'L' =>
        ['mL', 'L'],
      MeasurementType.quantity
          when measurement.unit == 'm' || measurement.unit == 'km' =>
        ['m', 'km'],
      _ => [unit],
    };
    return AlertDialog(
      title: Text(labels.recordTotal),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (units.length > 1)
            DropdownButtonFormField<String>(
              initialValue: unit,
              decoration: InputDecoration(labelText: labels.recordInputUnit),
              items: [
                for (final option in units)
                  DropdownMenuItem(value: option, child: Text(option)),
              ],
              onChanged: saving
                  ? null
                  : (value) {
                      if (value == null || value == unit) return;
                      setState(() {
                        unit = value;
                        input.clear();
                        resetIntent();
                        failed = false;
                      });
                    },
            ),
          if (widget.existing != null)
            Text(
              '${labels.historyActual}: ${widget.existing!.numericValue} ${measurement.type == MeasurementType.duration ? 'ms' : measurement.unit}',
            ),
          TextField(
            controller: input,
            enabled: !saving,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: '${labels.recordTotal} ($unit)',
            ),
            onChanged: (_) => setState(() {
              resetIntent();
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
                      resetIntent();
                    }),
              title: Text(labels.recordAfterActivation),
            ),
          Text(labels.adjustSavedTotal),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: saving || (partial && !confirmed)
                    ? null
                    : () => adjust(-1),
                child: Text('−1 $unit'),
              ),
              TextButton(
                onPressed: saving || (partial && !confirmed)
                    ? null
                    : () => adjust(1),
                child: Text('+1 $unit'),
              ),
            ],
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
                      if (c == 0x066b) return 0x2e;
                      return c;
                    }),
                  );
                  final number = int.tryParse(text);
                  final valid = measurement.type == MeasurementType.count
                      ? RegExp(r'^[0-9]+$').hasMatch(text) && number != null
                      : RegExp(r'^[0-9]+(?:\.[0-9]+)?$').hasMatch(text);
                  if (!valid) {
                    setState(() => failed = true);
                    return;
                  }
                  if (lastIntent != 'set') {
                    resetIntent();
                    lastIntent = 'set';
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
                          : number!,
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
  const _AbstinenceRecording({
    required this.service,
    required this.day,
    required this.existing,
  });
  final DailyConstantsService service;
  final ScheduledDay day;
  final DailyRecord? existing;
  @override
  State<_AbstinenceRecording> createState() => _AbstinenceRecordingState();
}

final class _AbstinenceRecordingState extends State<_AbstinenceRecording> {
  late bool? violation = widget.existing?.violationRecorded;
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

final class _TimeRecording extends StatefulWidget {
  const _TimeRecording({
    required this.service,
    required this.day,
    required this.existing,
  });
  final DailyConstantsService service;
  final ScheduledDay day;
  final DailyRecord? existing;
  @override
  State<_TimeRecording> createState() => _TimeRecordingState();
}

final class _TimeRecordingState extends State<_TimeRecording> {
  late final initialTime = () {
    final occurred = widget.existing?.occurredAt;
    if (occurred == null) return '';
    final logical = DateTime.fromMillisecondsSinceEpoch(
      occurred + Duration.millisecondsPerHour,
      isUtc: true,
    );
    return '${logical.hour.toString().padLeft(2, '0')}:${logical.minute.toString().padLeft(2, '0')}';
  }();
  late final input = TextEditingController(text: initialTime);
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
    return AlertDialog(
      title: Text(labels.recordTime),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(labels.recordTimeExplanation),
          TextField(
            controller: input,
            enabled: !saving,
            keyboardType: TextInputType.datetime,
            decoration: const InputDecoration(hintText: 'HH:mm'),
            onChanged: (_) => setState(() {
              operationId = const Uuid().v4();
              failed = false;
            }),
          ),
          if (failed) Text(labels.invalidTimeRecording),
        ],
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: Text(labels.cancel),
        ),
        TextButton(
          onPressed: saving
              ? null
              : () async {
                  final text = String.fromCharCodes(
                    input.text.trim().runes.map((c) {
                      if (c >= 0x0660 && c <= 0x0669) return c - 0x0660 + 0x30;
                      if (c >= 0x06f0 && c <= 0x06f9) return c - 0x06f0 + 0x30;
                      return c;
                    }),
                  );
                  final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(text);
                  final hour = match == null ? null : int.tryParse(match[1]!);
                  final minute = match == null ? null : int.tryParse(match[2]!);
                  if (hour == null ||
                      minute == null ||
                      hour > 23 ||
                      minute > 59) {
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
                          text == initialTime &&
                              widget.existing?.occurredAt != null
                          ? widget.existing!.occurredAt!
                          : widget.day.dayStart +
                                (hour * 60 + minute) *
                                    Duration.millisecondsPerMinute,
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
