import 'dart:async';

import 'package:flutter/material.dart';

import '../data/entry_store.dart';
import '../models/entry.dart';
import '../models/live_timer.dart';
import '../models/summary.dart';
import '../theme.dart';
import '../screens/entry_sheet.dart';
import 'common.dart';
import 'presets.dart';

/// The side to start on: the other one from where the last feed ended.
BreastSide nextSide(EntryStore store) =>
    store.lastWhere((e) => e.type == EntryType.breast)?.endSide == BreastSide.left
        ? BreastSide.right
        : BreastSide.left;

/// One-tap tiles on Today: start a breastfeeding or pumping timer, or log a
/// repeat of the last bottle or a diaper straight away. [onLogged] runs after
/// an instant log, so the page can offer Undo.
///
/// The tiles are ordered by use: whatever was logged most in the last
/// [usageWindow] comes first. Ties keep the default order, which is also the
/// order before anything has been logged.
class QuickActions extends StatelessWidget {
  const QuickActions({super.key, required this.store, required this.onLogged});

  final EntryStore store;
  final ValueChanged<Entry> onLogged;

  static const usageWindow = Duration(days: 14);

  Future<void> _log(Entry Function(DateTime now) make) async {
    final entry = make(DateTime.now());
    await store.upsert(entry);
    onLogged(entry);
  }

  @override
  Widget build(BuildContext context) {
    final side = nextSide(store);
    final lastBottle = store.lastWhere((e) => e.isBottle);
    final lastRoutine = store.lastWhere((e) => e.type == EntryType.routine && e.title.isNotEmpty);
    Entry plain(DateTime now, EntryType type, {DiaperKind? diaper, int ml = 0}) => Entry(
          id: store.newId(),
          type: type,
          start: now,
          end: now,
          diaper: diaper,
          amountMl: ml,
        );

    // How often each tile's kind was logged recently.
    final since = DateTime.now().subtract(usageWindow);
    final recent = store.entries.where((e) => e.start.isAfter(since)).toList();
    int used(bool Function(Entry e) test) => recent.where(test).length;

    final tiles = <(int, Widget)>[
      if (store.live == null) ...[
        (
          used((e) => e.type == EntryType.breast),
          _Tile(
            id: 'breast',
            type: EntryType.breast,
            title: 'Breastfeed',
            subtitle: 'Next: ${side == BreastSide.left ? 'left' : 'right'} side',
            onTap: () => store.setLive(LiveTimer.ready(EntryType.breast, DateTime.now())),
          )
        ),
        (
          used((e) => e.type == EntryType.pump),
          _Tile(
            id: 'pump',
            type: EntryType.pump,
            title: 'Pump',
            subtitle: 'Timer',
            onTap: () => store.setLive(LiveTimer.ready(EntryType.pump, DateTime.now())),
          )
        ),
      ],
      if (lastBottle != null && lastBottle.amountMl > 0)
        (
          used((e) => e.isBottle),
          _Tile(
            id: 'bottle',
            type: lastBottle.type,
            title: 'Bottle ${lastBottle.amountMl} ml',
            subtitle: lastBottle.type.shortLabel,
            onTap: () => _log((now) => plain(now, lastBottle.type, ml: lastBottle.amountMl)),
          )
        ),
      (
        used((e) => e.diaper == DiaperKind.wet),
        _Tile(
          id: 'wet',
          type: EntryType.diaper,
          title: 'Diaper',
          subtitle: 'Wet',
          onTap: () => _log((now) => plain(now, EntryType.diaper, diaper: DiaperKind.wet)),
        )
      ),
      (
        used((e) => e.diaper == DiaperKind.dirty || e.diaper == DiaperKind.both),
        _Tile(
          id: 'dirty',
          type: EntryType.diaper,
          title: 'Diaper',
          subtitle: 'Dirty',
          onTap: () => _log((now) => plain(now, EntryType.diaper, diaper: DiaperKind.dirty)),
        )
      ),
      (
        used((e) => e.type == EntryType.routine),
        // Like the bottle: the last routine again. One without a duration is
        // logged straight away; a timed one (sleep) opens with it chosen, to
        // add how long.
        lastRoutine == null
            ? _Tile(
                id: 'routine',
                type: EntryType.routine,
                title: 'Routine',
                subtitle: 'Sleep, bath…',
                onTap: () => showEntrySheet(context, store, type: EntryType.routine),
              )
            : _Tile(
                id: 'routine',
                type: EntryType.routine,
                icon: iconForEntry(lastRoutine),
                title: lastRoutine.title,
                subtitle: 'Routine',
                onTap: lastRoutine.duration > Duration.zero
                    ? () {
                        final now = DateTime.now();
                        showEntrySheet(context, store,
                            draft: Entry(
                              id: store.newId(),
                              type: EntryType.routine,
                              start: now,
                              end: now,
                              title: lastRoutine.title,
                            ));
                      }
                    : () => _log((now) => Entry(
                          id: store.newId(),
                          type: EntryType.routine,
                          start: now,
                          end: now,
                          title: lastRoutine.title,
                        )),
              ),
      ),
      (
        used((e) => e.type == EntryType.measurement),
        _Tile(
          id: 'measurement',
          type: EntryType.measurement,
          title: 'Measurement',
          subtitle: 'Weight, height…',
          onTap: () => showEntrySheet(context, store, type: EntryType.measurement),
        )
      ),
      (
        used((e) => e.type == EntryType.medicine),
        _Tile(
          id: 'medicine',
          type: EntryType.medicine,
          title: 'Medicine',
          subtitle: 'Dose or vaccine',
          onTap: () => showEntrySheet(context, store, type: EntryType.medicine),
        )
      ),
    ];
    // Most used first; List.sort isn't stable, so ties fall back to the
    // default position.
    final order = [for (var i = 0; i < tiles.length; i++) i]..sort((a, b) {
        final byUse = tiles[b].$1.compareTo(tiles[a].$1);
        return byUse != 0 ? byUse : a.compareTo(b);
      });
    final hidden = store.hiddenQuickActions;
    final all = [for (final i in order) tiles[i].$2 as _Tile];
    final sorted = [
      for (final t in all)
        if (!hidden.contains(t.id)) t
    ];
    final closed = [
      for (final t in all)
        if (hidden.contains(t.id)) t
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (final t in sorted) ...[
            _Tile(
              id: t.id,
              type: t.type,
              icon: t.icon,
              title: t.title,
              subtitle: t.subtitle,
              onTap: t.onTap,
              onClose: () => store.setQuickActionHidden(t.id, true),
            ),
            const SizedBox(width: 8),
          ],
          if (closed.isNotEmpty)
            _AddTile(
              count: closed.length,
              onTap: () => _addBack(context, closed),
            ),
        ],
      ),
    );
  }

  /// Lists the closed quick add buttons; picking one brings it back.
  Future<void> _addBack(BuildContext context, List<_Tile> closed) async {
    final id = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text('Add a quick button', style: Theme.of(context).textTheme.titleLarge),
            ),
            for (final t in closed)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                leading: EntryIcon(type: t.type, icon: t.icon),
                title: Text(t.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(t.subtitle),
                trailing: Icon(Icons.add_rounded, color: AppColors.primary),
                onTap: () => Navigator.pop(context, t.id),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (id != null) await store.setQuickActionHidden(id, false);
  }
}

