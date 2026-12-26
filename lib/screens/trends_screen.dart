import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/entry_store.dart';
import '../models/entry.dart';
import '../models/summary.dart';
import '../models/trends.dart';
import '../theme.dart';
import '../widgets/app_logo.dart';
import '../widgets/common.dart';
import '../widgets/presets.dart';
import '../widgets/sparkline.dart';
import '../widgets/timeline_tile.dart';
import 'entry_sheet.dart';
import 'trend_sheet.dart';

enum Period { week, month }

/// Trends for the last 7 days or a month (any number of them back): the average per
/// day of feeds, pumping and diapers, how often each routine happened, and
/// every numeric measurement (weight, temperature…), each with a small line
/// of recent periods and a full chart on tap; then a list of the days.
class TrendsScreen extends StatefulWidget {
  const TrendsScreen({super.key, required this.store, required this.onOpenDay});

  final EntryStore store;
  final ValueChanged<DateTime> onOpenDay;

  @override
  State<TrendsScreen> createState() => _TrendsScreenState();
}

class _TrendsScreenState extends State<TrendsScreen> {
  /// Trends always cover a rolling 7 days.
  final Period _period = Period.week;

  /// First day of the period on screen.
  late DateTime _start = _startOf(DateTime.now());

  DateTime get _today => dateOnly(DateTime.now());
  bool get _isWeek => _period == Period.week;

  /// How many periods the small lines and charts cover.
  int get _span => _isWeek ? 8 : 6;

  /// The period before, in phrases: "Up 4% on the 7 days before".
  String get _before => _isWeek ? 'the 7 days before' : 'last month';

  /// "Week" is a rolling seven days: the window that ends on [d] (today and
  /// the six days before, for the current one), not a calendar week.
  DateTime _startOf(DateTime d) =>
      _period == Period.week ? DateTime(d.year, d.month, d.day - 6) : DateTime(d.year, d.month);

  /// The start of the period [n] periods after the one starting at [start].
  DateTime _plus(DateTime start, int n) => _isWeek
      ? DateTime(start.year, start.month, start.day + 7 * n)
      : DateTime(start.year, start.month + n);

  int _daysIn(DateTime start) => _plus(start, 1).difference(start).inDays;

  void _shift(int n) => setState(() => _start = _plus(_start, n));

  /// Opens a calendar to jump to the week or month holding any day.
  Future<void> _pickPeriod() async {
    final first = widget.store.entries.fold<DateTime>(
      DateTime.now().subtract(const Duration(days: 365)),
      (d, e) => e.start.isBefore(d) ? dateOnly(e.start) : d,
    );
    final picked = await showDatePicker(
      context: context,
      initialDate: _isWeek
          ? (_plus(_start, 1).subtract(const Duration(days: 1)).isAfter(_today)
              ? _today
              : _plus(_start, 1).subtract(const Duration(days: 1)))
          : (_start.isAfter(_today) ? _today : _start),
      firstDate: first,
      lastDate: _today,
      helpText: _isWeek ? 'Show the 7 days up to' : 'Go to the month of',
    );
    if (picked != null) setState(() => _start = _startOf(picked));
  }

  /// Totals for the period starting at [start], divided by the days it
  /// covers. In the current period only finished days count, so today's
  /// partial total doesn't drag the average down (on its first day, today is
  /// all there is).
  ///
  /// Days before the first entry ever logged don't count either, so the
  /// period tracking began in isn't averaged over days with nothing logged.
  _PeriodAverage _averageFor(DateTime start, DateTime? firstDay) {
    final entries = entriesBetween(widget.store.entries, start, _plus(start, 1));
    final from = firstDay != null && firstDay.isAfter(start) ? firstDay : start;
    if (start != _startOf(_today)) {
      final days = _plus(start, 1).difference(from).inDays;
      return _PeriodAverage(Totals.of(entries), days < 1 ? 1 : days);
    }
    final elapsed = _today.difference(from).inDays + 1;
    if (elapsed == 1) return _PeriodAverage(Totals.of(entries), 1);
    return _PeriodAverage(
      Totals.of(entries.where((e) => !isSameDay(e.start, _today))),
      elapsed - 1,
    );
  }

