import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/time/logical_calendar.dart';
import '../../../shared/widgets/c_glass_surface.dart';
import '../models/mod_daily_record.dart';
import '../models/mod_measurement.dart';
import '../services/daily_constants_service.dart';
import '../services/measurement_report.dart';
import '../services/schedule_resolver.dart';
import 's_local_today.dart';
import '../widgets/c_constant_icon.dart';

/// History remains isolated from production until device initialization is complete.
final class LocalHistory extends StatefulWidget {
  const LocalHistory({super.key, required this.service});
  final DailyConstantsService service;
  @override
  State<LocalHistory> createState() => _LocalHistoryState();
}

final class _LocalHistoryState extends State<LocalHistory> {
  String? date;
  late Future<ScheduleSnapshot> snapshot = widget.service.schedule();
  void refresh() => setState(() {
    snapshot = widget.service.schedule();
  });

  Future<void> action(
    ScheduledDay day,
    String kind, {
    String? existingReason,
  }) async {
    final labels = AppLocalizations.of(context);
    var reason = existingReason ?? '';
    var id = const Uuid().v4();
    var saving = false;
    var failed = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(switch (kind) {
            'excuse' => labels.historyExcuse,
            'removeExcuse' => labels.historyRemoveExcuse,
            'removeRecord' => labels.historyRemoveRecord,
            _ => labels.historyConfirmAbstinence,
          }),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (kind == 'excuse')
                TextFormField(
                  initialValue: reason,
                  onChanged: (value) {
                    reason = value;
                    id = const Uuid().v4();
                  },
                  enabled: !saving,
                  decoration: InputDecoration(labelText: labels.historyReason),
                ),
              if (kind == 'confirm') Text(labels.historyConfirmExplanation),
              if (failed) Text(labels.constantSaveFailed),
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: Text(labels.cancel),
            ),
            TextButton(
              onPressed: saving
                  ? null
                  : () async {
                      setDialogState(() {
                        saving = true;
                        failed = false;
                      });
                      try {
                        switch (kind) {
                          case 'excuse':
                            await widget.service.saveExcuse(
                              operationId: id,
                              id: day.constantId,
                              date: day.date,
                              reason: reason.isEmpty ? null : reason,
                            );
                          case 'removeExcuse':
                            await widget.service.removeExcuse(
                              operationId: id,
                              id: day.constantId,
                              date: day.date,
                            );
                          case 'removeRecord':
                            await widget.service.removeDailyRecord(
                              operationId: id,
                              id: day.constantId,
                              date: day.date,
                            );
                          case 'confirm':
                            await widget.service.confirmAbstinence(
                              operationId: id,
                              id: day.constantId,
                              date: day.date,
                            );
                        }
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                      } catch (_) {
                        if (dialogContext.mounted) {
                          setDialogState(() {
                            saving = false;
                            failed = true;
                          });
                        }
                      }
                    },
              child: Text(labels.save),
            ),
          ],
        ),
      ),
    );
    if (mounted) refresh();
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    return FutureBuilder<ScheduleSnapshot>(
      future: snapshot,
      builder: (context, result) {
        if (result.hasError) {
          return Center(child: Text(labels.storageUnavailable));
        }
        if (!result.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final data = result.requireData;
        final trusted = data.time.trustedNow != null;
        String? today = data.time.logicalDate;
        if (today == null) {
          try {
            today = LogicalCalendar.logicalDate(
              data.time.checkpoint.acceptedThrough - 1,
            );
          } on RangeError {
            return Center(child: Text(labels.clockWarning));
          }
        }
        final selected = date != null && date!.compareTo(today) <= 0
            ? date!
            : today;
        return ListView(
          padding: const EdgeInsetsDirectional.all(20),
          children: [
            Text(
              labels.historyTitle,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            if (!trusted) Text(labels.clockWarning),
            TextButton.icon(
              onPressed: () async {
                final chosen = await showDatePicker(
                  context: context,
                  initialDate: DateTime.parse(selected),
                  firstDate: DateTime(1),
                  lastDate: DateTime.parse(today!),
                );
                if (chosen != null && mounted) {
                  setState(
                    () => date = chosen.toIso8601String().substring(0, 10),
                  );
                }
              },
              icon: const Icon(Icons.calendar_today),
              label: Text(selected, textDirection: TextDirection.ltr),
            ),
            for (final schedule in data.schedules.values)
              if (schedule.resolveDay(selected).structurallyEligible &&
                  !schedule.resolveDay(selected).isProjection)
                FutureBuilder<MeasurementReport>(
                  future: widget.service.measurementReport(
                    schedule.constant.id,
                    selected,
                    selected,
                  ),
                  builder: (context, report) {
                    if (report.hasError) return Text(labels.storageUnavailable);
                    if (!report.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (report.requireData.days.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    final entry = report.requireData.days.single;
                    final day = schedule.resolveDay(selected);
                    final status = switch (entry.evaluation.status) {
                      ObligationStatus.pending => labels.statusPending,
                      ObligationStatus.completed =>
                        entry.evaluation.isFinal
                            ? labels.statusCompleted
                            : labels.statusCompletedProvisional,
                      ObligationStatus.missed => labels.statusMissed,
                      ObligationStatus.excused =>
                        entry.evaluation.isFinal
                            ? labels.statusExcused
                            : labels.statusExcusedProvisional,
                      null => '',
                    };
                    final record = entry.record;
                    final actual = record == null
                        ? null
                        : switch (entry.criteria.measurement.type) {
                            MeasurementType.boolean =>
                              record.booleanValue!
                                  ? labels.booleanYes
                                  : labels.booleanNo,
                            MeasurementType.count || MeasurementType.quantity =>
                              '${record.numericValue} ${entry.criteria.measurement.unit}',
                            MeasurementType.duration =>
                              '${record.numericValue} ${labels.millisecondsUnit}',
                            MeasurementType.time => () {
                              final logical =
                                  DateTime.fromMillisecondsSinceEpoch(
                                    record.occurredAt! +
                                        Duration.millisecondsPerHour,
                                    isUtc: true,
                                  );
                              return '${logical.hour.toString().padLeft(2, '0')}:${logical.minute.toString().padLeft(2, '0')}';
                            }(),
                            MeasurementType.abstinence =>
                              record.violationRecorded!
                                  ? labels.abstinenceViolation
                                  : labels.historyNoViolation,
                          };
                    return GlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ListTile(
                            leading: ConstantIcon(
                              iconKey: schedule.constant.iconKey,
                              colorKey: schedule.constant.colorKey,
                            ),
                            title: Text(schedule.constant.name),
                            subtitle: Text(
                              '$status${actual == null ? '' : '\n${labels.historyActual}: $actual'}${entry.hasSavedExcuse ? '\n${labels.historyExcuseSaved}' : ''}',
                            ),
                          ),
                          if (trusted)
                            Wrap(
                              children: [
                                TextButton(
                                  onPressed: () async {
                                    await showLocalRecording(
                                      context,
                                      widget.service,
                                      day,
                                    );
                                    if (mounted) refresh();
                                  },
                                  child: Text(labels.historyEditRecord),
                                ),
                                if (entry.record != null)
                                  TextButton(
                                    onPressed: () =>
                                        action(day, 'removeRecord'),
                                    child: Text(labels.historyRemoveRecord),
                                  ),
                                TextButton(
                                  onPressed: () => action(
                                    day,
                                    'excuse',
                                    existingReason: entry.excuse?.reason,
                                  ),
                                  child: Text(labels.historyExcuse),
                                ),
                                if (entry.hasSavedExcuse)
                                  TextButton(
                                    onPressed: () =>
                                        action(day, 'removeExcuse'),
                                    child: Text(labels.historyRemoveExcuse),
                                  ),
                                if (day.isClosed &&
                                    day.criteria!.measurement.type ==
                                        MeasurementType.abstinence)
                                  TextButton(
                                    onPressed: () => action(day, 'confirm'),
                                    child: Text(
                                      labels.historyConfirmAbstinence,
                                    ),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    );
                  },
                ),
          ],
        );
      },
    );
  }
}