/// The last tile in the row once a button is closed: brings closed ones back.
class _AddTile extends StatelessWidget {
  const _AddTile({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Tooltip(
          message: 'Add a quick button ($count closed)',
          child: SizedBox(
            width: 56,
            height: 56,
            child: Icon(Icons.add_rounded, color: AppColors.ink),
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.id,
    this.onClose,
    this.icon,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  /// Saved when the button is closed.
  final String id;
  final EntryType type;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final VoidCallback? onClose;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.tile),
        boxShadow: cardShadow,
      ),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.tile),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.fromLTRB(10, 10, onClose == null ? 16 : 4, 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  button: true,
                  label: '$title, $subtitle',
                  child: ExcludeSemantics(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        EntryIcon(type: type, icon: icon, size: EntryIcon.medium),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: AppText.body,
                                color: AppColors.ink,
                              ),
                            ),
                            Text(
                              subtitle,
                              style: TextStyle(fontSize: AppText.label, color: AppColors.muted),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (onClose != null) ...[
                  const SizedBox(width: 4),
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      iconSize: 16,
                      tooltip: 'Close $title, $subtitle',
                      color: AppColors.muted,
                      onPressed: onClose,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The running (or paused) breastfeeding or pumping timer, with controls.
class LiveTimerCard extends StatefulWidget {
  const LiveTimerCard({super.key, required this.store, required this.onFinish});

  final EntryStore store;

  /// Opens the drawer to review and save the timed entry.
  final VoidCallback onFinish;

  @override
  State<LiveTimerCard> createState() => _LiveTimerCardState();
}

class _LiveTimerCardState extends State<LiveTimerCard> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (widget.store.live?.running ?? false) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _discard() async {
    // Nothing counted yet: just close the card.
    if (widget.store.live?.notStarted ?? true) {
      await widget.store.setLive(null);
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard this timer?'),
        content: const Text('The time counted so far will not be saved.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep it')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Discard')),
        ],
      ),
    );
    if (ok == true) await widget.store.setLive(null);
  }

  @override
  Widget build(BuildContext context) {
    final live = widget.store.live;
    if (live == null) return const SizedBox.shrink();
    final now = DateTime.now();
    final isBreast = live.type == EntryType.breast;
    final lastSide = widget.store.lastWhere((e) => e.type == EntryType.breast)?.endSide;
    final status = live.notStarted
        ? (isBreast ? 'Choose a side to start' : 'Tap Start when you begin')
        : !live.running
            ? 'Paused'
            : isBreast
                ? 'Timing ${live.side == BreastSide.right ? 'right' : 'left'} side'
                : 'Timing';

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 12, 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: raisedShadow,
      ),
      child: Column(
        children: [
          // Header: what is being timed, and a way out.
          Row(
            children: [
              EntryIcon(type: live.type, size: EntryIcon.small),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isBreast ? 'Breastfeeding' : 'Pumping',
                  style: TextStyle(
                      fontSize: AppText.subtitle,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink),
                ),
              ),
              IconButton(
                onPressed: _discard,
                tooltip: live.notStarted ? 'Cancel' : 'Discard',
                icon: Icon(Icons.close_rounded, color: AppColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // The clock is the focus of the card.
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    formatClock(live.total(now)),
                    style: TextStyle(
                      fontSize: AppText.display,
                      height: 1.1,
                      letterSpacing: -1,
                      color: live.notStarted ? AppColors.muted : AppColors.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (live.running) ...[
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppColors.accentText,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        status,
                        style: TextStyle(fontSize: AppText.body, color: AppColors.muted),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                if (isBreast)
                  Row(
                    children: [
                      for (final s in BreastSide.values) ...[
                        if (s == BreastSide.right) const SizedBox(width: 12),
                        Expanded(
                          child: _ControlTile(
                            title: s == BreastSide.left ? 'Left' : 'Right',
                            detail: live.notStarted ? 'Start' : formatClock(live.onSide(s, now)),
                            tag: live.notStarted && lastSide == s ? 'last side' : null,
                            running: live.running && live.side == s,
                            semanticsLabel: live.notStarted
                                ? 'Start ${s.name} side'
                                    '${lastSide == s ? ', the side the last feed ended on' : ''}'
                                : '${s.name} side, ${formatClock(live.onSide(s, now))}, '
                                    '${live.running && live.side == s ? 'running, tap to pause' : 'tap to time this side'}',
                            onTap: () => widget.store.setLive(live.toggled(DateTime.now(), s)),
                          ),
                        ),
                      ],
                    ],
                  )
                else
                  _ControlTile(
                    title: live.running ? 'Pause' : (live.notStarted ? 'Start' : 'Resume'),
                    running: live.running,
                    semanticsLabel: live.running ? 'Pause' : 'Start',
                    onTap: () => widget.store.setLive(live.toggled(DateTime.now())),
                  ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: live.notStarted ? null : widget.onFinish,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(Style.buttonHeightCompact),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text('Finish'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A big tap target on the timer card: a breast side with its time, or the
/// pump's start/pause. Filled while it is the one running.
class _ControlTile extends StatelessWidget {
  const _ControlTile({
    required this.title,
    required this.running,
    required this.onTap,
    required this.semanticsLabel,
    this.detail,
    this.tag,
  });

  final String title;

  /// "Start" before timing, else the time on this side.
  final String? detail;

  /// Marks the side the previous feed ended on, to help alternate.
  final String? tag;
  final bool running;
  final VoidCallback onTap;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final fg = running ? AppColors.onSelected : AppColors.ink;
    final sub = running ? AppColors.onSelected : AppColors.muted;
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: Material(
        color: running ? AppColors.selected : AppColors.field,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: ExcludeSemantics(
            child: Container(
              height: detail == null ? 56 : 76,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (detail == null) ...[
                          Icon(running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                              color: fg, size: 20),
                          const SizedBox(width: 6),
                        ],
                        Text(
                          title,
                          style: TextStyle(
                              fontSize: AppText.subtitle, fontWeight: FontWeight.w700, color: fg),
                        ),
                        if (tag != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.tag,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              tag!,
                              style: TextStyle(fontSize: AppText.caption, color: AppColors.ink),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (detail != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                              color: sub, size: 18),
                          const SizedBox(width: 4),
                          Text(
                            detail!,
                            style: TextStyle(
                              fontSize: AppText.body,
                              color: sub,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