  String get _title {
    final current = _start == _startOf(_today);
    if (_isWeek) return current ? 'Last 7 days' : _periodLabel(_start);
    return current ? 'This month' : DateFormat('MMMM yyyy').format(_start);
  }

  String get _rangeLabel {
    final end = _plus(_start, 1).subtract(const Duration(days: 1));
    final startFmt = _start.month == end.month ? DateFormat('d') : DateFormat('d MMM');
    return '${startFmt.format(_start)} – ${DateFormat('d MMM yyyy').format(end)}';
  }

  /// "7 days to 14 Oct" or "October 2026", for titles and chart lists.
  String _periodLabel(DateTime start) => _isWeek
      ? '7 days to ${DateFormat('d MMM').format(_plus(start, 1).subtract(const Duration(days: 1)))}'
      : DateFormat('MMMM yyyy').format(start);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) => SingleChildScrollView(
        child: Stack(
          children: [
            const HeaderBackground(height: 400),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppLogo(height: 22),
                    const SizedBox(height: 16),
                    Text('Trends', style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 16),
                    if (widget.store.entries.isEmpty)
                      NudgeCard(
                        icon: Icons.insights_rounded,
                        title: 'Your patterns will show up here',
                        text: 'Log for a couple of days and Trends shows '
                            "${babyCalled(widget.store.babyName)}'s daily averages for feeds, "
                            'sleep and diapers, and how this week compares with the last.',
                        action: 'Log the first entry',
                        onAction: () => showAddMenu(context, widget.store),
                      )
                    else ...[
                      _buildCard(context),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context) {
    final start = _start;
    final isCurrent = start == _startOf(_today);
    final elapsed = isCurrent ? _today.difference(start).inDays + 1 : _daysIn(start);
    final end = _plus(start, 1);

    // The last [_span] periods, oldest first; the final one is on screen.
    final starts = [for (var k = _span - 1; k >= 0; k--) _plus(start, -k)];
    final firstDay = widget.store.entries.isEmpty
        ? null
        : dateOnly(
            widget.store.entries.map((e) => e.start).reduce((a, b) => a.isBefore(b) ? a : b));
    final history = [for (final s in starts) _averageFor(s, firstDay)];
    final current = history.last;
    final previous = history[history.length - 2];

    final routines = routineNames(widget.store.entries, until: end);
    _TrendTile row(
      EntryType type,
      String name,
      double Function(Totals) measure,
      String Function(double) format, {
      IconData? icon,
    }) {
      final points = [
        for (var i = 0; i < history.length; i++)
          if (!history[i].isEmpty) TrendPoint(starts[i], history[i].of(measure)),
      ];
      return _TrendTile(
        type: type,
        icon: icon,
        name: name,
        value: format(current.of(measure)),
        detail: previous.isEmpty
            ? 'Nothing logged in $_before'
            : _change(current.of(measure), previous.of(measure)),
        onClose: () => widget.store.setAverageHidden(name, true),
        trend: [for (final w in history) w.isEmpty ? null : w.of(measure)],
        onTap: points.isEmpty
            ? null
            : () => showTrendSheet(
                  context,
                  title: name,
                  subtitle: _isWeek
                      ? 'Average per day, 7 days at a time, over the last $_span weeks'
                      : 'Average per day for each of the last $_span months',
                  type: type,
                  icon: icon,
                  points: points,
                  format: format,
                  rowLabel: (p) => _periodLabel(p.at),
                ),
      );
    }

    // Timed routines (sleep, naps) are about how long: the average time a
    // day, counted like the other averages (finished days only).
    _TrendTile timedRoutineRow(String name, IconData? icon) {
      double minutesPerDay(int i) {
        final s = starts[i];
        var list = entriesBetween(widget.store.entries, s, _plus(s, 1))
            .where((e) => e.type == EntryType.routine && e.title == name);
        if (isCurrent && i == starts.length - 1 && elapsed > 1) {
          list = list.where((e) => !isSameDay(e.start, _today));
        }
        final total = list.fold(Duration.zero, (sum, e) => sum + e.duration);
        return total.inMinutes / history[i].days;
      }

      String perDay(double v) => '${formatDuration(Duration(minutes: v.round()))} a day';
      final values = [for (var i = 0; i < starts.length; i++) minutesPerDay(i)];
      final first = values.indexWhere((v) => v > 0);
      return _TrendTile(
        type: EntryType.routine,
        icon: icon,
        name: name,
        value: perDay(values.last),
        detail: values[values.length - 2] <= 0 && values.last <= 0
            ? 'Nothing logged in $_before'
            : _change(values.last, values[values.length - 2]),
        onClose: () => widget.store.setAverageHidden(name, true),
        trend: [for (var i = 0; i < values.length; i++) first < 0 || i < first ? null : values[i]],
        onTap: first < 0
            ? null
            : () => showTrendSheet(
                  context,
                  title: name,
                  subtitle: _isWeek
                      ? 'Average time a day, 7 days at a time, over the last $_span weeks'
                      : 'Average time a day for each of the last $_span months',
                  type: EntryType.routine,
                  icon: icon,
                  points: [
                    for (var i = first; i < starts.length; i++) TrendPoint(starts[i], values[i]),
                  ],
                  format: perDay,
                  rowLabel: (p) => _periodLabel(p.at),
                ),
      );
    }

    // Other routines are counted per period: too sparse for daily averages.
    _TrendTile routineRow(String name) {
      final icon = routinePresets.where((r) => r.$1 == name).map((r) => r.$2).firstOrNull;
      final timed = widget.store.entries
          .any((e) => e.type == EntryType.routine && e.title == name && e.duration > Duration.zero);
      if (timed) return timedRoutineRow(name, icon);
      int countIn(DateTime s) => entriesBetween(widget.store.entries, s, _plus(s, 1))
          .where((e) => e.type == EntryType.routine && e.title == name)
          .length;
      String times(double v) => '${v.round()} time${v.round() == 1 ? '' : 's'}';
      final counts = [for (final s in starts) countIn(s)];
      final first = counts.indexWhere((c) => c > 0);
      final now = counts.last, before = counts[counts.length - 2];
      // A month in progress would dip the line, so it shows finished ones; a
      // rolling 7 days is always whole.
      final partial = isCurrent && !_isWeek;
      final lineCount = partial ? counts.length - 1 : counts.length;
      return _TrendTile(
        type: EntryType.routine,
        icon: icon,
        name: name,
        value: '${times(now.toDouble())}${partial ? ' so far' : ''}',
        detail: partial
            ? '${times(before.toDouble())} last month'
            : _change(now.toDouble(), before.toDouble()),
        onClose: () => widget.store.setAverageHidden(name, true),
        trend: [
          for (var i = 0; i < lineCount; i++) first < 0 || i < first ? null : counts[i].toDouble(),
        ],
        onTap: first < 0
            ? null
            : () => showTrendSheet(
                  context,
                  title: name,
                  subtitle: _isWeek
                      ? 'Times in each 7 days over the last $_span weeks'
                      : 'Times per month for each of the last $_span months',
                  type: EntryType.routine,
                  icon: icon,
                  points: [
                    for (var i = first; i < starts.length; i++)
                      TrendPoint(starts[i], counts[i].toDouble()),
                  ],
                  format: times,
                  rowLabel: (p) =>
                      '${_periodLabel(p.at)}${partial && p.at == start ? ' (so far)' : ''}',
                ),
      );
    }

    final averages = [
      row(EntryType.breast, 'Breastfeeding', (t) => t.breast.inSeconds / 60,
          (v) => formatDuration(Duration(minutes: v.round()))),
      row(EntryType.bottle, 'Formula', (t) => t.bottleMl.toDouble(), (v) => '${v.round()} ml'),
      row(EntryType.breastMilk, 'Breast milk by bottle', (t) => t.breastMilkMl.toDouble(),
          (v) => '${v.round()} ml'),
      row(EntryType.pump, 'Pumped', (t) => t.pumpMl.toDouble(), (v) => '${v.round()} ml'),
      row(EntryType.diaper, 'Diapers', (t) => t.diaperCount.toDouble(), _perDay),
    ];
    final routineTiles = [for (final name in routines) routineRow(name)];
    final hidden = widget.store.hiddenAverages;
    List<Widget> shown(List<_TrendTile> tiles) => [
          for (final t in tiles)
            if (!hidden.contains(t.name)) t,
        ];
    final closed = [
      for (final t in [...averages, ...routineTiles])
        if (hidden.contains(t.name)) t,
    ];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: _pickPeriod,
                  borderRadius: BorderRadius.circular(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _title,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontSize: AppText.headline),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              _rangeLabel,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.muted),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.calendar_month_rounded, size: 18, color: AppColors.muted),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              RoundIconButton(
                icon: Icons.chevron_left_rounded,
                tooltip: _isWeek ? 'Previous 7 days' : 'Previous month',
                onPressed: () => _shift(-1),
              ),
              const SizedBox(width: 4),
              RoundIconButton(
                icon: Icons.chevron_right_rounded,
                tooltip: _isWeek ? 'Next 7 days' : 'Next month',
                onPressed: isCurrent ? null : () => _shift(1),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text('Average per day', style: Theme.of(context).textTheme.titleMedium),
          if (isCurrent && elapsed > 1)
            Text(
              "Today is added once it's over.",
              style: TextStyle(color: AppColors.muted, fontSize: AppText.label),
            ),
          const SizedBox(height: 12),
          _TileGrid(shown(averages)),
          if (shown(averages).isEmpty)
            Text(
              'All closed. Add a card to see an average again.',
              style: TextStyle(color: AppColors.muted, fontSize: AppText.label),
            ),
          const SizedBox(height: 8),
          Text(
            'Tap a number to see how it has changed over the last $_span weeks. '
            "Close the ones you don't need.",
            style: TextStyle(color: AppColors.muted, fontSize: AppText.label),
          ),
          if (routines.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text('Routines', style: Theme.of(context).textTheme.titleMedium),
            Text(
              _isWeek
                  ? 'Times in these 7 days, or for timed ones like sleep, time a day.'
                  : isCurrent
                      ? 'Times this month so far, or for timed ones like sleep, time a day.'
                      : 'Times that month, or for timed ones, time a day.',
              style: TextStyle(color: AppColors.muted, fontSize: AppText.label),
            ),
            const SizedBox(height: 12),
            _TileGrid(shown(routineTiles)),
          ],
          if (closed.isNotEmpty) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => _addCard(context, closed),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(Style.buttonHeightCompact),
                side: BorderSide(color: AppColors.divider, width: Style.buttonBorder),
              ),
              icon: const Icon(Icons.add_rounded, size: 20),
              label: Text('Add a card (${closed.length})'),
            ),
          ],
          const SizedBox(height: 24),
          Text('Each day', style: Theme.of(context).textTheme.titleMedium),
          Text(
            'Tap a day to see its timeline.',
            style: TextStyle(color: AppColors.muted, fontSize: AppText.label),
          ),
          const SizedBox(height: 12),
          _DayList(
            days: [
              for (var i = elapsed - 1; i >= 0; i--)
                DateTime(start.year, start.month, start.day + i),
            ],
            entriesFor: (day) => entriesOnDay(widget.store.entries, day),
            onOpenDay: widget.onOpenDay,
          ),
        ],
      ),
    );
  }

  /// Lists the closed cards; picking one brings it back.
  Future<void> _addCard(BuildContext context, List<_TrendTile> closed) async {
    final name = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text('Add a card', style: Theme.of(context).textTheme.titleLarge),
            ),
            for (final t in closed)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                leading: EntryIcon(type: t.type, icon: t.icon),
                title: Text(t.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(t.value),
                trailing: Icon(Icons.add_rounded, color: AppColors.primary),
                onTap: () => Navigator.pop(context, t.name),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (name != null) await widget.store.setAverageHidden(name, false);
  }

  /// "6 a day" or "6.4 a day".
  static String _perDay(double v) {
    final n = v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);
    return '$n a day';
  }

  String _change(double now, double before) {
    if (before <= 0) return now > 0 ? 'New, none in $_before' : 'Same as $_before';
    final pct = ((now - before) / before * 100).round();
    if (pct == 0) return 'Same as $_before';
    return pct > 0 ? 'Up $pct% on $_before' : 'Down ${-pct}% on $_before';
  }
}

