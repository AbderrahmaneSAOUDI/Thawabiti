import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/time/mod_recurrence.dart';
import '../../../core/time/logical_calendar.dart';
import '../../../shared/widgets/c_glass_surface.dart';
import '../models/mod_constant_change.dart';
import '../models/mod_daily_constant.dart';
import '../models/mod_measurement.dart';
import '../models/mod_lifecycle_transition.dart';
import '../services/schedule_resolver.dart';
import '../services/daily_constants_service.dart';
import '../widgets/c_constant_icon.dart';

/// Local management screen. Its caller must enforce device initialization.
final class ConstantsManagement extends StatefulWidget {
  const ConstantsManagement({super.key, required this.service});

  final DailyConstantsService service;

  @override
  State<ConstantsManagement> createState() => _ConstantsManagementState();
}

final class _ConstantsManagementState extends State<ConstantsManagement> {
  late Future<ScheduleSnapshot> constants;
  bool archived = false;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    constants = widget.service.schedule();
  }

  Future<void> create() async {
    final labels = AppLocalizations.of(context);
    final input = await showDialog<(String, Criteria, Start, String?, String?)>(
      context: context,
      builder: (context) => _CreateDialog(labels: labels),
    );
    if (!mounted || input == null) return;
    setState(() => saving = true);
    try {
      final request = CreateConstant(
        const Uuid().v4(),
        input.$1,
        input.$2,
        colorKey: input.$4,
        iconKey: input.$5,
        start: input.$3,
      );
      ChangePreview? confirmed;
      if (input.$3.mode == StartMode.today) {
        final preview = await widget.service.preview(request);
        if (!mounted) return;
        final accepted = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(labels.startToday),
            content: Text(
              preview.lacksTimeOpportunity
                  ? labels.startTodayNoTimeOpportunity
                  : labels.startTodayImpact,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(labels.cancel),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(labels.confirmStart),
              ),
            ],
          ),
        );
        if (accepted != true || !mounted) return;
        confirmed = preview;
      }
      await widget.service.createConstant(request, confirmed: confirmed);
      if (mounted) {
        setState(() {
          constants = widget.service.schedule();
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(labels.constantSaveFailed)));
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> editDetails(DailyConstant constant) async {
    final labels = AppLocalizations.of(context);
    final result = await showDialog<(String, String, String?, String?)>(
      context: context,
      builder: (context) => _DetailsDialog(constant: constant, labels: labels),
    );
    if (!mounted || result == null) return;
    setState(() => saving = true);
    String? optional(String text) => text.trim().isEmpty ? null : text.trim();
    try {
      await widget.service.updateDetails(
        UpdateDetails(
          const Uuid().v4(),
          constant.id,
          name: result.$1.trim(),
          description: Field(optional(result.$2)),
          colorKey: Field(result.$3),
          iconKey: Field(result.$4),
        ),
      );
      if (mounted) {
        setState(() {
          constants = widget.service.schedule();
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(labels.constantSaveFailed)));
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> editCriteria(DailyConstant constant) async {
    final labels = AppLocalizations.of(context);
    setState(() => saving = true);
    try {
      final probe = await widget.service.preview(
        UpdateDetails(
          const Uuid().v4(),
          constant.id,
          name: '${constant.name} ',
        ),
      );
      if (!mounted) return;
      final pending = constant.futureAt(probe.now);
      if (pending != null) {
        final cancelPending = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(labels.pendingCriteria),
            content: Text(labels.pendingCriteriaChoice),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(labels.cancel),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(labels.cancelPendingCriteria),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(labels.editCriteria),
              ),
            ],
          ),
        );
        if (cancelPending == null || !mounted) return;
        if (cancelPending) {
          final request = CancelCriteria(
            const Uuid().v4(),
            constant.id,
            pending.versionNo,
          );
          final preview = await widget.service.preview(request);
          if (!mounted) return;
          final accepted = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(labels.cancelPendingCriteria),
              content: Text(labels.cancelPendingImpact),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(labels.cancel),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(labels.confirmChange),
                ),
              ],
            ),
          );
          if (accepted != true || !mounted) return;
          await widget.service.cancelCriteriaChange(
            request,
            confirmed: preview,
          );
          if (mounted) {
            setState(() {
              constants = widget.service.schedule();
            });
          }
          return;
        }
      }
      final initial = constant.effectiveAt(probe.now) == null;
      final baseline = pending ?? constant.criteriaVersions.last;
      final result =
          await showDialog<(String, Criteria, Start, String?, String?)>(
            context: context,
            builder: (context) => _CreateDialog(
              labels: labels,
              initial: Criteria.from(baseline),
              existingName: constant.name,
            ),
          );
      if (result == null || !mounted) return;
      final id = const Uuid().v4();
      final ConstantChange request = initial
          ? UpdateInitial(id, constant.id, criteria: result.$2)
          : pending != null
          ? EditFuture(id, constant.id, pending.versionNo, result.$2)
          : ScheduleCriteria(id, constant.id, result.$2);
      final preview = await widget.service.preview(request);
      if (!mounted) return;
      final effective = LogicalCalendar.logicalDate(preview.effectiveAt);
      final previousText = _criteriaText(
        Criteria.from(baseline),
        labels,
        Localizations.localeOf(context),
      );
      final proposedText = _criteriaText(
        preview.proposed,
        labels,
        Localizations.localeOf(context),
      );
      final accepted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(labels.criteriaImpact),
          content: Text(
            '${labels.criteriaEffective}: $effective\n${labels.criteriaPrevious}: $previousText\n${labels.criteriaProposed}: $proposedText\n${labels.criteriaHistoryPreserved}\n${preview.newStreakSegment ? labels.criteriaNewStreak : labels.criteriaSameStreak}\n${preview.excludesEarlierWeekDays ? labels.criteriaExcludedDays : ''}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(labels.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(labels.confirmChange),
            ),
          ],
        ),
      );
      if (accepted != true || !mounted) return;
      switch (request) {
        case UpdateInitial():
          await widget.service.updateInitialCriteria(
            request,
            confirmed: preview,
          );
        case EditFuture():
          await widget.service.editCriteriaChange(request, confirmed: preview);
        case ScheduleCriteria():
          await widget.service.scheduleCriteriaChange(
            request,
            confirmed: preview,
          );
        default:
          throw StateError('Unexpected criteria change');
      }
      if (mounted) {
        setState(() {
          constants = widget.service.schedule();
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(labels.constantSaveFailed)));
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> changeLifecycle(
    DailyConstant constant,
    LifecycleState target,
  ) async {
    final labels = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(labels.lifecycleChange),
        content: Text(labels.lifecycleProtection),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(labels.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(labels.confirmChange),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => saving = true);
    try {
      await widget.service.changeLifecycle(
        operationId: const Uuid().v4(),
        id: constant.id,
        target: target,
      );
      if (mounted) {
        setState(() {
          constants = widget.service.schedule();
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(labels.constantSaveFailed)));
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    final nested = GlassBackdrop.hasAncestor(context);
    final title = Text(labels.constantsTitle);
    final actions = [
      TextButton(
        onPressed: () => setState(() => archived = !archived),
        child: Text(archived ? labels.showCurrent : labels.showArchived),
      ),
    ];
    return GlassBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: nested
            ? AppBar(
                title: title,
                actions: actions,
                backgroundColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
              )
            : GlassAppBar(title: title, actions: actions),
        body: FutureBuilder<ScheduleSnapshot>(
          future: constants,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: Text(labels.storageUnavailable));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final data = snapshot.requireData;
            final instant = data.time.trustedNow;
            final values = data.schedules.values.where((schedule) {
              if (instant == null) return !archived;
              return (schedule.resolveLifecycle(instant) ==
                      LifecycleState.archived) ==
                  archived;
            }).toList();
            if (values.isEmpty) return Center(child: Text(labels.noConstants));
            return ListView.builder(
              padding: const EdgeInsetsDirectional.only(top: 8, bottom: 88),
              itemCount: values.length,
              itemBuilder: (context, index) {
                final schedule = values[index];
                final constant = schedule.constant;
                final state = instant == null
                    ? null
                    : schedule.resolveLifecycle(instant);
                return GlassCard(
                  margin: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 4),
                  child: ListTile(
                    leading: ConstantIcon(
                      iconKey: constant.iconKey,
                      colorKey: constant.colorKey,
                    ),
                    title: Text(constant.name),
                    subtitle: Text(switch (state) {
                      LifecycleState.active => labels.lifecycleActive,
                      LifecycleState.paused => labels.lifecyclePaused,
                      LifecycleState.archived => labels.lifecycleArchived,
                      null => labels.lifecycleUnknown,
                    }),
                    onTap: saving ? null : () => editDetails(constant),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: saving
                              ? null
                              : () => editCriteria(constant),
                          tooltip: labels.editCriteria,
                          icon: const Icon(Icons.tune),
                        ),
                        PopupMenuButton<LifecycleState>(
                          enabled: !saving && state != null,
                          onSelected: (target) =>
                              changeLifecycle(constant, target),
                          itemBuilder: (context) => [
                            if (state == LifecycleState.active)
                              PopupMenuItem(
                                value: LifecycleState.paused,
                                child: Text(labels.pauseConstant),
                              ),
                            if (state == LifecycleState.paused)
                              PopupMenuItem(
                                value: LifecycleState.active,
                                child: Text(labels.resumeConstant),
                              ),
                            if (state == LifecycleState.archived)
                              PopupMenuItem(
                                value: LifecycleState.active,
                                child: Text(labels.reactivateConstant),
                              ),
                            if (state != LifecycleState.archived)
                              PopupMenuItem(
                                value: LifecycleState.archived,
                                child: Text(labels.archiveConstant),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: saving ? null : create,
          icon: const Icon(Icons.add),
          label: Text(labels.createConstant),
        ),
      ),
    );
  }
}

String _criteriaText(
  Criteria criteria,
  AppLocalizations labels,
  Locale locale,
) {
  final m = criteria.measurement;
  final type = switch (m.type) {
    MeasurementType.boolean => labels.measurementBoolean,
    MeasurementType.abstinence => labels.measurementAbstinence,
    MeasurementType.count => labels.measurementCount,
    MeasurementType.duration => labels.measurementDuration,
    MeasurementType.quantity => labels.measurementQuantity,
    MeasurementType.time => labels.measurementTime,
  };
  final comparator = switch (m.comparison) {
    NumericComparison.atLeast => labels.atLeast,
    NumericComparison.atMost => labels.atMost,
    NumericComparison.exactly => labels.exactly,
    null => switch (m.timeTarget?.comparison) {
      TimeComparison.before => labels.timeBefore,
      TimeComparison.at => labels.timeAt,
      TimeComparison.after => labels.timeAfter,
      null => '',
    },
  };
  final t = m.timeTarget;
  final value = t == null
      ? (m.targetValue?.toString() ?? '')
      : '${(t.minute ~/ 60).toString().padLeft(2, '0')}:${(t.minute % 60).toString().padLeft(2, '0')}';
  final unit = m.type == MeasurementType.duration
      ? labels.millisecondsUnit
      : (m.unit ?? '');
  final schedule = switch (criteria.recurrence.type) {
    RecurrenceType.daily => labels.recurrenceDaily,
    RecurrenceType.weeklyQuota =>
      '${labels.recurrenceQuota}: ${criteria.recurrence.weeklyQuota}',
    RecurrenceType.specificDays => [
      for (final d in [6, 7, 1, 2, 3, 4, 5])
        if (criteria.recurrence.weekdaysMask! & Recurrence.weekdayBit(d) != 0)
          DateFormat.EEEE(locale.toString()).format(DateTime(2024, 1, d)),
    ].join(', '),
  };
  return '$type $comparator $value $unit — $schedule';
}

final class _DetailsDialog extends StatefulWidget {
  const _DetailsDialog({required this.constant, required this.labels});
  final DailyConstant constant;
  final AppLocalizations labels;
  @override
  State<_DetailsDialog> createState() => _DetailsDialogState();
}

final class _DetailsDialogState extends State<_DetailsDialog> {
  late final name = TextEditingController(text: widget.constant.name);
  late final description = TextEditingController(
    text: widget.constant.description ?? '',
  );
  late String colorKey = widget.constant.colorKey ?? '';
  late String iconKey = widget.constant.iconKey ?? '';
  bool invalid = false;
  @override
  void dispose() {
    name.dispose();
    description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.labels.editDetails),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: name,
            decoration: InputDecoration(labelText: widget.labels.constantName),
          ),
          TextField(
            controller: description,
            decoration: InputDecoration(
              labelText: widget.labels.constantDescription,
            ),
          ),
          ConstantAppearanceFields(
            colorKey: colorKey,
            iconKey: iconKey,
            labels: widget.labels,
            onColorChanged: (value) => setState(() => colorKey = value),
            onIconChanged: (value) => setState(() => iconKey = value),
          ),
          if (invalid) Text(widget.labels.invalidConstantInput),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(widget.labels.cancel),
      ),
      TextButton(
        onPressed: () {
          if (name.text.trim().isEmpty) {
            setState(() => invalid = true);
            return;
          }
          Navigator.pop(context, (
            name.text,
            description.text,
            colorKey.isEmpty ? null : colorKey,
            iconKey.isEmpty ? null : iconKey,
          ));
        },
        child: Text(widget.labels.save),
      ),
    ],
  );
}

