import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart' show RefreshIndicator;

import '../../../backend/models/announcement.dart';
import '../dashboard/home_widgets.dart';

enum AlertFilter {
  all('All'),
  memos('Memos'),
  reminders('Reminders'),
  attendance('Attendance');

  const AlertFilter(this.label);
  final String label;
}

enum AlertIconKind { memo, checkIn, reminder, flask, tapout }

class AlertEntry {
  const AlertEntry({
    required this.id,
    required this.category,
    required this.iconKind,
    required this.title,
    required this.body,
    required this.timestamp,
    required this.defaultUnread,
    this.sender,
  });

  final String id;
  final AlertFilter category;
  final AlertIconKind iconKind;
  final String title;
  final String body;
  final DateTime timestamp;
  final bool defaultUnread;
  final String? sender;
}

/// Builds a unified, chronologically sorted Alerts feed from organizer
/// announcements and student attendance records.
List<AlertEntry> buildAlertEntries({
  required List<Announcement> announcements,
  required List<Map<String, dynamic>> attendanceHistory,
  required DateTime now,
}) {
  final todayStart = DateTime(now.year, now.month, now.day);
  final entries = <AlertEntry>[];

  for (var i = 0; i < announcements.length; i++) {
    final a = announcements[i];
    final lower = '${a.title} ${a.message} ${a.eventTitle ?? ''}'.toLowerCase();
    final AlertFilter category;
    final AlertIconKind iconKind;
    String? sender;

    if (a.type == 'reminder') {
      category = AlertFilter.reminders;
      iconKind = AlertIconKind.reminder;
    } else if (a.type == 'tapout') {
      category = AlertFilter.attendance;
      iconKind = AlertIconKind.tapout;
    } else if (lower.contains('research') ||
        lower.contains('colloquium') ||
        lower.contains('lab') ||
        lower.contains('added')) {
      category = AlertFilter.memos;
      iconKind = AlertIconKind.flask;
    } else {
      category = AlertFilter.memos;
      iconKind = AlertIconKind.memo;
      sender = 'Student Affairs';
    }

    final isRecent =
        !a.publishedAt.isBefore(todayStart) &&
        now.difference(a.publishedAt).inMinutes.abs() <= 60;

    entries.add(
      AlertEntry(
        id: 'ann:${a.publishedAt.millisecondsSinceEpoch}:${a.title}:$i',
        category: category,
        iconKind: iconKind,
        title: a.title,
        body: a.message.isNotEmpty
            ? a.message
            : (a.eventTitle ?? 'Campus update'),
        timestamp: a.publishedAt,
        defaultUnread: isRecent,
        sender: sender,
      ),
    );
  }

  for (var i = 0; i < attendanceHistory.length; i++) {
    final item = attendanceHistory[i];
    final eventTitle = (item['event_title'] ?? 'Campus Event').toString();
    final status = (item['status'] ?? 'present').toString().toLowerCase();
    final points = item['points'] ?? 0;
    final parsed = DateTime.tryParse(
      item['attended_at']?.toString() ?? '',
    )?.toLocal();
    final ts = parsed ?? now;

    final isAbsent = status == 'absent';
    final isRecent =
        !ts.isBefore(todayStart) && now.difference(ts).inMinutes.abs() <= 60;

    entries.add(
      AlertEntry(
        id: 'att:${ts.millisecondsSinceEpoch}:$eventTitle:$i',
        category: AlertFilter.attendance,
        iconKind: isAbsent ? AlertIconKind.tapout : AlertIconKind.checkIn,
        title: isAbsent ? 'Missed check-in' : "You're checked in",
        body: isAbsent
            ? '$eventTitle marked absent.'
            : '$eventTitle. +$points ${points == 1 ? 'pt' : 'pts'} recorded.',
        timestamp: ts,
        defaultUnread: isRecent,
      ),
    );
  }

  entries.sort((a, b) => b.timestamp.compareTo(a.timestamp));
  return entries;
}