/// Totals for one week or month and the number of days they cover.
/// Every number logged under Other (weight, temperature…) with its latest
/// reading, the change since the one before and a small line of the latest
/// readings. Shown on Profile, under the health passport.
class MeasurementsCard extends StatelessWidget {
  const MeasurementsCard({super.key, required this.store});

  final EntryStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        // Standard measurements first, in preset order; then the rest, latest first.
        int rank(Measurement m) {
          final i = otherPresets.indexWhere((p) => p.name == m.title);
          return i < 0 ? otherPresets.length : i;
        }

        final measurements = measurementsFrom(store.entries)
          ..sort((a, b) => rank(a).compareTo(rank(b)));
        if (measurements.isEmpty) return const SizedBox.shrink();

        Widget measurementRow(Measurement m) {
          final preset = otherPresetFor(m.title);
          String format(double v) => [formatNumber(v), m.unit].where((s) => s.isNotEmpty).join(' ');
          final prev = m.previous;
          final change = prev == null
              ? null
              : '${m.latest.value >= prev.value ? '+' : '−'}${format((m.latest.value - prev.value).abs())}'
                  ' since ${DateFormat('d MMM').format(prev.at)}';
          return _TrendRow(
            type: EntryType.other,
            icon: preset?.icon,
            name: m.title,
            value: format(m.latest.value),
            detail: [
              change ?? 'First reading',
              '${m.points.length} reading${m.points.length == 1 ? '' : 's'}',
            ].join(' · '),
            trend: [
              for (final p in m.points.skip(m.points.length > 12 ? m.points.length - 12 : 0))
                p.value
            ],
            zeroBased: false,
            onTap: () => showTrendSheet(
              context,
              title: m.title,
              subtitle: 'Every reading, latest ${DateFormat('d MMM yyyy').format(m.latest.at)}',
              type: EntryType.other,
              icon: preset?.icon,
              points: m.points,
              format: format,
              zeroBased: false,
              rowLabel: (p) => DateFormat('EEE d MMM yyyy, HH:mm').format(p.at),
            ),
          );
        }

        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Measurements', style: Theme.of(context).textTheme.titleMedium),
              Text(
                'Numbers logged under Other, such as weight. The small lines show the latest readings.',
                style: TextStyle(color: AppColors.muted, fontSize: AppText.label),
              ),
              const SizedBox(height: 8),
              for (final m in measurements) measurementRow(m),
            ],
          ),
        );
      },
    );
  }
}

