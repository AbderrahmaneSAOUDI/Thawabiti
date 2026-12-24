import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/time/mod_recurrence.dart';
import '../models/mod_constant_change.dart';
import '../models/mod_daily_constant.dart';
import '../models/mod_measurement.dart';
import '../services/daily_constants_service.dart';

/// Local management screen. Its caller must enforce device initialization.
final class ConstantsManagement extends StatefulWidget {
  const ConstantsManagement({super.key, required this.service});

  final DailyConstantsService service;

  @override
  State<ConstantsManagement> createState() => _ConstantsManagementState();
}

final class _ConstantsManagementState extends State<ConstantsManagement> {
  late Future<List<DailyConstant>> constants;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    constants = widget.service.constants();
  }

  Future<void> create() async {
    final labels = AppLocalizations.of(context);
    final input = await showDialog<(String, Criteria)>(
      context: context,
      builder: (context) => _CreateDialog(labels: labels),
    );
    if (!mounted || input == null) return;
    setState(() => saving = true);
    try {
      await widget.service.createConstant(
        CreateConstant(const Uuid().v4(), input.$1, input.$2),
      );
      if (mounted) setState(() => constants = widget.service.constants());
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
    return Scaffold(
      appBar: AppBar(title: Text(labels.constantsTitle)),
      body: FutureBuilder<List<DailyConstant>>(
        future: constants,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(labels.storageUnavailable));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final values = snapshot.requireData;
          if (values.isEmpty) return Center(child: Text(labels.noConstants));
          return ListView.builder(
            itemCount: values.length,
            itemBuilder: (context, index) =>
                ListTile(title: Text(values[index].name)),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: saving ? null : create,
        icon: const Icon(Icons.add),
        label: Text(labels.createConstant),
      ),
    );
  }
}

final class _CreateDialog extends StatefulWidget {
  const _CreateDialog({required this.labels});
  final AppLocalizations labels;

  @override
  State<_CreateDialog> createState() => _CreateDialogState();
}

final class _CreateDialogState extends State<_CreateDialog> {
  final name = TextEditingController();
  RecurrenceType recurrence = RecurrenceType.daily;
  MeasurementType measurement = MeasurementType.boolean;
  int weekdays = 0;
  int quota = 1;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.labels.createConstant),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.labels.startsTomorrow),
          TextField(
            controller: name,
            autofocus: true,
            decoration: InputDecoration(labelText: widget.labels.constantName),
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
                value: MeasurementType.abstinence,
                child: Text(widget.labels.measurementAbstinence),
              ),
            ],
            onChanged: (value) => setState(() => measurement = value!),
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
            return;
          }
          final schedule = switch (recurrence) {
            RecurrenceType.daily => const Recurrence.daily(),
            RecurrenceType.specificDays => Recurrence.specificDays(weekdays),
            RecurrenceType.weeklyQuota => Recurrence.weeklyQuota(quota),
          };
          final kind = measurement == MeasurementType.boolean
              ? const Measurement.boolean()
              : const Measurement.abstinence();
          Navigator.pop(context, (value, Criteria(kind, schedule)));
        },
        child: Text(widget.labels.save),
      ),
    ],
  );
}
