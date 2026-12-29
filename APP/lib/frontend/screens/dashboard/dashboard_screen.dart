import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart' show Material, RefreshIndicator;

import '../../../backend/models/announcement.dart';
import '../../../backend/models/student.dart';
import '../../../backend/services/app_api.dart';
import '../../../backend/services/student_portal_api.dart';
import '../alerts/alerts_view.dart';
import '../attendance_history/attendance_history_screen.dart';
import '../event_detail/event_detail_screen.dart';
import '../events/events_view.dart';
import '../feedback/feedback_screen.dart';
import '../login/login_screen.dart';
import '../profile/profile_view.dart';
import 'home_widgets.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.student,
    this.api,
    this.now,
    this.initialTab = 0,
  });

  final Student student;
  final StudentPortalApi? api;
  final DateTime? now;
  final int initialTab;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<Map<String, dynamic>> _totalsFuture;
  late Future<List<Map<String, dynamic>>> _eventsFuture;
  late Future<List<Announcement>> _announcementsFuture;
  late Future<List<Map<String, dynamic>>> _attendanceFuture;
  late final AppLifecycleListener _lifecycle;

  late int _tabIndex = widget.initialTab;
  final Set<int> _remindedEventIds = <int>{};
  final Set<String> _readAlertIds = <String>{};
  bool _seededDefaultReminder = false;

  StudentPortalApi get _api => widget.api ?? AppApi.instance;

  @override
  void initState() {
    super.initState();
    _load();
    // Reopening the app brings in anything sent while it was away.
    _lifecycle = AppLifecycleListener(
      onResume: () => setState(_loadAnnouncements),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _loadAnnouncements() {
    _announcementsFuture = _api.getAnnouncements(
      programCode: widget.student.programCode,
    );
  }

  void _load() {
    _totalsFuture = _api.getStudentTotals(widget.student.id);
    _eventsFuture = _api.getActiveEvents();
    _attendanceFuture = _api.getAttendanceHistory(widget.student.id);
    _loadAnnouncements();
  }

  Future<void> _refresh() async {
    setState(_load);
    await Future.wait([
      _totalsFuture.catchError((_) => const <String, dynamic>{}),
      _eventsFuture.catchError((_) => const <Map<String, dynamic>>[]),
      _attendanceFuture.catchError((_) => const <Map<String, dynamic>>[]),
      _announcementsFuture.catchError((_) => const <Announcement>[]),
    ]);
  }

  void _selectTab(int index) {
    if (_tabIndex == index) return;
    HapticFeedback.selectionClick();
    setState(() => _tabIndex = index);
  }

  void _toggleReminder(int eventId) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_remindedEventIds.contains(eventId)) {
        _remindedEventIds.remove(eventId);
      } else {
        _remindedEventIds.add(eventId);
      }
    });
  }

  void _openAttendanceHistory() {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) =>
            AttendanceHistoryScreen(student: widget.student, api: _api),
      ),
    );
  }

  void _openFeedback() {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => FeedbackScreen(student: widget.student),
      ),
    );
  }

  void _logout() {
    Navigator.of(context).pushAndRemoveUntil(
      CupertinoPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  // ponytail: the detail screen is static dummy content for now, so the
  // tapped event is not passed through yet.
  void _openEventDetail(Map<String, dynamic> event) {
    Navigator.of(
      context,
    ).push(CupertinoPageRoute<void>(builder: (_) => const EventDetailScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: CupertinoColors.transparent,
        systemNavigationBarColor: kHomeBg,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Material(
        color: kHomeBg,
        child: FutureBuilder<List<Announcement>>(
          future: _announcementsFuture,
          builder: (context, announcementSnap) {
            final announcements =
                announcementSnap.data ?? const <Announcement>[];
            return FutureBuilder<List<Map<String, dynamic>>>(
              future: _attendanceFuture,
              builder: (context, attendanceSnap) {
                final now = widget.now ?? DateTime.now();
                final attendanceHistory =
                    attendanceSnap.data ?? const <Map<String, dynamic>>[];
                final alertEntries = announcements.isEmpty
                    ? buildDummyAlertEntries(now)
                    : buildAlertEntries(
                        announcements: announcements,
                        attendanceHistory: attendanceHistory,
                        now: now,
                      );
                final hasUnreadAlerts = alertEntries.any(
                  (e) => e.defaultUnread && !_readAlertIds.contains(e.id),
                );
                return Stack(
                  children: [
                    SafeArea(
                      bottom: false,
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 480),
                          child: switch (_tabIndex) {
                            0 => _buildHomeTab(
                              announcements,
                              hasUnreadAlerts: hasUnreadAlerts,
                            ),
                            1 => _buildEventsTab(attendanceHistory),
                            2 => PopScope<void>(
                              canPop: false,
                              onPopInvokedWithResult: (didPop, _) {
                                if (!didPop) _selectTab(0);
                              },
                              child: AlertsView(
                                entries: alertEntries,
                                readIds: _readAlertIds,
                                isLoading:
                                    announcementSnap.connectionState ==
                                        ConnectionState.waiting &&
                                    attendanceSnap.connectionState ==
                                        ConnectionState.waiting,
                                hasError:
                                    announcementSnap.hasError &&
                                    attendanceSnap.hasError,
                                now: now,
                                onRefresh: _refresh,
                                onMarkRead: (id) =>
                                    setState(() => _readAlertIds.add(id)),
                                onMarkAllRead: () => setState(() {
                                  for (final e in alertEntries) {
                                    _readAlertIds.add(e.id);
                                  }
                                }),
                              ),
                            ),
                            _ => _buildProfileTab(),
                          },
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: FloatingGlassTabBar(
                        selectedIndex: _tabIndex == 2 ? 0 : _tabIndex,
                        onSelected: _selectTab,
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildHomeTab(
    List<Announcement> announcements, {
    required bool hasUnreadAlerts,
  }) {
    final now = widget.now ?? DateTime.now();
    final firstName = _firstName(widget.student.fullName);
    final initials = _initials(widget.student.fullName);
    final tapoutAlert = announcements
        .where((a) => a.type == 'tapout')
        .firstOrNull;

    return RefreshIndicator(
      color: kHomeBlue,
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 118),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Hi, $firstName',
                        style: const TextStyle(
                          color: kHomeInk,
                          fontSize: 32,
                          height: 1.12,
                          letterSpacing: -0.9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatHeaderDate(now),
                      style: const TextStyle(
                        color: kHomeSecondary,
                        fontSize: 15,
                        height: 1.3,
                        letterSpacing: -0.15,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    label: 'Alerts',
                    child: _HeaderIconButton(
                      showBadge: hasUnreadAlerts,
                      onPressed: () => _selectTab(2),
                    ),
                  ),
                  const SizedBox(width: 10),
                  CupertinoButton(
                    key: const Key('header-profile-button'),
                    minimumSize: const Size(44, 44),
                    padding: EdgeInsets.zero,
                    onPressed: () => _selectTab(3),
                    child: StudentAvatarBadge(initials: initials),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _eventsFuture,
            builder: (context, eventsSnap) {
              final isLoading =
                  eventsSnap.connectionState == ConnectionState.waiting;
              final events = eventsSnap.data ?? const <Map<String, dynamic>>[];
              final sorted = _sortEventsForHome(events, now);
              final dummyFallback = isLoading
                  ? const <Map<String, dynamic>>[]
                  : buildDummyEvents(now);
              final featured = sorted.isNotEmpty
                  ? sorted.first
                  : (dummyFallback.isNotEmpty ? dummyFallback.first : null);
              final featuredId = featured != null ? _asInt(featured['id']) : -1;
              final featuredTitle = (featured?['title'] ?? '')
                  .toString()
                  .trim()
                  .toLowerCase();
              final comingUp = sorted.length > 1
                  ? sorted.sublist(1)
                  : _buildDummyComingUp(
                      dummyFallback,
                      excludeId: featuredId,
                      excludeTitle: featuredTitle,
                    );

              if (!_seededDefaultReminder && comingUp.isNotEmpty) {
                _seededDefaultReminder = true;
                final firstId = _asInt(comingUp.first['id']);
                if (firstId > 0) _remindedEventIds.add(firstId);
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeroSection(featured, eventsSnap, now),
                  const SizedBox(height: 16),
                  _buildProgressCard(tapoutAlert),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Coming up',
                          style: TextStyle(
                            color: kHomeInk,
                            fontSize: 21,
                            height: 1.2,
                            letterSpacing: -0.4,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CupertinoButton(
                        minimumSize: const Size(44, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        onPressed: () => _selectTab(1),
                        child: const Text(
                          'See all',
                          style: TextStyle(
                            color: kHomeBlue,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildComingUpCard(comingUp, eventsSnap),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSection(
    Map<String, dynamic>? featured,
    AsyncSnapshot<List<Map<String, dynamic>>> snap,
    DateTime now,
  ) {
    if (featured == null) {
      final loading = snap.connectionState == ConnectionState.waiting;
      return FeaturedEventHeroCard(
        badgeLabel: loading ? 'Loading' : 'Campus life',
        title: loading ? 'Checking events…' : 'No active events today',
        location: snap.hasError
            ? 'Pull down to refresh your schedule'
            : 'St. Mary’s College of Tagum',
        timeCaption: snap.hasError
            ? 'Unable to reach event schedule'
            : 'Check back soon for upcoming campus events',
        isLive: false,
      );
    }

    final title = (featured['title'] ?? 'Campus Event').toString();
    final location = (featured['location'] ?? 'SMCTI Campus').toString();
    final dt = _parseDate(featured['event_date']);
    final isToday = dt != null && _isSameDay(dt, now);
    final isLive = featured['is_active'] == true || isToday;
    final timeCaption = dt != null
        ? (isToday ? 'Starts at ${_formatTime(dt)}' : _formatEventSchedule(dt))
        : '${_asInt(featured['points'])} activity pts';

    return FeaturedEventHeroCard(
      badgeLabel: isLive ? 'Happening now' : 'Featured event',
      title: title,
      location: location,
      timeCaption: timeCaption,
      isLive: isLive,
      onTap: () => _openEventDetail(featured),
    );
  }

  Widget _buildProgressCard(Announcement? tapoutAlert) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _totalsFuture,
      builder: (context, snapshot) {
        final totals = snapshot.data ?? const <String, dynamic>{};
        final attended = _asInt(totals['total_events_attended']);
        final points = _asInt(totals['total_points']);
        final target = math.max(20, attended);

        final hasAlert = tapoutAlert != null;
        final pointsLabel = points == 1
            ? '1 activity point earned'
            : '$points activity points earned';
        final subtitle = snapshot.hasError
            ? 'Unable to load attendance totals'
            : tapoutAlert != null
            ? _tapoutSubtitle(tapoutAlert)
            : pointsLabel;

        return Semantics(
          button: true,
          label: '$attended of $target signed. $subtitle. Open activity card.',
          child: GestureDetector(
            onTap: _openAttendanceHistory,
            child: DecoratedBox(
              decoration: const ShapeDecoration(
                color: CupertinoColors.white,
                shape: RoundedSuperellipseBorder(borderRadius: kHomeCardRadius),
                shadows: kHomeCardShadow,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                child: Row(
                  children: [
                    AttendanceProgressRing(
                      completed: attended,
                      total: target,
                      hasWarning: hasAlert || attended < target,
                      hasAlert: hasAlert,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$attended of $target signed',
                            style: const TextStyle(
                              color: kHomeInk,
                              fontSize: 18,
                              height: 1.2,
                              letterSpacing: -0.35,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: hasAlert || snapshot.hasError
                                  ? kHomeAlertRed
                                  : kHomeSecondary,
                              fontSize: 14,
                              height: 1.3,
                              fontWeight: hasAlert
                                  ? FontWeight.w500
                                  : FontWeight.w400,
                              letterSpacing: -0.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    SvgPicture.asset(
                      'assets/icons/profile_chevron.svg',
                      width: 16,
                      height: 16,
                      excludeFromSemantics: true,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildComingUpCard(
    List<Map<String, dynamic>> comingUp,
    AsyncSnapshot<List<Map<String, dynamic>>> snap,
  ) {
    final visible = comingUp.take(3).toList();
    return DecoratedBox(
      decoration: const ShapeDecoration(
        color: CupertinoColors.white,
        shape: RoundedSuperellipseBorder(borderRadius: kHomeCardRadius),
        shadows: kHomeCardShadow,
      ),
      child: ClipRSuperellipse(
        borderRadius: kHomeCardRadius,
        child: visible.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 20,
                ),
                child: Text(
                  snap.connectionState == ConnectionState.waiting
                      ? 'Loading upcoming events…'
                      : snap.hasError
                      ? 'Could not load upcoming events. Pull down to retry.'
                      : 'No more upcoming events scheduled yet.',
                  style: const TextStyle(
                    color: kHomeSecondary,
                    fontSize: 14.5,
                    height: 1.35,
                  ),
                ),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < visible.length; i++) ...[
                    if (i > 0)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 18),
                        child: SizedBox(
                          height: 0.75,
                          width: double.infinity,
                          child: ColoredBox(color: kHomeSeparator),
                        ),
                      ),
                    _UpcomingEventRow(
                      event: visible[i],
                      reminded: _remindedEventIds.contains(
                        _asInt(visible[i]['id']),
                      ),
                      onToggleReminder: () =>
                          _toggleReminder(_asInt(visible[i]['id'])),
                      onTap: () => _openEventDetail(visible[i]),
                    ),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _buildEventsTab(List<Map<String, dynamic>> attendanceHistory) {
    final now = widget.now ?? DateTime.now();
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _eventsFuture,
      builder: (context, snap) {
        final isLoading = snap.connectionState == ConnectionState.waiting;
        final events = isLoading
            ? const <Map<String, dynamic>>[]
            : mergeDummyEventsIfSparse(
                snap.data ?? const <Map<String, dynamic>>[],
                now,
              );
        return EventsView(
          events: events,
          attendanceHistory: attendanceHistory,
          remindedEventIds: _remindedEventIds,
          isLoading: isLoading,
          hasError: snap.hasError,
          now: now,
          onRefresh: _refresh,
          onToggleReminder: _toggleReminder,
          onTapEvent: _openEventDetail,
        );
      },
    );
  }

  Widget _buildProfileTab() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _totalsFuture,
      builder: (context, snapshot) {
        final totals = snapshot.data ?? const <String, dynamic>{};
        final attended = _asInt(totals['total_events_attended']);
        final target = math.max(20, attended);
        return ProfileView(
          student: widget.student,
          attendedCount: attended,
          targetCount: target,
          onRefresh: _refresh,
          onOpenAttendance: _openAttendanceHistory,
          onOpenFeedback: _openFeedback,
          onLogout: _logout,
        );
      },
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({required this.showBadge, required this.onPressed});

  final bool showBadge;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      key: const Key('header-alerts-button'),
      minimumSize: const Size(44, 44),
      padding: EdgeInsets.zero,
      onPressed: onPressed,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: CupertinoColors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Color(0x0D0C193E),
              blurRadius: 12,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: SizedBox.square(
          dimension: 44,
          child: Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                SvgPicture.asset(
                  'assets/icons/nav_alerts.svg',
                  width: 21,
                  height: 21,
                  excludeFromSemantics: true,
                ),
                if (showBadge)
                  Positioned(
                    right: -1,
                    top: -1,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE11D48),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: CupertinoColors.white,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UpcomingEventRow extends StatelessWidget {
  const _UpcomingEventRow({
    required this.event,
    required this.reminded,
    required this.onToggleReminder,
    required this.onTap,
  });

  final Map<String, dynamic> event;
  final bool reminded;
  final VoidCallback onToggleReminder;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = (event['title'] ?? 'Campus Event').toString();
    final type = (event['event_type'] ?? title).toString();
    final dt = _parseDate(event['event_date']);
    final schedule = dt != null
        ? _formatEventSchedule(dt)
        : (event['location'] ?? 'Schedule TBA').toString();

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
        child: Row(
          children: [
            DecoratedBox(
              decoration: ShapeDecoration(
                color: kHomeTileBg,
                shape: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: SizedBox.square(
                dimension: 46,
                child: Center(
                  child: SvgPicture.asset(
                    _upcomingSvgAssetFor(type, title),
                    width: 24,
                    height: 24,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: kHomeInk,
                      fontSize: 16,
                      height: 1.2,
                      letterSpacing: -0.25,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    schedule,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: kHomeSecondary,
                      fontSize: 13.5,
                      height: 1.25,
                      letterSpacing: -0.1,
                    ),
                  ),
                ],
              ),
            ),
            CupertinoButton(
              minimumSize: const Size(44, 44),
              padding: EdgeInsets.zero,
              onPressed: onToggleReminder,
              child: Semantics(
                toggled: reminded,
                label: reminded
                    ? 'Remove reminder for $title'
                    : 'Set reminder for $title',
                child: SvgPicture.asset(
                  reminded
                      ? 'assets/icons/event_bell_active.svg'
                      : 'assets/icons/event_bell.svg',
                  width: 22,
                  height: 22,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

List<Map<String, dynamic>> _sortEventsForHome(
  List<Map<String, dynamic>> events,
  DateTime now,
) {
  final copy = List<Map<String, dynamic>>.from(events);
  final todayStart = DateTime(now.year, now.month, now.day);
  copy.sort((a, b) {
    final da = _parseDate(a['event_date']);
    final db = _parseDate(b['event_date']);
    if (da == null && db == null) return 0;
    if (da == null) return 1;
    if (db == null) return -1;
    final aCurrentOrFuture = !da.isBefore(todayStart);
    final bCurrentOrFuture = !db.isBefore(todayStart);
    if (aCurrentOrFuture != bCurrentOrFuture) {
      return aCurrentOrFuture ? -1 : 1;
    }
    return aCurrentOrFuture ? da.compareTo(db) : db.compareTo(da);
  });
  return copy;
}

List<Map<String, dynamic>> _buildDummyComingUp(
  List<Map<String, dynamic>> dummies, {
  required int excludeId,
  required String excludeTitle,
}) {
  if (dummies.isEmpty) return const [];
  const preferredOrder = [9003, 9005, 9004];
  final filtered = dummies.where((e) {
    final id = _asInt(e['id']);
    final title = (e['title'] ?? '').toString().trim().toLowerCase();
    return id != excludeId && (excludeTitle.isEmpty || title != excludeTitle);
  }).toList();
  filtered.sort((a, b) {
    final ia = preferredOrder.indexOf(_asInt(a['id']));
    final ib = preferredOrder.indexOf(_asInt(b['id']));
    if (ia >= 0 && ib >= 0) return ia.compareTo(ib);
    if (ia >= 0) return -1;
    if (ib >= 0) return 1;
    return 0;
  });
  return filtered.take(3).toList();
}

String _upcomingSvgAssetFor(String type, String title) {
  final text = '$type $title'.toLowerCase();
  if (text.contains('career') ||
      text.contains('job') ||
      text.contains('business') ||
      text.contains('fair')) {
    return 'assets/icons/event_briefcase.svg';
  }
  if (text.contains('research') ||
      text.contains('science') ||
      text.contains('colloquium') ||
      text.contains('lab')) {
    return 'assets/icons/alert_flask.svg';
  }
  if (text.contains('sport') ||
      text.contains('basketball') ||
      text.contains('volleyball') ||
      text.contains('intramural')) {
    return 'assets/icons/event_basketball.svg';
  }
  return 'assets/icons/event_calendar.svg';
}

String _firstName(String fullName) {
  final trimmed = fullName.trim();
  if (trimmed.isEmpty) return 'Marian';
  if (trimmed.contains(',')) {
    final afterComma = trimmed.split(',').skip(1).join(' ').trim();
    if (afterComma.isNotEmpty) {
      return afterComma.split(RegExp(r'\s+')).first;
    }
  }
  return trimmed.split(RegExp(r'\s+')).first;
}

String _initials(String fullName) {
  final parts = fullName
      .replaceAll(',', ' ')
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'M';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

String _tapoutSubtitle(Announcement alert) {
  if (alert.eventTitle != null && alert.eventTitle!.trim().isNotEmpty) {
    final msg = alert.message.trim();
    if (msg.toLowerCase().contains(alert.eventTitle!.toLowerCase())) return msg;
    return '${alert.eventTitle} has no tap-out';
  }
  return alert.message.isNotEmpty ? alert.message : alert.title;
}

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

DateTime? _parseDate(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString())?.toLocal();
}

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const _shortWeekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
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

String _formatHeaderDate(DateTime dt) =>
    '${_weekdays[dt.weekday - 1]}, ${dt.day} ${_months[dt.month - 1]}';

String _formatEventSchedule(DateTime dt) =>
    '${_shortWeekdays[dt.weekday - 1]} ${dt.day} ${_shortMonths[dt.month - 1]}, ${_formatTime(dt)}';

String _formatTime(DateTime dt) {
  final period = dt.hour >= 12 ? 'PM' : 'AM';
  final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final minute = dt.minute.toString().padLeft(2, '0');
  return '$hour:$minute $period';
}