final class _CreateDialog extends StatefulWidget {
  const _CreateDialog({required this.labels, this.initial, this.existingName});
  final AppLocalizations labels;
  final Criteria? initial;
  final String? existingName;

  @override
  State<_CreateDialog> createState() => _CreateDialogState();
}

String _normalizeDigits(String input) => String.fromCharCodes(
  input.runes.map((c) {
    if (c >= 0x0660 && c <= 0x0669) return c - 0x0660 + 0x30;
    if (c >= 0x06f0 && c <= 0x06f9) return c - 0x06f0 + 0x30;
    return c;
  }),
);

final class _CreateDialogState extends State<_CreateDialog> {
  final name = TextEditingController();
  final target = TextEditingController();
  final unit = TextEditingController();
  final startDate = TextEditingController();
  StartMode startMode = StartMode.tomorrow;
  NumericComparison comparison = NumericComparison.atLeast;
  TimeComparison timeComparison = TimeComparison.at;
  bool invalid = false;
  RecurrenceType recurrence = RecurrenceType.daily;
  MeasurementType measurement = MeasurementType.boolean;
  String colorKey = '';
  String iconKey = '';
  int weekdays = 0;
  int quota = 1;

  @override
  void initState() {
    super.initState();
    final criteria = widget.initial;
    if (criteria == null) return;
    name.text = widget.existingName ?? '';
    measurement = criteria.measurement.type;
    comparison = criteria.measurement.comparison ?? NumericComparison.atLeast;
    timeComparison =
        criteria.measurement.timeTarget?.comparison ?? TimeComparison.at;
    final time = criteria.measurement.timeTarget;
    target.text = time == null
        ? (criteria.measurement.targetValue?.toString() ?? '')
        : '${(time.minute ~/ 60).toString().padLeft(2, '0')}:${(time.minute % 60).toString().padLeft(2, '0')}';
    unit.text = criteria.measurement.unit ?? '';
    recurrence = criteria.recurrence.type;
    weekdays = criteria.recurrence.weekdaysMask ?? 0;
    quota = criteria.recurrence.weeklyQuota ?? 1;
  }