class _PeriodAverage {
  const _PeriodAverage(this.totals, this.days);

  final Totals totals;
  final int days;

  bool get isEmpty => totals.count + totals.pumpCount + totals.diaperCount == 0;

  double of(double Function(Totals t) measure) => measure(totals) / days;
}

/// One trend: icon, name, the current value, how it changed, a small line.
/// Tiles two to a row, each row as tall as its tallest tile.
class _TileGrid extends StatelessWidget {
  const _TileGrid(this.tiles);

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < tiles.length; i += 2)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: tiles[i]),
                  const SizedBox(width: 8),
                  Expanded(child: i + 1 < tiles.length ? tiles[i + 1] : const SizedBox()),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// One average as a tile: the number first, then what it is and how it
/// compares with the 7 days before. Tapping it opens the chart.
class _TrendTile extends StatelessWidget {
  const _TrendTile({
    required this.type,
    required this.name,
    required this.value,
    required this.detail,
    required this.onTap,
    this.onClose,
    this.icon,
    // Kept so callers can pass the history; tiles don't draw it.
    List<double?>? trend,
  });

  final EntryType type;
  final IconData? icon;
  final String name;
  final String value;
  final String detail;
  final VoidCallback? onTap;

  /// Closes the card; it can be added back from "Add a card".
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.field,
      borderRadius: BorderRadius.circular(AppRadius.tile),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 6, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  EntryIcon(type: type, icon: icon, size: EntryIcon.small),
                  const Spacer(),
                  if (onClose != null)
                    SizedBox(
                      width: 28,
                      height: 28,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        iconSize: 16,
                        tooltip: 'Close $name',
                        color: AppColors.muted,
                        onPressed: onClose,
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(value,
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    ),
                  ),
                  if (onTap != null)
                    Icon(Icons.chevron_right_rounded, color: AppColors.muted, size: 20),
                ],
              ),
              const SizedBox(height: 2),
              Text(name,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: AppText.label)),
              const SizedBox(height: 2),
              Text(detail, style: TextStyle(color: AppColors.muted, fontSize: AppText.caption)),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrendRow extends StatelessWidget {
  const _TrendRow({
    required this.type,
    required this.name,
    required this.value,
    required this.detail,
    required this.trend,
    required this.onTap,
    this.icon,
    this.zeroBased = true,
  });

  final EntryType type;
  final IconData? icon;
  final String name;
  final String value;
  final String detail;

  /// Evenly spaced values, oldest first; null for periods with nothing logged.
  final List<double?> trend;
  final bool zeroBased;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            EntryIcon(type: type, icon: icon, size: EntryIcon.large),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: TextStyle(color: AppColors.muted, fontSize: AppText.label)),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(value,
                        style:
                            const TextStyle(fontSize: AppText.title, fontWeight: FontWeight.w800)),
                  ),
                  Text(detail, style: TextStyle(color: AppColors.muted, fontSize: AppText.label)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Sparkline(
                values: trend, color: AppColors.lineForType(type), zeroBased: zeroBased, width: 76),
            if (onTap != null) Icon(Icons.chevron_right_rounded, color: AppColors.muted, size: 20),
          ],
        ),
      ),
    );
  }
}

