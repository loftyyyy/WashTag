import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/theme.dart';
import '../../core/services/auth_provider.dart';
import '../../core/services/report_service.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/staff_scaffold.dart';

class DailySummaryScreen extends StatefulWidget {
  const DailySummaryScreen({super.key});

  @override
  State<DailySummaryScreen> createState() => _DailySummaryScreenState();
}

class _DailySummaryScreenState extends State<DailySummaryScreen> {
  DateTime _day = DateTime.now();
  Future<DailySummaryData>? _future;
  bool _exporting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= context.read<ReportService>().loadDailySummary(_day);
  }

  void _reload() {
    setState(() {
      _future = context.read<ReportService>().loadDailySummary(_day);
    });
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime.now().subtract(const Duration(days: 90)),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() {
      _day = picked;
      _future = context.read<ReportService>().loadDailySummary(_day);
    });
  }

  Future<void> _export(DailySummaryData data) async {
    setState(() => _exporting = true);
    try {
      final buffer = StringBuffer()
        ..writeln('WashTag daily summary')
        ..writeln('Date,${dateKey(data.day)}')
        ..writeln('Orders,${data.orders}')
        ..writeln('Loads washed,${data.loads}')
        ..writeln('Cash collected,${data.cashCollected}')
        ..writeln('Cash due,${data.cashDue}')
        ..writeln()
        ..write(ReportService.buildCsv(data.orderRows));
      final directory = await getTemporaryDirectory();
      final file = File(
        '${directory.path}/washtag-summary-${dateKey(data.day)}.csv',
      );
      await file.writeAsString(buffer.toString());
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/csv')],
          subject: 'WashTag daily summary ${dateKey(data.day)}',
          text: 'WashTag daily summary for ${dateKey(data.day)}.',
        ),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    final theme = Theme.of(context);
    return StaffScaffold(
      title: 'Daily summary',
      showBack: true,
      showNav: false,
      actions: [
        if (isAdmin)
          TextButton.icon(
            onPressed: _exporting
                ? null
                : () async {
                    final data = await _future;
                    if (data != null && mounted) await _export(data);
                  },
            icon: const Icon(Icons.download_outlined, size: 18),
            label: const Text('Export'),
          ),
        const SizedBox(width: 8),
      ],
      child: FutureBuilder<DailySummaryData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView();
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return ErrorView(
              message: 'Could not load the daily summary.',
              onRetry: _reload,
            );
          }
          final data = snapshot.data!;
          return ListView(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      formatDateTime(_day).split(',').first,
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  EditPencilButton(label: 'Change', onPressed: _pickDay),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: StatCard(label: 'Orders', value: '${data.orders}'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatCard(label: 'Loads', value: '${data.loads}'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      label: 'Cash collected',
                      value: formatPeso(data.cashCollected),
                      accent: true,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatCard(
                      label: 'Cash due',
                      value: formatPeso(data.cashDue),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const SectionTitle('Last 7 days revenue'),
              const SizedBox(height: 8),
              AppCard(
                child: _RevenueBars(days: data.last7Days),
              ),
              const SizedBox(height: 20),
              const SectionTitle('Supplies used today'),
              const SizedBox(height: 8),
              AppCard(
                child: data.supplies.isEmpty
                    ? Text(
                        'No supplies deducted for this day yet.',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: AppColors.muted),
                      )
                    : Column(
                        children: [
                          for (final supply in data.supplies)
                            KeyValueRow(supply.name, supply.label),
                        ],
                      ),
              ),
              if (!isAdmin) ...[
                const SizedBox(height: 12),
                Text(
                  'Only an admin can export the summary.',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: AppColors.muted),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _RevenueBars extends StatelessWidget {
  const _RevenueBars({required this.days});

  final List<DayRevenue> days;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final max = days.fold<int>(0, (value, day) => day.amount > value ? day.amount : value);
    return SizedBox(
      height: 160,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final day in days)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      day.amount == 0 ? '' : formatPeso(day.amount),
                      style: theme.textTheme.labelSmall
                          ?.copyWith(color: AppColors.muted),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      height: max == 0
                          ? 4
                          : (day.amount / max * 90).clamp(4, 90).toDouble(),
                      decoration: BoxDecoration(
                        color: day.amount == 0
                            ? AppColors.border
                            : AppColors.accent,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formatDayLabel(day.day),
                      style: theme.textTheme.labelSmall
                          ?.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