/// Static dummy alerts displayed when no live organizer announcements exist yet.
List<AlertEntry> buildDummyAlertEntries(DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = today.subtract(const Duration(days: 1));
  return [
    AlertEntry(
      id: 'dummy:career-fair-moved',
      category: AlertFilter.memos,
      iconKind: AlertIconKind.memo,
      sender: 'Student Affairs',
      title: 'Career Fair moved to Tuesday, 15 December',
      body: '9:00 AM at the Covered Court',
      timestamp: DateTime(today.year, today.month, today.day, 8, 2),
      defaultUnread: true,
    ),
    AlertEntry(
      id: 'dummy:foundation-day-checkin',
      category: AlertFilter.attendance,
      iconKind: AlertIconKind.checkIn,
      title: "You're checked in",
      body: 'Foundation Day. Tap out from 11:30 AM at Gate 2.',
      timestamp: DateTime(today.year, today.month, today.day, 7, 42),
      defaultUnread: true,
    ),
    AlertEntry(
      id: 'dummy:foundation-day-reminder',
      category: AlertFilter.reminders,
      iconKind: AlertIconKind.reminder,
      title: 'Foundation Day in 1 hour',
      body: 'SMCT Gymnasium, Gate 2',
      timestamp: DateTime(today.year, today.month, today.day, 6, 30),
      defaultUnread: false,
    ),
    AlertEntry(
      id: 'dummy:research-colloquium-added',
      category: AlertFilter.memos,
      iconKind: AlertIconKind.flask,
      title: 'Research Colloquium added',
      body: 'Thu 17 Dec, 1:00 PM, AVR Hall',
      timestamp: DateTime(yesterday.year, yesterday.month, yesterday.day, 16, 15),
      defaultUnread: false,
    ),
  ];
}

class AlertsView extends StatefulWidget {
  const AlertsView({
    super.key,
    required this.entries,
    required this.readIds,
    required this.isLoading,
    required this.hasError,
    required this.now,
    required this.onRefresh,
    required this.onMarkRead,
    required this.onMarkAllRead,
  });

  final List<AlertEntry> entries;
  final Set<String> readIds;
  final bool isLoading;
  final bool hasError;
  final DateTime now;
  final Future<void> Function() onRefresh;
  final ValueChanged<String> onMarkRead;
  final VoidCallback onMarkAllRead;

  @override
  State<AlertsView> createState() => _AlertsViewState();
}

class _AlertsViewState extends State<AlertsView> {
  AlertFilter _filter = AlertFilter.all;

  bool _isUnread(AlertEntry entry) =>
      entry.defaultUnread && !widget.readIds.contains(entry.id);