/// The days of the period, newest first: one row per day with its totals.
/// Tapping a day opens its timeline in a sheet.
class _DayList extends StatelessWidget {
  const _DayList({required this.days, required this.entriesFor, required this.onOpenDay});

  final List<DateTime> days;
  final List<Entry> Function(DateTime day) entriesFor;

  /// Shows the day on the Today tab.
  final ValueChanged<DateTime> onOpenDay;

  @override
  Widget build(BuildContext context) {
    final today = dateOnly(DateTime.now());
    return Column(
      children: [
        for (final day in days)
          _DayRow(
            key: ValueKey('day-${day.year}-${day.month}-${day.day}'),
            day: day,
            isToday: day == today,
            totals: Totals.of(entriesFor(day)),
            onTap: () => _showDaySheet(context, day, entriesFor(day), onOpenDay),
          ),
      ],
    );
  }
}

/// "1h 6m" rather than "1 h 6 m", to keep a day's totals on one line.
String _compact(Duration d) => formatDuration(d).replaceAll(RegExp(r' (?=[hms])'), '');

/// The day's totals as icon-and-value pairs, in the group colours.
List<Widget> _totalItems(Totals t) => [
      if (t.breastCount > 0) _TotalItem(EntryType.breast, _compact(t.breast)),
      if (t.anyBottleCount > 0) _TotalItem(EntryType.bottle, '${t.totalMl} ml'),
      if (t.pumpCount > 0) _TotalItem(EntryType.pump, '${t.pumpMl} ml'),
      if (t.diaperCount > 0) _TotalItem(EntryType.diaper, '${t.diaperCount}'),
    ];

