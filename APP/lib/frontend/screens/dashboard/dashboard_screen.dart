import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart' show Material, RefreshIndicator;

import '../../../backend/models/alert_settings.dart';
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
  late Student _student = widget.student;
  late Future<Map<String, dynamic>> _totalsFuture;
  late Future<List<Map<String, dynamic>>> _eventsFuture;
  late Future<List<Announcement>> _announcementsFuture;
  late Future<List<Map<String, dynamic>>> _attendanceFuture;
  late Future<Set<int>> _remindersFuture;
  late Future<Set<int>> _registrationsFuture;
  late Future<Set<String>> _readAlertsFuture;
  late Future<AlertSettings> _alertSettingsFuture;
  late final AppLifecycleListener _lifecycle;

  int _remindersVersion = 0;
  int _registrationsVersion = 0;
  int _readAlertsVersion = 0;
  final _pendingReminders = <int, int>{};
  final _pendingRegistrations = <int, int>{};
  int _readReload = 0;
  Future<AlertSettings>? _pendingSettings;
  int _alertSettingsVersion = 0;
  late int _tabIndex = widget.initialTab;
  final Set<int> _remindedEventIds = <int>{};
  final Set<int> _registeredEventIds = <int>{};
  final Set<String> _readAlertIds = <String>{};
  AlertSettings _alertSettings = const AlertSettings();
  AlertSettings _confirmedAlertSettings = const AlertSettings();
  bool _alertSettingsLoaded = false;

  StudentPortalApi get _api => widget.api ?? AppApi.instance;

  @override
  void didUpdateWidget(covariant DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.student != widget.student) {
      _student = widget.student;
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
    // Reopening the app brings in anything sent while it was away.
    _lifecycle = AppLifecycleListener(onResume: () => setState(_load));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _loadAnnouncements() {
    _announcementsFuture = _api.getAnnouncements(
      programCode: _student.programCode,
    );
  }

  void _load() {
    final remindersVersion = ++_remindersVersion;
    final registrationsVersion = ++_registrationsVersion;
    final readAlertsVersion = ++_readAlertsVersion;

    _totalsFuture = _api.getStudentTotals(_student.id);
    _eventsFuture = _api.getActiveEvents();
    _attendanceFuture = _api.getAttendanceHistory(_student.id);
    _loadAnnouncements();
    _remindersFuture = _api.getEventReminders(_student.id);
    _remindersFuture
        .then((ids) {
          if (!mounted || remindersVersion != _remindersVersion) return;
          setState(() {
            _pendingReminders.clear();
            _remindedEventIds
              ..clear()
              ..addAll(ids);
          });
        })
        .catchError((_) {});
    _registrationsFuture = _api.getEventRegistrations(_student.id);
    _registrationsFuture
        .then((ids) {
          if (!mounted || registrationsVersion != _registrationsVersion) return;
          setState(() {
            _pendingRegistrations.clear();
            _registeredEventIds
              ..clear()
              ..addAll(ids);
          });
        })
        .catchError((_) {});
    _readAlertsFuture = _api.getReadAlertIds(_student.id);
    _readAlertsFuture
        .then((ids) {
          if (!mounted || readAlertsVersion != _readAlertsVersion) return;
          setState(() {
            _readReload++;
            _readAlertIds
              ..clear()
              ..addAll(ids);
          });
        })
        .catchError((_) {});
    // A refresh during a write could return the pre-save preferences.
    if (_pendingSettings != null) return;
    final alertSettingsVersion = ++_alertSettingsVersion;
    _alertSettingsFuture = _api.getAlertSettings(_student.id);
    _alertSettingsFuture
        .then((settings) {
          if (!mounted || alertSettingsVersion != _alertSettingsVersion) return;
          setState(() {
            _alertSettings = settings;
            _confirmedAlertSettings = settings;
            _alertSettingsLoaded = true;
          });
        })
        .catchError((_) {});
  }

  Future<void> _refresh() async {
    setState(_load);
    await Future.wait([
      _totalsFuture.catchError((_) => const <String, dynamic>{}),
      _eventsFuture.catchError((_) => const <Map<String, dynamic>>[]),
      _attendanceFuture.catchError((_) => const <Map<String, dynamic>>[]),
      _announcementsFuture.catchError((_) => const <Announcement>[]),
      _remindersFuture.catchError((_) => const <int>{}),
      _registrationsFuture.catchError((_) => const <int>{}),
      _readAlertsFuture.catchError((_) => const <String>{}),
      _alertSettingsFuture.catchError((_) => _alertSettings),
    ]);
  }

  Future<void> _saveAlertSettings(AlertSettings next) async {
    // Each write replaces the full row. Send snapshots in tap order, even
    // when the user closes the settings screen before a save completes.
    final previous = _pendingSettings;
    final version = ++_alertSettingsVersion;
    setState(() => _alertSettings = next);
    Future<void> persist() async {
      if (previous != null) await previous;
      await _api.saveAlertSettings(studentId: _student.id, settings: next);
      _confirmedAlertSettings = next;
    }

    final save = persist();
    _pendingSettings = save.then(
      (_) => next,
      onError: (Object _) => _confirmedAlertSettings,
    );
    try {
      await save;
    } catch (_) {
      if (mounted && version == _alertSettingsVersion) {
        setState(() => _alertSettings = _confirmedAlertSettings);
      }
      rethrow;
    } finally {
      if (mounted && version == _alertSettingsVersion) {
        setState(() => _pendingSettings = null);
      }
    }
  }

  Future<Student> _saveStudentProfile({
    required String fullName,
    String? programCode,
    String? yearLevel,
    String? semester,
    String? schoolYear,
    String? religion,
  }) async {
    final previousProgram = _student.programCode;
    final updated = await _api.updateStudentProfile(
      studentId: _student.id,
      fullName: fullName,
      programCode: programCode,
      yearLevel: yearLevel,
      semester: semester,
      schoolYear: schoolYear,
      religion: religion,
    );
    if (mounted) {
      setState(() {
        _student = updated;
        if (previousProgram != updated.programCode) _loadAnnouncements();
      });
    }
    return updated;
  }

  Future<void> _markAlertsRead(Iterable<String> keys) async {
    final toMark = keys
        .map((k) => k.trim())
        .where((k) => k.isNotEmpty && !_readAlertIds.contains(k))
        .toSet();
    if (toMark.isEmpty) return;
    ++_readAlertsVersion;
    // Read batches are disjoint. Only a successful reload supersedes them.
    final reload = _readReload;
    setState(() => _readAlertIds.addAll(toMark));
    try {
      await _api.markAlertsRead(studentId: _student.id, alertKeys: toMark);
    } catch (_) {
      if (mounted && reload == _readReload) {
        setState(() => _readAlertIds.removeAll(toMark));
      }
    }
  }

  void _selectTab(int index) {
    if (_tabIndex == index) return;
    HapticFeedback.selectionClick();
    setState(() => _tabIndex = index);
  }

  Future<void> _setReminder(int eventId, bool reminded) async {
    final version = ++_remindersVersion;
    _pendingReminders[eventId] = version;
    final wasReminded = _remindedEventIds.contains(eventId);
    setState(() {
      if (reminded) {
        _remindedEventIds.add(eventId);
      } else {
        _remindedEventIds.remove(eventId);
      }
    });
    try {
      await _api.setEventReminder(
        studentId: _student.id,
        eventId: eventId,
        reminded: reminded,
      );
    } catch (_) {
      if (mounted && _pendingReminders[eventId] == version) {
        setState(() {
          if (wasReminded) {
            _remindedEventIds.add(eventId);
          } else {
            _remindedEventIds.remove(eventId);
          }
        });
      }
      rethrow;
    } finally {
      if (_pendingReminders[eventId] == version) {
        _pendingReminders.remove(eventId);
      }
    }
  }

  Future<void> _setRegistration(int eventId, bool registered) async {
    final version = ++_registrationsVersion;
    _pendingRegistrations[eventId] = version;
    final wasRegistered = _registeredEventIds.contains(eventId);
    setState(() {
      if (registered) {
        _registeredEventIds.add(eventId);
      } else {
        _registeredEventIds.remove(eventId);
      }
    });
    try {
      await _api.setEventRegistration(
        studentId: _student.id,
        eventId: eventId,
        registered: registered,
      );
    } catch (_) {
      if (mounted && _pendingRegistrations[eventId] == version) {
        setState(() {
          if (wasRegistered) {
            _registeredEventIds.add(eventId);
          } else {
            _registeredEventIds.remove(eventId);
          }
        });
      }
      rethrow;
    } finally {
      if (_pendingRegistrations[eventId] == version) {
        _pendingRegistrations.remove(eventId);
      }
    }
  }

  Future<void> _toggleReminder(int eventId) async {
    HapticFeedback.selectionClick();
    final next = !_remindedEventIds.contains(eventId);
    try {
      await _setReminder(eventId, next);
    } catch (_) {
      if (!mounted) return;
      showCupertinoDialog<void>(
        context: context,
        builder: (context) => CupertinoAlertDialog(
          title: const Text('Reminder not updated'),
          content: const Text('Could not update reminder. Please try again.'),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  void _openAttendanceHistory() {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => AttendanceHistoryScreen(student: _student, api: _api),
      ),
    );
  }

  void _openFeedback() {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => FeedbackScreen(student: _student, api: _api),
      ),
    );
  }

  Future<void> _logout() async {
    try {
      await _api.signOut();
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      CupertinoPageRoute<void>(builder: (_) => LoginScreen(api: widget.api)),
      (_) => false,
    );
  }

  void _openEventDetail(Map<String, dynamic> event) {
    final eventId = _asInt(event['id']);
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => EventDetailScreen(
          event: event,
          isRegistered: _registeredEventIds.contains(eventId),
          isReminded: _remindedEventIds.contains(eventId),
          onToggleRegister: eventId > 0
              ? (registered) => _setRegistration(eventId, registered)
              : null,
          onToggleReminder: eventId > 0
              ? (reminded) => _setReminder(eventId, reminded)
              : null,
        ),
      ),
    );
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
                final alertEntries = buildAlertEntries(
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
                              attendanceHistory,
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
                                onMarkRead: (id) => _markAlertsRead([id]),
                                onMarkAllRead: () => _markAlertsRead(
                                  alertEntries
                                      .where(
                                        (e) =>
                                            e.defaultUnread &&
                                            !_readAlertIds.contains(e.id),
                                      )
                                      .map((e) => e.id),
                                ),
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
    List<Announcement> announcements,
    List<Map<String, dynamic>> history, {
    required bool hasUnreadAlerts,
  }) {
    final now = widget.now ?? DateTime.now();
    final firstName = _firstName(_student.fullName);
    final initials = _initials(_student.fullName);
    final alerts = announcements.where((a) => a.type == 'tapout').toList();
    final scans =
        history
            .where(
              (r) =>
                  (r['status'] == 'present' || r['status'] == 'late') &&
                  _parseDate(r['attended_at']) != null,
            )
            .toList()
          ..sort(
            (a, b) =>
                _parseDate(b['attended_at'])!
                    .compareTo(_parseDate(a['attended_at'])!),
          );
    final recentScans = scans.take(3).toList();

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
              final today =
                  (eventsSnap.data ?? const <Map<String, dynamic>>[]).where((
                    e,
                  ) {
                    final dt = _parseDate(e['event_date']);
                    return dt != null && _isSameDay(dt, now);
                  }).toList()..sort(
                    (a, b) =>
                        _parseDate(a['event_date'])!
                            .compareTo(_parseDate(b['event_date'])!),
                  );
              final scansToday = scans
                  .where((r) => _isSameDay(_parseDate(r['attended_at'])!, now))
                  .toList();
              final event =
                  today
                      .where((e) => eventCheckedInAt(e, scansToday) != null)
                      .lastOrNull ??
                  today
                      .where((e) => !_parseDate(e['event_date'])!.isBefore(now))
                      .firstOrNull ??
                  today.lastOrNull;
              final scan = event == null
                  ? null
                  : eventCheckedInAt(event, scansToday);
              return FeaturedEventHeroCard(
                badgeLabel: 'Today',
                title:
                    event?['title']?.toString() ??
                    (eventsSnap.hasError
                        ? 'Schedule unavailable'
                        : eventsSnap.connectionState == ConnectionState.waiting
                        ? 'Loading events...'
                        : 'No campus events scheduled today.'),
                location: event == null
                    ? 'View calendar'
                    : (event['location'] ?? 'SMCTI Campus').toString(),
                timeCaption: event == null
                    ? ''
                    : scan != null
                    ? 'Checked in at ${_formatTime(scan.toLocal())}'
                    : 'Starts at ${_formatTime(_parseDate(event['event_date'])!)}',
                isLive: scan != null,
                onTap: event == null
                    ? () => _selectTab(1)
                    : () => _openEventDetail(event),
              );
            },
          ),
          const SizedBox(height: 20),
          _heading('My activity card'),
          const SizedBox(height: 8),
          _buildProgressCard(),
          if (alerts.isNotEmpty) ...[
            const SizedBox(height: 20),
            _heading('Needs attention'),
            for (final alert in alerts)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: CupertinoButton(
                  color: CupertinoColors.white,
                  borderRadius: BorderRadius.circular(20),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  alignment: Alignment.centerLeft,
                  onPressed: () => showCupertinoDialog<void>(
                    context: context,
                    builder: (context) => CupertinoAlertDialog(
                      title: Text(alert.title),
                      content: Text(
                        [
                          if (alert.eventTitle?.isNotEmpty == true)
                            alert.eventTitle!,
                          if (alert.message.isNotEmpty) alert.message,
                          'Contact the event organizer about your attendance record.',
                        ].join('\n\n'),
                      ),
                      actions: [
                        CupertinoDialogAction(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Done'),
                        ),
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      SvgPicture.asset(
                        'assets/icons/home_tapout.svg',
                        width: 34,
                        height: 34,
                        excludeFromSemantics: true,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              alert.title,
                              style: const TextStyle(
                                color: kHomeInk,
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _tapoutSubtitle(alert),
                              style: const TextStyle(
                                color: kHomeSecondary,
                                fontSize: 14,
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
          ],
          if (recentScans.isNotEmpty) ...[
            const SizedBox(height: 20),
            _heading('Recent activity'),
            const SizedBox(height: 8),
            _buildRecentActivityCard(recentScans, now),
          ],
        ],
      ),
    );
  }

  Widget _buildRecentActivityCard(
    List<Map<String, dynamic>> scans,
    DateTime now,
  ) {
    return DecoratedBox(
      decoration: const ShapeDecoration(
        color: CupertinoColors.white,
        shape: RoundedSuperellipseBorder(borderRadius: kHomeCardRadius),
        shadows: kHomeCardShadow,
      ),
      child: ClipRSuperellipse(
        borderRadius: kHomeCardRadius,
        child: Column(
          children: [
            for (var i = 0; i < scans.length; i++) ...[
              if (i > 0)
                const Padding(
                  padding: EdgeInsets.only(left: 62),
                  child: SizedBox(
                    height: 1,
                    width: double.infinity,
                    child: ColoredBox(color: kHomeSeparator),
                  ),
                ),
              _buildRecentActivityRow(scans[i], now),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRecentActivityRow(Map<String, dynamic> scan, DateTime now) {
    final rawTitle = (scan['event_title'] ?? '').toString().trim();
    final title = rawTitle.isEmpty ? 'Campus Event' : rawTitle;
    final dt = _parseDate(scan['attended_at'])!;
    final isLate = scan['status'] == 'late';
    final subtitle =
        '${_formatShortDate(dt, now)} · ${_formatTime(dt)}${isLate ? ' · Late' : ''}';

    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      borderRadius: BorderRadius.zero,
      alignment: Alignment.centerLeft,
      onPressed: _openAttendanceHistory,
      child: Row(
        children: [
          SvgPicture.asset(
            'assets/icons/home_check_in.svg',
            width: 34,
            height: 34,
            excludeFromSemantics: true,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: kHomeInk,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(color: kHomeSecondary, fontSize: 14),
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
    );
  }

  Widget _heading(String title) => Semantics(
    header: true,
    child: Text(
      title,
      style: const TextStyle(
        fontSize: 21,
        fontWeight: FontWeight.w700,
        color: kHomeInk,
      ),
    ),
  );

  Widget _buildProgressCard() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _totalsFuture,
      builder: (context, snapshot) {
        final totals = snapshot.data ?? const <String, dynamic>{};
        final attended = _asInt(totals['total_events_attended']);
        final target = math.max(20, attended);
        final subtitle = snapshot.hasError
            ? 'Unable to load attendance totals'
            : snapshot.connectionState == ConnectionState.waiting
            ? 'Loading progress...'
            : '${target - attended} to go · Open card';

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
                      hasWarning: false,
                      hasAlert: false,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            snapshot.hasData
                                ? '$attended of $target signed'
                                : 'Attendance progress',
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
                              color: snapshot.hasError
                                  ? kHomeAlertRed
                                  : kHomeSecondary,
                              fontSize: 14,
                              height: 1.3,
                              fontWeight: FontWeight.w400,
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

  Widget _buildEventsTab(List<Map<String, dynamic>> attendanceHistory) {
    final now = widget.now ?? DateTime.now();
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _eventsFuture,
      builder: (context, snap) {
        final isLoading = snap.connectionState == ConnectionState.waiting;
        final events = isLoading
            ? const <Map<String, dynamic>>[]
            : (snap.data ?? const <Map<String, dynamic>>[]);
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
          student: _student,
          attendedCount: attended,
          targetCount: target,
          alertSettings: _alertSettings,
          loadAlertSettings:
              _pendingSettings ??
              (_alertSettingsLoaded ? null : _alertSettingsFuture),
          onSaveAlertSettings: _saveAlertSettings,
          onSaveStudentProfile: _saveStudentProfile,
          onStudentChanged: (updated) => setState(() => _student = updated),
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
String _formatHeaderDate(DateTime dt) =>
    '${_weekdays[dt.weekday - 1]}, ${dt.day} ${_months[dt.month - 1]}';

String _formatShortDate(DateTime dt, DateTime now) {
  final month = _months[dt.month - 1].substring(0, 3);
  return dt.year == now.year
      ? '${dt.day} $month'
      : '${dt.day} $month ${dt.year}';
}

String _formatTime(DateTime dt) {
  final period = dt.hour >= 12 ? 'PM' : 'AM';
  final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final minute = dt.minute.toString().padLeft(2, '0');
  return '$hour:$minute $period';
}