  void _openDetail(AlertEntry entry) {
    if (_isUnread(entry)) {
      widget.onMarkRead(entry.id);
    }
    showCupertinoDialog<void>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text(entry.title),
        content: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            '${_formatAlertMeta(entry, widget.now, isNew: false)}\n\n${entry.body}',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filter == AlertFilter.all
        ? widget.entries
        : widget.entries.where((e) => e.category == _filter).toList();

    final newItems = filtered.where(_isUnread).toList();
    final earlierItems = filtered.where((e) => !_isUnread(e)).toList();
    final hasAnyUnread = widget.entries.any(_isUnread);

    return RefreshIndicator(
      color: kHomeBlue,
      onRefresh: widget.onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 12, bottom: 118),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 4,
                children: [
                  Semantics(
                    header: true,
                    child: const Text(
                      'Alerts',
                      style: TextStyle(
                        color: kHomeInk,
                        fontSize: 32,
                        height: 1.12,
                        letterSpacing: -0.9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  CupertinoButton(
                    key: const Key('mark-all-read-button'),
                    minimumSize: const Size(44, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    onPressed: hasAnyUnread
                        ? () {
                            HapticFeedback.selectionClick();
                            widget.onMarkAllRead();
                          }
                        : null,
                    child: Text(
                      'Mark all read',
                      style: TextStyle(
                        color: hasAnyUnread
                            ? kHomeBlue
                            : kHomeSecondary.withValues(alpha: 0.55),
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                for (var i = 0; i < AlertFilter.values.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  _FilterChipPill(
                    label: AlertFilter.values[i].label,
                    selected: _filter == AlertFilter.values[i],
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _filter = AlertFilter.values[i]);
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _EmptyAlertsCard(
                filter: _filter,
                isLoading: widget.isLoading,
                hasError: widget.hasError,
              ),
            )
          else ...[
            if (newItems.isNotEmpty) ...[
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Text(
                  'New',
                  style: TextStyle(
                    color: kHomeInk,
                    fontSize: 19,
                    height: 1.2,
                    letterSpacing: -0.35,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              for (var i = 0; i < newItems.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _UnreadAlertCard(
                    entry: newItems[i],
                    now: widget.now,
                    onTap: () => _openDetail(newItems[i]),
                  ),
                ),
              ],
            ],
            if (earlierItems.isNotEmpty) ...[
              Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  newItems.isNotEmpty ? 24 : 0,
                  16,
                  12,
                ),
                child: const Text(
                  'Earlier',
                  style: TextStyle(
                    color: kHomeInk,
                    fontSize: 19,
                    height: 1.2,
                    letterSpacing: -0.35,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: DecoratedBox(
                  decoration: const ShapeDecoration(
                    color: CupertinoColors.white,
                    shape: RoundedSuperellipseBorder(
                      borderRadius: kHomeCardRadius,
                    ),
                    shadows: kHomeCardShadow,
                  ),
                  child: ClipRSuperellipse(
                    borderRadius: kHomeCardRadius,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < earlierItems.length; i++) ...[
                          if (i > 0)
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 18),
                              child: SizedBox(
                                height: 0.75,
                                width: double.infinity,
                                child: ColoredBox(color: kHomeSeparator),
                              ),
                            ),
                          _AlertContentRow(
                            entry: earlierItems[i],
                            now: widget.now,
                            isUnread: false,
                            onTap: () => _openDetail(earlierItems[i]),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: CupertinoButton(
        minimumSize: const Size(44, 40),
        padding: EdgeInsets.zero,
        onPressed: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? kHomeInk : CupertinoColors.white,
            borderRadius: BorderRadius.circular(999),
            boxShadow: selected
                ? const []
                : const [
                    BoxShadow(
                      color: Color(0x0A0C193E),
                      blurRadius: 10,
                      offset: Offset(0, 2),
                    ),
                  ],
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? CupertinoColors.white : kHomeInk,
              fontSize: 15,
              height: 1.15,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
            ),
          ),
        ),
      ),
    );
  }
}

class _UnreadAlertCard extends StatelessWidget {
  const _UnreadAlertCard({
    required this.entry,
    required this.now,
    required this.onTap,
  });

  final AlertEntry entry;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const ShapeDecoration(
        color: CupertinoColors.white,
        shape: RoundedSuperellipseBorder(borderRadius: kHomeCardRadius),
        shadows: kHomeCardShadow,
      ),
      child: ClipRSuperellipse(
        borderRadius: kHomeCardRadius,
        child: _AlertContentRow(
          entry: entry,
          now: now,
          isUnread: true,
          onTap: onTap,
        ),
      ),
    );
  }
}

class _AlertContentRow extends StatelessWidget {
  const _AlertContentRow({
    required this.entry,
    required this.now,
    required this.isUnread,
    required this.onTap,
  });

  final AlertEntry entry;
  final DateTime now;
  final bool isUnread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AlertSvgBadge(kind: entry.iconKind),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          _formatAlertMeta(entry, now, isNew: isUnread),
                          style: const TextStyle(
                            color: kHomeSecondary,
                            fontSize: 13.5,
                            height: 1.25,
                            letterSpacing: -0.1,
                          ),
                        ),
                      ),
                      if (isUnread)
                        const Padding(
                          padding: EdgeInsets.only(left: 10, top: 3),
                          child: SizedBox.square(
                            dimension: 9,
                            child: DecoratedBox(
                              key: Key('unread-alert-dot'),
                              decoration: BoxDecoration(
                                color: kHomeBlue,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    entry.title,
                    style: const TextStyle(
                      color: kHomeInk,
                      fontSize: 17,
                      height: 1.24,
                      letterSpacing: -0.3,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    entry.body,
                    style: const TextStyle(
                      color: kHomeSecondary,
                      fontSize: 14.5,
                      height: 1.35,
                      letterSpacing: -0.1,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlertSvgBadge extends StatelessWidget {
  const _AlertSvgBadge({required this.kind});

  final AlertIconKind kind;

  @override
  Widget build(BuildContext context) {
    final (asset, bg) = switch (kind) {
      AlertIconKind.memo => (
        'assets/icons/alert_memo.svg',
        const Color(0xFFFFF3C7),
      ),
      AlertIconKind.checkIn => (
        'assets/icons/alert_check_in.svg',
        const Color(0xFFE1F4E3),
      ),
      AlertIconKind.reminder => (
        'assets/icons/alert_reminder.svg',
        const Color(0xFFE8ECFF),
      ),
      AlertIconKind.flask => (
        'assets/icons/alert_flask.svg',
        const Color(0xFFE8ECFF),
      ),
      AlertIconKind.tapout => (
        'assets/icons/alert_tapout.svg',
        const Color(0xFFFEECEE),
      ),
    };

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: bg,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      child: SizedBox.square(
        dimension: 46,
        child: Center(
          child: SvgPicture.asset(
            asset,
            width: 24,
            height: 24,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }
}

class _EmptyAlertsCard extends StatelessWidget {
  const _EmptyAlertsCard({
    required this.filter,
    required this.isLoading,
    required this.hasError,
  });

  final AlertFilter filter;
  final bool isLoading;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final kind = switch (filter) {
      AlertFilter.memos => AlertIconKind.memo,
      AlertFilter.reminders => AlertIconKind.reminder,
      AlertFilter.attendance => AlertIconKind.checkIn,
      AlertFilter.all => AlertIconKind.reminder,
    };
    final message = isLoading
        ? 'Loading alerts…'
        : hasError
        ? 'Could not load alerts. Pull down to try again.'
        : switch (filter) {
            AlertFilter.all => 'No alerts yet.',
            AlertFilter.memos => 'No memos right now.',
            AlertFilter.reminders => 'No reminders right now.',
            AlertFilter.attendance => 'No attendance updates yet.',
          };

    return DecoratedBox(
      decoration: const ShapeDecoration(
        color: CupertinoColors.white,
        shape: RoundedSuperellipseBorder(borderRadius: kHomeCardRadius),
        shadows: kHomeCardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            _AlertSvgBadge(kind: kind),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: kHomeSecondary,
                  fontSize: 15,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatAlertMeta(AlertEntry entry, DateTime now, {required bool isNew}) {
  final dt = entry.timestamp;
  final time = _formatClock(dt);
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(dt.year, dt.month, dt.day);
  final diffDays = today.difference(day).inDays;

  if (entry.sender != null && entry.sender!.isNotEmpty) {
    if (diffDays == 0) return '${entry.sender}, $time';
    if (diffDays == 1) return '${entry.sender}, Yesterday';
    return '${entry.sender}, ${_formatShortDate(dt)}';
  }
  if (diffDays == 0) return isNew ? time : 'Today, $time';
  if (diffDays == 1) return 'Yesterday, $time';
  return '${_formatShortDate(dt)}, $time';
}

const _shortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _formatShortDate(DateTime dt) =>
    '${dt.day} ${_shortMonths[dt.month - 1]}';

String _formatClock(DateTime dt) {
  final period = dt.hour >= 12 ? 'PM' : 'AM';
  final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final minute = dt.minute.toString().padLeft(2, '0');
  return '$hour:$minute $period';
}