/// Routines and Other for a day, grouped by name: total time for timed
/// ones (e.g. "Sleep 9h 30m"), a count for repeats, the latest reading for
/// measurements.
List<Widget> _extraItems(Totals t) {
  final groups = <String, List<Entry>>{};
  for (final e in [...t.routines, ...t.others]) {
    groups.putIfAbsent('${e.type.name}:${entryTitle(e)}', () => []).add(e);
  }
  return [
    for (final list in groups.values)
      _TotalItem(
        list.first.type,
        () {
          final last = list.last;
          final total = list.fold(Duration.zero, (sum, e) => sum + e.duration);
          if ((last.type == EntryType.other || last.type == EntryType.medicine) &&
              last.valueWithUnit.isNotEmpty) {
            return '${entryTitle(last)} ${last.valueWithUnit}';
          }
          if (total > Duration.zero) return '${entryTitle(last)} ${_compact(total)}';
          return list.length > 1 ? '${entryTitle(last)} ×${list.length}' : entryTitle(last);
        }(),
        icon: iconForEntry(list.first),
        strong: false,
      ),
  ];
}

class _TotalItem extends StatelessWidget {
  const _TotalItem(this.type, this.text, {this.icon, this.strong = true});

  final EntryType type;
  final String text;
  final IconData? icon;

