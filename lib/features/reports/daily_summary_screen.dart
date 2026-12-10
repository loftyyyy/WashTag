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

enum _SummaryPeriod { daily, weekly, monthly, custom }

class DailySummaryScreen extends StatefulWidget {
  const DailySummaryScreen({super.key});

  @override
  State<DailySummaryScreen> createState() => _DailySummaryScreenState();
}

class _DailySummaryScreenState extends State<DailySummaryScreen> {
  _SummaryPeriod _period = _SummaryPeriod.daily;
  DateTime _anchor = DateTime.now();
  DateTimeRange? _customRange;
  Future<SummaryData>? _future;
  bool _exporting = false;

  DateTimeRange get _range {
    final today = DateUtils.dateOnly(DateTime.now());
    switch (_period) {
      case _SummaryPeriod.daily:
        return DateTimeRange(
          start: DateUtils.dateOnly(_anchor),
          end: DateUtils.dateOnly(_anchor),
        );
      case _SummaryPeriod.weekly:
        final start = ReportService.startOfWeek(_anchor);
        return DateTimeRange(
          start: start,
          end: start.add(const Duration(days: 6)),
        );
      case _SummaryPeriod.monthly:
        final start = DateTime(_anchor.year, _anchor.month);
        return DateTimeRange(
          start: start,
          end: DateTime(_anchor.year, _anchor.month + 1, 0),
        );
      case _SummaryPeriod.custom:
        return _customRange ??
            DateTimeRange(
              start: today.subtract(const Duration(days: 29)),
              end: today,
            );
    }
  }