  @override
  void dispose() {
    name.dispose();
    target.dispose();
    unit.dispose();
    startDate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.initial == null
          ? widget.labels.createConstant
          : widget.labels.editCriteria,
    ),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.initial == null)
            DropdownButtonFormField<StartMode>(
              initialValue: startMode,
              decoration: InputDecoration(labelText: widget.labels.startDate),
              items: [
                DropdownMenuItem(
                  value: StartMode.tomorrow,
                  child: Text(widget.labels.startTomorrow),
                ),
                DropdownMenuItem(
                  value: StartMode.today,
                  child: Text(widget.labels.startToday),
                ),
                DropdownMenuItem(
                  value: StartMode.date,
                  child: Text(widget.labels.startFuture),
                ),
              ],
              onChanged: (value) => setState(() => startMode = value!),
            ),
          if (widget.initial == null && startMode == StartMode.date)
            TextField(
              controller: startDate,
              keyboardType: TextInputType.datetime,
              decoration: InputDecoration(
                labelText: widget.labels.startDate,
                hintText: 'YYYY-MM-DD',
              ),
            ),
          if (widget.initial == null)
            TextField(
              controller: name,
              autofocus: true,
              decoration: InputDecoration(
                labelText: widget.labels.constantName,
              ),
            ),
          DropdownButtonFormField<MeasurementType>(
            initialValue: measurement,
            decoration: InputDecoration(labelText: widget.labels.measurement),
            items: [
              DropdownMenuItem(
                value: MeasurementType.boolean,
                child: Text(widget.labels.measurementBoolean),
              ),
              DropdownMenuItem(
                value: MeasurementType.count,
                child: Text(widget.labels.measurementCount),
              ),
              DropdownMenuItem(
                value: MeasurementType.duration,
                child: Text(widget.labels.measurementDuration),
              ),
              DropdownMenuItem(
                value: MeasurementType.quantity,
                child: Text(widget.labels.measurementQuantity),
              ),
              DropdownMenuItem(
                value: MeasurementType.time,
                child: Text(widget.labels.measurementTime),
              ),
              DropdownMenuItem(
                value: MeasurementType.abstinence,
                child: Text(widget.labels.measurementAbstinence),
              ),
            ],
            onChanged: (value) => setState(() => measurement = value!),
          ),
          if (measurement == MeasurementType.count ||
              measurement == MeasurementType.duration ||
              measurement == MeasurementType.quantity) ...[
            DropdownButtonFormField<NumericComparison>(
              initialValue: comparison,
              decoration: InputDecoration(labelText: widget.labels.comparison),
              items: [
                DropdownMenuItem(
                  value: NumericComparison.atLeast,
                  child: Text(widget.labels.atLeast),
                ),
                DropdownMenuItem(
                  value: NumericComparison.atMost,
                  child: Text(widget.labels.atMost),
                ),
                DropdownMenuItem(
                  value: NumericComparison.exactly,
                  child: Text(widget.labels.exactly),
                ),
              ],
              onChanged: (value) => setState(() => comparison = value!),
            ),
            TextField(
              controller: target,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: measurement == MeasurementType.duration
                    ? widget.labels.durationTarget
                    : widget.labels.target,
              ),
            ),
            if (measurement != MeasurementType.duration)
              TextField(
                controller: unit,
                decoration: InputDecoration(
                  labelText: measurement == MeasurementType.quantity
                      ? widget.labels.storageUnit
                      : widget.labels.countUnit,
                ),
              ),
          ],
          if (measurement == MeasurementType.time) ...[
            DropdownButtonFormField<TimeComparison>(
              initialValue: timeComparison,
              decoration: InputDecoration(labelText: widget.labels.comparison),
              items: [
                DropdownMenuItem(
                  value: TimeComparison.before,
                  child: Text(widget.labels.timeBefore),
                ),
                DropdownMenuItem(
                  value: TimeComparison.at,
                  child: Text(widget.labels.timeAt),
                ),
                DropdownMenuItem(
                  value: TimeComparison.after,
                  child: Text(widget.labels.timeAfter),
                ),
              ],
              onChanged: (value) => setState(() => timeComparison = value!),
            ),
            TextField(
              controller: target,
              keyboardType: TextInputType.datetime,
              decoration: InputDecoration(
                labelText: widget.labels.timeTarget,
                hintText: 'HH:mm',
              ),
            ),
          ],
          if (invalid)
            Text(
              widget.labels.invalidConstantInput,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          DropdownButtonFormField<RecurrenceType>(
            initialValue: recurrence,
            decoration: InputDecoration(labelText: widget.labels.recurrence),
            items: [
              DropdownMenuItem(
                value: RecurrenceType.daily,
                child: Text(widget.labels.recurrenceDaily),
              ),
              DropdownMenuItem(
                value: RecurrenceType.specificDays,
                child: Text(widget.labels.recurrenceDays),
              ),
              DropdownMenuItem(
                value: RecurrenceType.weeklyQuota,
                child: Text(widget.labels.recurrenceQuota),
              ),
            ],
            onChanged: (value) => setState(() => recurrence = value!),
          ),
          if (recurrence == RecurrenceType.specificDays)
            for (final day in [6, 7, 1, 2, 3, 4, 5])
              CheckboxListTile(
                title: Text(
                  DateFormat.EEEE(Localizations.localeOf(context).toString())
                      .format(DateTime(2024, 1, day)),
                ),
                value: weekdays & Recurrence.weekdayBit(day) != 0,
                onChanged: (selected) => setState(() {
                  final bit = Recurrence.weekdayBit(day);
                  weekdays = selected! ? weekdays | bit : weekdays & ~bit;
                }),
              ),
          if (recurrence == RecurrenceType.weeklyQuota)
            DropdownButtonFormField<int>(
              initialValue: quota,
              decoration: InputDecoration(labelText: widget.labels.quotaDays),
              items: [
                for (var n = 1; n <= 7; n++)
                  DropdownMenuItem(value: n, child: Text('$n')),
              ],
              onChanged: (value) => setState(() => quota = value!),
            ),
          if (widget.initial == null)
            ConstantAppearanceFields(
              colorKey: colorKey,
              iconKey: iconKey,
              labels: widget.labels,
              onColorChanged: (value) => setState(() => colorKey = value),
              onIconChanged: (value) => setState(() => iconKey = value),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(widget.labels.cancel),
      ),
      TextButton(
        onPressed: () {
          final value = name.text.trim();
          if (value.isEmpty ||
              (recurrence == RecurrenceType.specificDays && weekdays == 0)) {
            setState(() => invalid = true);
            return;
          }
          final schedule = switch (recurrence) {
            RecurrenceType.daily => const Recurrence.daily(),
            RecurrenceType.specificDays => Recurrence.specificDays(weekdays),
            RecurrenceType.weeklyQuota => Recurrence.weeklyQuota(quota),
          };
          try {
            final Measurement kind;
            if (measurement == MeasurementType.count ||
                measurement == MeasurementType.duration ||
                measurement == MeasurementType.quantity) {
              final text = _normalizeDigits(target.text.trim());
              if (!RegExp(r'^[0-9]+$').hasMatch(text)) {
                throw const FormatException();
              }
              final value = int.parse(text);
              kind = switch (measurement) {
                MeasurementType.count => Measurement.count(
                  comparison,
                  value,
                  unit: unit.text.trim(),
                ),
                MeasurementType.duration => Measurement.duration(
                  comparison,
                  value,
                ),
                MeasurementType.quantity => Measurement.quantity(
                  comparison,
                  value,
                  unit: unit.text.trim(),
                ),
                _ => throw StateError("Unexpected measurement"),
              };
            } else if (measurement == MeasurementType.time) {
              final match = RegExp(r'^([0-9]{2}):([0-9]{2})$')
                  .firstMatch(_normalizeDigits(target.text.trim()));
              if (match == null) throw const FormatException();
              final hour = int.parse(match.group(1)!);
              final minute = int.parse(match.group(2)!);
              if (hour > 23 || minute > 59) throw const FormatException();
              kind = Measurement.time(timeComparison, hour * 60 + minute);
            } else {
              kind = measurement == MeasurementType.boolean
                  ? const Measurement.boolean()
                  : const Measurement.abstinence();
            }
            final start = switch (startMode) {
              StartMode.tomorrow => const Start.tomorrow(),
              StartMode.today => const Start.today(),
              StartMode.date => Start.on(
                _normalizeDigits(startDate.text.trim()),
              ),
            };
            if (start.date != null) LogicalCalendar.dayStart(start.date!);
            Navigator.pop(context, (
              value,
              Criteria(kind, schedule),
              start,
              colorKey.isEmpty ? null : colorKey,
              iconKey.isEmpty ? null : iconKey,
            ));
          } on ArgumentError {
            setState(() => invalid = true);
          } on FormatException {
            setState(() => invalid = true);
          }
        },
        child: Text(widget.labels.save),
      ),
    ],
  );
}
