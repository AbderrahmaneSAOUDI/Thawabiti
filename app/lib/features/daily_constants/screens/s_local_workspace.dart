import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../services/daily_constants_service.dart';
import 's_constants_management.dart';
import 's_local_history.dart';
import 's_local_today.dart';
import 's_statistics_overview.dart';

/// The caller owns the service and must enforce the production setup gate.
final class LocalWorkspace extends StatefulWidget {
  const LocalWorkspace({
    super.key,
    required this.service,
    this.actions = const [],
    this.notice,
  });
  final DailyConstantsService service;
  final List<Widget> actions;
  final String? notice;

  @override
  State<LocalWorkspace> createState() => _LocalWorkspaceState();
}

final class _LocalWorkspaceState extends State<LocalWorkspace> {
  int selected = 0;
  Future<List<StatisticsEntry>> statistics() async {
    final values = await widget.service.statisticsSnapshot();
    return [
      for (final value in values) StatisticsEntry(value.name, value.statistics),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    final page = switch (selected) {
      0 => LocalToday(service: widget.service),
      1 => ConstantsManagement(service: widget.service),
      2 => LocalHistory(service: widget.service),
      _ => FutureBuilder<List<StatisticsEntry>>(
        future: statistics(),
        builder: (context, result) {
          if (result.hasError) {
            return Center(child: Text(labels.storageUnavailable));
          }
          if (!result.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return StatisticsOverview(entries: result.requireData);
        },
      ),
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(labels.appTitle),
        actions: widget.actions,
        bottom: widget.notice == null
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: Text(widget.notice!, textAlign: TextAlign.center),
                ),
              ),
      ),
      body: page,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected,
        onDestinationSelected: (index) => setState(() => selected = index),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.today),
            label: labels.todayTitle,
          ),
          NavigationDestination(
            icon: const Icon(Icons.list_alt),
            label: labels.constantsTitle,
          ),
          NavigationDestination(
            icon: const Icon(Icons.history),
            label: labels.historyTitle,
          ),
          NavigationDestination(
            icon: const Icon(Icons.bar_chart),
            label: labels.statisticsTitle,
          ),
        ],
      ),
    );
  }
}