  /// Day totals are strong; routines and Other are quieter.
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: AppText.label,
        fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
        color: strong ? AppColors.ink : AppColors.muted,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon ?? iconForType(type), size: 16, color: AppColors.lineForType(type)),
        const SizedBox(width: 4),
        // Day totals sit in a scaled row; the quieter items wrap and may truncate.
        strong ? label : Flexible(child: label),
      ],
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({
    super.key,
    required this.day,
    required this.isToday,
    required this.totals,
    required this.onTap,
  });

  final DateTime day;
  final bool isToday;
  final Totals totals;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final items = _totalItems(totals);
    final extras = _extraItems(totals);
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.divider)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 58,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isToday ? 'Today' : DateFormat('EEE').format(day),
                    style: TextStyle(fontSize: AppText.caption, color: AppColors.muted),
                  ),
                  Text(
                    DateFormat('d MMM').format(day),
                    style: const TextStyle(fontSize: AppText.label, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (items.isEmpty && extras.isEmpty)
                    Text(
                      'Nothing logged',
                      style: TextStyle(fontSize: AppText.label, color: AppColors.muted),
                    )
                  else if (items.isNotEmpty)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        children: [
                          for (var i = 0; i < items.length; i++) ...[
                            if (i > 0) const SizedBox(width: 14),
                            items[i],
                          ],
                        ],
                      ),
                    ),
                  // Routines and Other, quieter, on their own line.
                  if (extras.isNotEmpty) ...[
                    if (items.isNotEmpty) const SizedBox(height: 6),
                    Wrap(spacing: 12, runSpacing: 4, children: extras),
                  ],
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: AppColors.muted, size: 20),
          ],
        ),
      ),
    );
  }
}

/// One day's timeline in a bottom sheet, with a way to open it on Today.
Future<void> _showDaySheet(
  BuildContext context,
  DateTime day,
  List<Entry> entries,
  ValueChanged<DateTime> onOpenDay,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        children: [
          Text(
            DateFormat('EEEE d MMMM').format(day),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 14, runSpacing: 6, children: _totalItems(Totals.of(entries))),
          const SizedBox(height: 16),
          if (entries.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text('Nothing logged on this day.', style: TextStyle(color: AppColors.muted)),
            )
          else
            for (final e in entries.reversed) TimelineTile(entry: e),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () {
              Navigator.pop(context);
              onOpenDay(day);
            },
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(Style.buttonHeightCompact),
              shape: const StadiumBorder(),
              foregroundColor: AppColors.ink,
              side: BorderSide(color: AppColors.divider, width: Style.buttonBorder),
            ),
            child: const Text('Open on Today to edit'),
          ),
        ],
      ),
    ),
  );
}