  DateTime? get _trendStart => _period == _SummaryPeriod.daily
      ? _range.end.subtract(const Duration(days: 6))
      : null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _load();
  }

  Future<SummaryData> _load() {
    final range = _range;
    return context.read<ReportService>().loadSummary(
      start: range.start,
      end: range.end,
      trendStart: _trendStart,
    );
  }

  void _reload() {
    setState(() => _future = _load());
  }

  void _refresh() {
    setState(() => _future = _load());
  }

  void _setPeriod(_SummaryPeriod period) {
    if (_period == period) return;
    setState(() {
      _period = period;
      if (period == _SummaryPeriod.custom) {
        _customRange ??= DateTimeRange(
          start: DateTime.now().subtract(const Duration(days: 29)),
          end: DateTime.now(),
        );
      }
      _future = _load();
    });
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    if (_period == _SummaryPeriod.custom) {
      final picked = await showDateRangePicker(
        context: context,
        initialDateRange: _range,
        firstDate: DateTime(now.year - 5),
        lastDate: now,
        helpText: 'Select summary dates',
      );
      if (picked == null) return;
      setState(() {
        _customRange = picked;
        _future = _load();
      });
      return;
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: _anchor,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
    );
    if (picked == null) return;
    setState(() {
      _anchor = picked;
      _future = _load();
    });
  }

  void _applyPreset(DateTimeRange range) {
    setState(() {
      _customRange = range;
      _future = _load();
    });
  }

  void _lastDays(int days) {
    final today = DateUtils.dateOnly(DateTime.now());
    _applyPreset(
      DateTimeRange(
        start: today.subtract(Duration(days: days - 1)),
        end: today,
      ),
    );
  }

  void _thisYear() {
    final today = DateUtils.dateOnly(DateTime.now());
    _applyPreset(DateTimeRange(start: DateTime(today.year), end: today));
  }

  Future<void> _export(SummaryData data) async {
    setState(() => _exporting = true);
    try {
      final range = formatDateRange(data.start, data.end);
      final rangeValue = dateKey(data.start) == dateKey(data.end)
          ? dateKey(data.start)
          : '${dateKey(data.start)} to ${dateKey(data.end)}';
      final buffer = StringBuffer()
        ..writeln('WashTag summary')
        ..writeln('Range,$rangeValue')
        ..writeln('Orders,${data.orders}')
        ..writeln('Loads washed,${data.loads}')
        ..writeln('Cash collected,${data.cashCollected}')
        ..writeln('Cash due,${data.cashDue}')
        ..writeln()
        ..write(ReportService.buildCsv(data.orderRows));
      final directory = await getTemporaryDirectory();
      final file = File(
        '${directory.path}/washtag-summary-${dateKey(data.start)}-${dateKey(data.end)}.csv',
      );
      await file.writeAsString(buffer.toString());
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/csv')],
          subject: 'WashTag summary $range',
          text: 'WashTag summary for $range.',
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
      title: 'Summary',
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
      child: FutureBuilder<SummaryData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView();
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return ErrorView(
              message: 'Could not load the summary.',
              onRetry: _reload,
            );
          }
          final data = snapshot.data!;
          return RefreshIndicator(
            onRefresh: () async => _refresh(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'REPORTING RANGE',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.accentText,
                              letterSpacing: 1.4,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            formatDateRange(data.start, data.end),
                            style: theme.textTheme.headlineSmall,
                          ),
                        ],
                      ),
                    ),
                    EditPencilButton(label: 'Change', onPressed: _pickRange),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final period in _SummaryPeriod.values)
                      ChoiceChip(
                        label: Text(switch (period) {
                          _SummaryPeriod.daily => 'Daily',
                          _SummaryPeriod.weekly => 'Weekly',
                          _SummaryPeriod.monthly => 'Monthly',
                          _SummaryPeriod.custom => 'Custom',
                        }),
                        selected: _period == period,
                        showCheckmark: false,
                        onSelected: (_) => _setPeriod(period),
                        labelStyle: TextStyle(
                          color: _period == period
                              ? AppColors.accentText
                              : AppColors.muted,
                          fontWeight: _period == period
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                  ],
                ),
                if (_period == _SummaryPeriod.custom) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.today_outlined, size: 16),
                        label: const Text('Last 30 days'),
                        onPressed: () => _lastDays(30),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.date_range_outlined, size: 16),
                        label: const Text('Last 90 days'),
                        onPressed: () => _lastDays(90),
                      ),
                      ActionChip(
                        avatar: const Icon(
                          Icons.calendar_today_outlined,
                          size: 16,
                        ),
                        label: const Text('This year'),
                        onPressed: _thisYear,
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 20),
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
                SectionTitle(_trendTitle(data.bucket)),
                const SizedBox(height: 8),
                AppCard(
                  child: _RevenueBars(
                    points: data.revenue,
                    bucket: data.bucket,
                  ),
                ),
                const SizedBox(height: 20),
                SectionTitle(_suppliesTitle),
                const SizedBox(height: 8),
                AppCard(
                  child: data.supplies.isEmpty
                      ? Text(
                          'No supplies deducted for this period.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                          ),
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
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  String _trendTitle(RevenueBucket bucket) {
    if (_period == _SummaryPeriod.daily) return 'Last 7 days revenue';
    return switch (bucket) {
      RevenueBucket.day => 'Revenue by day',
      RevenueBucket.week => 'Revenue by week',
      RevenueBucket.month => 'Revenue by month',
    };
  }

  String get _suppliesTitle => switch (_period) {
    _SummaryPeriod.daily => 'Supplies used today',
    _SummaryPeriod.weekly => 'Supplies used this week',
    _SummaryPeriod.monthly => 'Supplies used this month',
    _SummaryPeriod.custom => 'Supplies used in range',
  };
}

class _RevenueBars extends StatelessWidget {
  const _RevenueBars({required this.points, required this.bucket});

  final List<RevenuePoint> points;
  final RevenueBucket bucket;

  String _label(DateTime date) => switch (bucket) {
    RevenueBucket.day => formatDayLabel(date),
    RevenueBucket.week => formatShortDate(date),
    RevenueBucket.month => formatMonthLabel(date),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final max = points.fold<int>(
      0,
      (value, point) => point.amount > value ? point.amount : value,
    );
    return SizedBox(
      height: 160,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final point in points)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      point.amount == 0 ? '' : formatPeso(point.amount),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      height: max == 0
                          ? 4
                          : (point.amount / max * 90).clamp(4, 90).toDouble(),
                      decoration: BoxDecoration(
                        color: point.amount == 0
                            ? AppColors.border
                            : AppColors.accent,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _label(point.start),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.muted,
                      ),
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
