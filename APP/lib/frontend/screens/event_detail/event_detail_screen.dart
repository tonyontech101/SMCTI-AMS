import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart' show Material;

import '../dashboard/home_widgets.dart';
import '../events/events_view.dart';

/// Event details opened from an event card on Home or Events.
class EventDetailScreen extends StatefulWidget {
  const EventDetailScreen({
    super.key,
    required this.event,
    this.isRegistered = false,
    this.isReminded = false,
    this.onToggleRegister,
    this.onToggleReminder,
  });

  final Map<String, dynamic> event;
  final bool isRegistered;
  final bool isReminded;
  final Future<void> Function(bool registered)? onToggleRegister;
  final Future<void> Function(bool reminded)? onToggleReminder;

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  late bool _registered = widget.isRegistered;
  late bool _reminded = widget.isReminded;
  bool _savingRegister = false;
  bool _savingReminder = false;

  @override
  void didUpdateWidget(covariant EventDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isRegistered != widget.isRegistered && !_savingRegister) {
      _registered = widget.isRegistered;
    }
    if (oldWidget.isReminded != widget.isReminded && !_savingReminder) {
      _reminded = widget.isReminded;
    }
  }

  Future<void> _showNotice({
    required String title,
    required String message,
  }) async {
    await showCupertinoDialog<void>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleToggleRegister() async {
    if (_savingRegister) return;
    HapticFeedback.selectionClick();
    final previous = _registered;
    final next = !previous;
    setState(() {
      _registered = next;
      _savingRegister = true;
    });
    try {
      await widget.onToggleRegister?.call(next);
    } catch (_) {
      if (!mounted) return;
      setState(() => _registered = previous);
      await _showNotice(
        title: 'Registration not updated',
        message: 'Could not update registration. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _savingRegister = false);
      }
    }
  }

  Future<void> _handleToggleReminder() async {
    if (_savingReminder) return;
    HapticFeedback.selectionClick();
    final previous = _reminded;
    final next = !previous;
    setState(() {
      _reminded = next;
      _savingReminder = true;
    });
    try {
      await widget.onToggleReminder?.call(next);
    } catch (_) {
      if (!mounted) return;
      setState(() => _reminded = previous);
      await _showNotice(
        title: 'Reminder not updated',
        message: 'Could not update reminder. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _savingReminder = false);
      }
    }
  }

  Future<void> _handleShare() async {
    HapticFeedback.selectionClick();
    final event = widget.event;
    final title = _eventTitle(event);
    final eventDate = _parseDate(event['event_date']);
    final location = _trimmedString(event['location']);
    final summary = [
      title,
      if (eventDate != null) _formatDetailDate(eventDate),
      if (location.isNotEmpty) location,
    ].join('\n');

    await Clipboard.setData(ClipboardData(text: summary));
    if (!mounted) return;
    await _showNotice(
      title: 'Event details copied',
      message: 'You can paste and share this event anywhere.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    final event = widget.event;
    final title = _eventTitle(event);
    final requiredEvent = isEventRequired(event);
    final categoryLabel = eventCategoryFor(event).label;

    final tapInStart = _parseDate(event['tap_in_start']);
    final tapInCutoff = _parseDate(event['tap_in_cutoff']);
    final tapOutStart = _parseDate(event['tap_out_start']);
    final tapOutEnd = _parseDate(event['tap_out_end']);
    final eventDate = _parseDate(event['event_date']);
    final endTime = _parseDate(event['end_time']);
    final hasTapCard =
        tapInStart != null ||
        tapInCutoff != null ||
        tapOutStart != null ||
        tapOutEnd != null ||
        eventDate != null ||
        endTime != null;

    final tapInTime = tapInStart ?? eventDate;
    final tapOutTime = tapOutStart ?? endTime;
    final tapInCaption = tapInCutoff != null
        ? 'Late after ${_formatShortClock(tapInCutoff)}'
        : '';
    final tapOutCaption =
        tapOutEnd != null &&
            (tapOutTime == null || !_isSameMinute(tapOutEnd, tapOutTime))
        ? 'Closes at ${_formatShortClock(tapOutEnd)}'
        : '';

    final location = _trimmedString(event['location']);
    final attire = _trimmedString(event['attire']);
    final organizer = _trimmedString(event['organizer']);
    final detailRows = [
      if (eventDate != null)
        (
          'assets/icons/event_calendar.svg',
          _formatDetailDate(eventDate),
          'Date',
        ),
      if (location.isNotEmpty)
        ('assets/icons/detail_location.svg', location, 'Venue'),
      if (attire.isNotEmpty)
        ('assets/icons/detail_attire.svg', attire, 'What to wear'),
      if (organizer.isNotEmpty)
        ('assets/icons/detail_organizer.svg', organizer, 'Organizer'),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: CupertinoColors.transparent,
        systemNavigationBarColor: kHomeBg,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Material(
        color: kHomeBg,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _Hero(
                    topInset: insets.top,
                    title: title,
                    isRequired: requiredEvent,
                    categoryLabel: categoryLabel,
                    onShare: _handleShare,
                  ),
                  if (hasTapCard || detailRows.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (hasTapCard)
                            _TapCard(
                              tapInTime: tapInTime != null
                                  ? _formatTime(tapInTime)
                                  : 'TBA',
                              tapInCaption: tapInCaption,
                              tapOutTime: tapOutTime != null
                                  ? _formatTime(tapOutTime)
                                  : 'TBA',
                              tapOutCaption: tapOutCaption,
                            ),
                          if (hasTapCard && detailRows.isNotEmpty)
                            const SizedBox(height: 12),
                          if (detailRows.isNotEmpty)
                            _DetailsCard(rows: detailRows),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, insets.bottom + 12),
              child: Row(
                children: [
                  Expanded(
                    child: CupertinoButton(
                      key: const Key('event-detail-register-button'),
                      color: _registered ? kHomeTileBg : kHomeBlue,
                      borderRadius: BorderRadius.circular(999),
                      minimumSize: const Size.fromHeight(54),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      onPressed: _handleToggleRegister,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_registered) ...[
                            SvgPicture.asset(
                              'assets/icons/ui_check.svg',
                              width: 17,
                              height: 17,
                              excludeFromSemantics: true,
                            ),
                            const SizedBox(width: 6),
                          ],
                          Flexible(
                            child: Text(
                              _registered ? 'Registered' : 'Register',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _registered
                                    ? kHomeBlue
                                    : CupertinoColors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  CupertinoButton(
                    key: const Key('event-detail-reminder-button'),
                    minimumSize: const Size(54, 54),
                    padding: EdgeInsets.zero,
                    onPressed: _handleToggleReminder,
                    child: Semantics(
                      toggled: _reminded,
                      button: true,
                      label: _reminded ? 'Remove reminder' : 'Set reminder',
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: _reminded
                              ? const Color(0xFFD7DFFE)
                              : const Color(0xFFE7EBFE),
                          shape: BoxShape.circle,
                        ),
                        child: SizedBox.square(
                          dimension: 54,
                          child: Center(
                            child: SvgPicture.asset(
                              _reminded
                                  ? 'assets/icons/event_bell_active.svg'
                                  : 'assets/icons/detail_reminder_bell.svg',
                              width: 23,
                              height: 23,
                              excludeFromSemantics: true,
                            ),
                          ),
                        ),
                      ),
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

class _Hero extends StatelessWidget {
  const _Hero({
    required this.topInset,
    required this.title,
    required this.isRequired,
    required this.categoryLabel,
    required this.onShare,
  });

  final double topInset;
  final String title;
  final bool isRequired;
  final String categoryLabel;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: topInset + 300),
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/SMCT students-HomeCard.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              excludeFromSemantics: true,
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.0, 0.25, 0.6, 1.0],
                  colors: [
                    Color(0x660A1542),
                    Color(0x000A1542),
                    Color(0x660A1542),
                    Color(0xE6081138),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(12, topInset + 8, 12, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _RoundButton(
                      iconAsset: 'assets/icons/ui_chevron_left.svg',
                      label: 'Back',
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    const Spacer(),
                    _RoundButton(
                      buttonKey: const Key('event-detail-share-button'),
                      iconAsset: 'assets/icons/ui_share.svg',
                      label: 'Share',
                      onPressed: onShare,
                    ),
                  ],
                ),
                const SizedBox(height: 150),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (isRequired)
                            const _Chip(
                              iconAsset:
                                  'assets/icons/ui_alert_circle_fill.svg',
                              background: Color(0xF5FDE8E8),
                              foreground: kHomeAlertRed,
                              label: 'Required',
                            ),
                          _Chip(
                            iconAsset: 'assets/icons/ui_flag_fill.svg',
                            background: const Color(0xF5EEF2FF),
                            foreground: kHomeBlue,
                            label: categoryLabel,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        title,
                        style: const TextStyle(
                          color: CupertinoColors.white,
                          fontSize: 30,
                          height: 1.12,
                          letterSpacing: -0.8,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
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

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    this.buttonKey,
    required this.iconAsset,
    required this.label,
    required this.onPressed,
  });

  final Key? buttonKey;
  final String iconAsset;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      key: buttonKey,
      minimumSize: const Size(44, 44),
      padding: EdgeInsets.zero,
      onPressed: onPressed,
      child: Semantics(
        label: label,
        button: true,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: Color(0xE6FFFFFF),
            shape: BoxShape.circle,
          ),
          child: SizedBox.square(
            dimension: 40,
            child: Center(
              child: SvgPicture.asset(
                iconAsset,
                width: 20,
                height: 20,
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.iconAsset,
    required this.background,
    required this.foreground,
    required this.label,
  });

  final String iconAsset;
  final Color background;
  final Color foreground;
  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(9, 5, 12, 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(
              iconAsset,
              width: 15,
              height: 15,
              excludeFromSemantics: true,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: foreground,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _cardDecoration = ShapeDecoration(
  color: CupertinoColors.white,
  shape: RoundedSuperellipseBorder(borderRadius: kHomeCardRadius),
  shadows: kHomeCardShadow,
);

class _TapCard extends StatelessWidget {
  const _TapCard({
    required this.tapInTime,
    required this.tapInCaption,
    required this.tapOutTime,
    required this.tapOutCaption,
  });

  final String tapInTime;
  final String tapInCaption;
  final String tapOutTime;
  final String tapOutCaption;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: _cardDecoration,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _TapWindow(
                iconAsset: 'assets/icons/detail_tap_in.svg',
                label: 'Tap in',
                time: tapInTime,
                caption: tapInCaption,
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: SizedBox(
                width: 0.75,
                child: ColoredBox(color: kHomeSeparator),
              ),
            ),
            Expanded(
              child: _TapWindow(
                iconAsset: 'assets/icons/detail_tap_out.svg',
                label: 'Tap out',
                time: tapOutTime,
                caption: tapOutCaption,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TapWindow extends StatelessWidget {
  const _TapWindow({
    required this.iconAsset,
    required this.label,
    required this.time,
    required this.caption,
  });

  final String iconAsset;
  final String label;
  final String time;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SvgPicture.asset(
                iconAsset,
                width: 17,
                height: 17,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: kHomeSecondary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            time,
            style: const TextStyle(
              color: kHomeInk,
              fontSize: 23,
              height: 1.12,
              letterSpacing: -0.6,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (caption.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              caption,
              style: const TextStyle(color: kHomeSecondary, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.rows});

  final List<(String, String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: _cardDecoration,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              const Padding(
                padding: EdgeInsets.only(left: 52, right: 16),
                child: SizedBox(
                  height: 0.75,
                  width: double.infinity,
                  child: ColoredBox(color: kHomeSeparator),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  SvgPicture.asset(
                    rows[i].$1,
                    width: 22,
                    height: 22,
                    excludeFromSemantics: true,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rows[i].$2,
                          style: const TextStyle(
                            color: kHomeInk,
                            fontSize: 16,
                            height: 1.25,
                            letterSpacing: -0.25,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          rows[i].$3,
                          style: const TextStyle(
                            color: kHomeSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _eventTitle(Map<String, dynamic> event) {
  final raw = (event['title'] ?? '').toString().trim();
  return raw.isEmpty ? 'Campus Event' : raw;
}

String _trimmedString(dynamic value) => (value ?? '').toString().trim();

DateTime? _parseDate(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString())?.toLocal();
}

bool _isSameMinute(DateTime a, DateTime b) =>
    a.year == b.year &&
    a.month == b.month &&
    a.day == b.day &&
    a.hour == b.hour &&
    a.minute == b.minute;

String _formatTime(DateTime dt) {
  final period = dt.hour >= 12 ? 'PM' : 'AM';
  final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final minute = dt.minute.toString().padLeft(2, '0');
  return '$hour:$minute $period';
}

String _formatShortClock(DateTime dt) {
  final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final minute = dt.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String _formatDetailDate(DateTime dt) =>
    '${_weekdays[dt.weekday - 1]}, ${dt.day} ${_months[dt.month - 1]}';
