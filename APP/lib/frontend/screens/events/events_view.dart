import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart' show RefreshIndicator;

import '../dashboard/home_widgets.dart';

enum EventCategory {
  all('All'),
  institutional('Institutional'),
  academic('Academic'),
  sports('Sports');

  const EventCategory(this.label);
  final String label;
}

enum EventStatusFilter {
  all('All statuses'),
  checkedIn('Checked in only'),
  requiredOnly('Required only'),
  reminded('Reminded only');

  const EventStatusFilter(this.label);
  final String label;
}

class EventsView extends StatefulWidget {
  const EventsView({
    super.key,
    required this.events,
    required this.attendanceHistory,
    required this.remindedEventIds,
    required this.isLoading,
    required this.hasError,
    required this.now,
    required this.onRefresh,
    required this.onToggleReminder,
    required this.onTapEvent,
  });

  final List<Map<String, dynamic>> events;
  final List<Map<String, dynamic>> attendanceHistory;
  final Set<int> remindedEventIds;
  final bool isLoading;
  final bool hasError;
  final DateTime now;
  final Future<void> Function() onRefresh;
  final ValueChanged<int> onToggleReminder;
  final ValueChanged<Map<String, dynamic>> onTapEvent;

  @override
  State<EventsView> createState() => _EventsViewState();
}

class _EventsViewState extends State<EventsView> {
  EventCategory _category = EventCategory.all;
  EventStatusFilter _statusFilter = EventStatusFilter.all;
  bool _searchOpen = false;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    HapticFeedback.selectionClick();
    setState(() {
      _searchOpen = !_searchOpen;
      if (!_searchOpen) {
        _searchQuery = '';
        _searchController.clear();
      }
    });
  }

  void _openStatusFilterSheet() {
    HapticFeedback.selectionClick();
    showCupertinoModalPopup<void>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Filter events'),
        actions: [
          for (final filter in EventStatusFilter.values)
            CupertinoActionSheetAction(
              isDefaultAction: _statusFilter == filter,
              onPressed: () {
                Navigator.of(context).pop();
                setState(() => _statusFilter = filter);
              },
              child: Text(filter.label),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sorted = _sortEventsForTimeline(widget.events, widget.now);
    final featuredId = _featuredEventId(sorted, widget.now);
    final query = _searchQuery.trim().toLowerCase();

    final filtered = sorted.where((event) {
      if (_category != EventCategory.all &&
          eventCategoryFor(event) != _category) {
        return false;
      }
      if (query.isNotEmpty) {
        final haystack =
            '${event['title'] ?? ''} ${event['location'] ?? ''} ${event['event_type'] ?? ''}'
                .toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      final id = _asInt(event['id']);
      return switch (_statusFilter) {
        EventStatusFilter.all => true,
        EventStatusFilter.checkedIn => isEventCheckedIn(
          event,
          widget.attendanceHistory,
        ),
        EventStatusFilter.requiredOnly => isEventRequired(event),
        EventStatusFilter.reminded => widget.remindedEventIds.contains(id),
      };
    }).toList();

    final featuredIndex = featuredId == null
        ? -1
        : filtered.indexWhere((e) => _asInt(e['id']) == featuredId);
    final featuredEvent = featuredIndex >= 0 ? filtered[featuredIndex] : null;
    final remainingEvents = featuredEvent == null
        ? filtered
        : [
            for (var i = 0; i < filtered.length; i++)
              if (i != featuredIndex) filtered[i],
          ];
    final featuredDt = featuredEvent != null
        ? _parseDate(featuredEvent['event_date'])
        : null;
    final featuredMonthKey = featuredDt != null
        ? '${featuredDt.year}-${featuredDt.month}'
        : null;
    final groups = _groupByMonth(remainingEvents);

    return RefreshIndicator(
      color: kHomeBlue,
      onRefresh: widget.onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 12, bottom: 118),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: const Text(
                      'Events',
                      style: TextStyle(
                        color: kHomeInk,
                        fontSize: 32,
                        height: 1.12,
                        letterSpacing: -0.9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                CupertinoButton(
                  key: const Key('events-search-button'),
                  minimumSize: const Size(44, 44),
                  padding: EdgeInsets.zero,
                  onPressed: _toggleSearch,
                  child: Semantics(
                    label: _searchOpen ? 'Close search' : 'Search events',
                    child: SvgPicture.asset(
                      'assets/icons/event_search.svg',
                      width: 24,
                      height: 24,
                      colorFilter: ColorFilter.mode(
                        _searchOpen ? kHomeBlue : kHomeInk,
                        BlendMode.srcIn,
                      ),
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
                CupertinoButton(
                  key: const Key('events-filter-button'),
                  minimumSize: const Size(44, 44),
                  padding: EdgeInsets.zero,
                  onPressed: _openStatusFilterSheet,
                  child: Semantics(
                    label: 'Filter events',
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        SvgPicture.asset(
                          'assets/icons/event_sliders.svg',
                          width: 24,
                          height: 24,
                          colorFilter: ColorFilter.mode(
                            _statusFilter != EventStatusFilter.all
                                ? kHomeBlue
                                : kHomeInk,
                            BlendMode.srcIn,
                          ),
                          excludeFromSemantics: true,
                        ),
                        if (_statusFilter != EventStatusFilter.all)
                          const Positioned(
                            right: -2,
                            top: -2,
                            child: SizedBox.square(
                              dimension: 8,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: kHomeBlue,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_searchOpen)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: CupertinoSearchTextField(
                key: const Key('events-search-field'),
                controller: _searchController,
                placeholder: 'Search events or venues',
                backgroundColor: CupertinoColors.white,
                onChanged: (value) => setState(() => _searchQuery = value),
              ),
            ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                for (var i = 0; i < EventCategory.values.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  _CategoryChip(
                    label: EventCategory.values[i].label,
                    selected: _category == EventCategory.values[i],
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _category = EventCategory.values[i]);
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _EmptyEventsCard(
                isLoading: widget.isLoading,
                hasError: widget.hasError,
                hasActiveFilters:
                    _category != EventCategory.all ||
                    _statusFilter != EventStatusFilter.all ||
                    query.isNotEmpty,
                onClearFilters: () => setState(() {
                  _category = EventCategory.all;
                  _statusFilter = EventStatusFilter.all;
                  _searchQuery = '';
                  _searchController.clear();
                }),
              ),
            )
          else ...[
            if (featuredEvent != null) ...[
              _FeaturedSectionHeader(
                title: featuredDt != null && _isSameDay(featuredDt, widget.now)
                    ? 'Today'
                    : 'Featured',
                monthLabel: featuredDt != null
                    ? '${_months[featuredDt.month - 1]} ${featuredDt.year}'
                    : '',
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _FeaturedTimelineCard(
                  event: featuredEvent,
                  isCheckedIn: isEventCheckedIn(
                    featuredEvent,
                    widget.attendanceHistory,
                  ),
                  checkedInAt: eventCheckedInAt(
                    featuredEvent,
                    widget.attendanceHistory,
                  ),
                  isRequired: isEventRequired(featuredEvent),
                  onTap: () => widget.onTapEvent(featuredEvent),
                ),
              ),
            ],
            for (var g = 0; g < groups.length; g++) ...[
              if (g > 0 || featuredEvent != null) const SizedBox(height: 22),
              _MonthHeader(
                title:
                    featuredMonthKey != null &&
                        groups[g].key == featuredMonthKey
                    ? 'Upcoming'
                    : groups[g].title,
                semester: groups[g].semester,
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < groups[g].events.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                _buildTimelineItem(
                  event: groups[g].events[i],
                  previousEvent: i > 0 ? groups[g].events[i - 1] : null,
                ),
              ],
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildTimelineItem({
    required Map<String, dynamic> event,
    required Map<String, dynamic>? previousEvent,
  }) {
    final dt = _parseDate(event['event_date']);
    final prevDt = previousEvent != null
        ? _parseDate(previousEvent['event_date'])
        : null;
    final showDate = dt != null && (prevDt == null || !_isSameDay(dt, prevDt));
    final isToday = dt != null && _isSameDay(dt, widget.now);
    final eventId = _asInt(event['id']);
    final reminded = widget.remindedEventIds.contains(eventId);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 16, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DateRail(
            date: dt,
            visible: showDate,
            highlighted: isToday,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _StandardTimelineCard(
              event: event,
              reminded: reminded,
              onToggleReminder: () => widget.onToggleReminder(eventId),
              onTap: () => widget.onTapEvent(event),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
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
          padding: EdgeInsets.symmetric(
            horizontal: selected ? 14 : 16,
            vertical: 9,
          ),
          decoration: ShapeDecoration(
            color: selected ? const Color(0xFFD7DFFE) : CupertinoColors.white,
            shape: RoundedSuperellipseBorder(
              borderRadius: radius,
              side: selected
                  ? BorderSide.none
                  : const BorderSide(color: Color(0xFFD0D7E5)),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                SvgPicture.asset(
                  'assets/icons/ui_check.svg',
                  width: 14,
                  height: 14,
                  excludeFromSemantics: true,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  color: selected ? kHomeBlue : const Color(0xFF2B2F3B),
                  fontSize: 14.5,
                  height: 1.15,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  letterSpacing: -0.15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeaturedSectionHeader extends StatelessWidget {
  const _FeaturedSectionHeader({
    required this.title,
    required this.monthLabel,
  });

  final String title;
  final String monthLabel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: kHomeInk,
                fontSize: 21,
                height: 1.2,
                letterSpacing: -0.45,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (monthLabel.isNotEmpty)
              Text(
                monthLabel,
                style: const TextStyle(
                  color: kHomeSecondary,
                  fontSize: 15.5,
                  height: 1.2,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.15,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({required this.title, required this.semester});

  final String title;
  final String semester;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: kHomeBlue,
                fontSize: 17,
                height: 1.2,
                letterSpacing: -0.3,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (semester.isNotEmpty)
              Text(
                semester,
                style: const TextStyle(
                  color: kHomeSecondary,
                  fontSize: 14.5,
                  height: 1.2,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.1,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DateRail extends StatelessWidget {
  const _DateRail({
    required this.date,
    required this.visible,
    required this.highlighted,
  });

  final DateTime? date;
  final bool visible;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    if (!visible || date == null) {
      return const SizedBox(width: 48);
    }

    final weekday = _shortWeekdays[date!.weekday - 1];
    final day = '${date!.day}';

    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 48),
      child: Padding(
        padding: EdgeInsets.only(top: highlighted ? 2 : 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              weekday,
              maxLines: 1,
              style: TextStyle(
                color: highlighted ? kHomeBlue : kHomeSecondary,
                fontSize: 13,
                height: 1.2,
                fontWeight: highlighted ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 5),
            if (highlighted)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: kHomeBlue,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 42,
                    minHeight: 42,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Text(
                        day,
                        style: const TextStyle(
                          color: CupertinoColors.white,
                          fontSize: 18,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                  ),
                ),
              )
            else
              Text(
                day,
                style: const TextStyle(
                  color: kHomeInk,
                  fontSize: 20,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FeaturedTimelineCard extends StatelessWidget {
  const _FeaturedTimelineCard({
    required this.event,
    required this.isCheckedIn,
    required this.checkedInAt,
    required this.isRequired,
    required this.onTap,
  });

  final Map<String, dynamic> event;
  final bool isCheckedIn;
  final DateTime? checkedInAt;
  final bool isRequired;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = (event['title'] ?? 'Campus Event').toString();
    final subtitle = _formatFeaturedSubtitle(event);
    final checkedInLabel = checkedInAt != null
        ? 'Checked in ${_formatTime(checkedInAt!)}'
        : 'Checked in';
    final radius = BorderRadius.circular(26);

    return Semantics(
      button: true,
      label: '$title. $subtitle',
      child: GestureDetector(
        onTap: onTap,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            shape: RoundedSuperellipseBorder(borderRadius: radius),
            shadows: const [
              BoxShadow(
                color: Color(0x1C0C193E),
                blurRadius: 22,
                spreadRadius: -4,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: ClipRSuperellipse(
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 192),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      'assets/SMCT students-HomeCard.jpg',
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, -0.35),
                      excludeFromSemantics: true,
                    ),
                  ),
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.0, 0.36, 0.72, 1.0],
                          colors: [
                            Color(0x0E041240),
                            Color(0x22041240),
                            Color(0xB8041240),
                            Color(0xEB041240),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isCheckedIn || isRequired)
                          SizedBox(
                            width: double.infinity,
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (isCheckedIn)
                                  _EventStatusPill(
                                    label: checkedInLabel,
                                    background: const Color(0xFAFFFFFF),
                                    foreground: kHomeInk,
                                    iconAsset:
                                        'assets/icons/ui_check_circle_fill.svg',
                                  ),
                                if (isRequired)
                                  const _EventStatusPill(
                                    label: 'Required',
                                    background: Color(0xFAFDEAE9),
                                    foreground: Color(0xFFC20403),
                                    iconAsset:
                                        'assets/icons/ui_alert_circle_fill.svg',
                                  ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 58),
                        Text(
                          title,
                          style: const TextStyle(
                            color: CupertinoColors.white,
                            fontSize: 23,
                            height: 1.15,
                            letterSpacing: -0.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (subtitle.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              color: Color(0xEBFFFFFF),
                              fontSize: 15,
                              height: 1.25,
                              fontWeight: FontWeight.w500,
                              letterSpacing: -0.15,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EventStatusPill extends StatelessWidget {
  const _EventStatusPill({
    required this.label,
    required this.background,
    required this.foreground,
    required this.iconAsset,
  });

  final String label;
  final Color background;
  final Color foreground;
  final String iconAsset;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A0C193E),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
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
                style: TextStyle(
                  color: foreground,
                  fontSize: 13.5,
                  height: 1.15,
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

class _StandardTimelineCard extends StatelessWidget {
  const _StandardTimelineCard({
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
    final subtitle = _formatStandardSubtitle(event);
    final iconAsset = _eventSvgAssetFor(event);
    final radius = BorderRadius.circular(22);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: CupertinoColors.white,
          shape: RoundedSuperellipseBorder(borderRadius: radius),
          shadows: kHomeCardShadow,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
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
                      iconAsset,
                      width: 24,
                      height: 24,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: kHomeInk,
                        fontSize: 16,
                        height: 1.2,
                        letterSpacing: -0.25,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: kHomeSecondary,
                          fontSize: 13.5,
                          height: 1.25,
                          letterSpacing: -0.1,
                        ),
                      ),
                    ],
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
      ),
    );
  }
}

class _EmptyEventsCard extends StatelessWidget {
  const _EmptyEventsCard({
    required this.isLoading,
    required this.hasError,
    required this.hasActiveFilters,
    required this.onClearFilters,
  });

  final bool isLoading;
  final bool hasError;
  final bool hasActiveFilters;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final message = isLoading
        ? 'Loading campus events…'
        : hasError
        ? 'Could not load events. Pull down to try again.'
        : hasActiveFilters
        ? 'No events match your current filters.'
        : 'No active events scheduled yet.';

    return DecoratedBox(
      decoration: const ShapeDecoration(
        color: CupertinoColors.white,
        shape: RoundedSuperellipseBorder(borderRadius: kHomeCardRadius),
        shadows: kHomeCardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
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
                        'assets/icons/event_calendar.svg',
                        width: 24,
                        height: 24,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                ),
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
            if (hasActiveFilters && !isLoading) ...[
              const SizedBox(height: 8),
              CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: const Size(44, 36),
                onPressed: onClearFilters,
                child: const Text(
                  'Clear filters',
                  style: TextStyle(
                    color: kHomeBlue,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MonthGroup {
  const _MonthGroup({
    required this.key,
    required this.title,
    required this.semester,
    required this.events,
  });

  final String key;
  final String title;
  final String semester;
  final List<Map<String, dynamic>> events;
}

EventCategory eventCategoryFor(Map<String, dynamic> event) {
  final text = '${event['event_type'] ?? ''} ${event['title'] ?? ''}'
      .toLowerCase();
  if (RegExp(
    r'sport|basketball|volleyball|intramural|tournament|athletic|game|finals|league',
  ).hasMatch(text)) {
    return EventCategory.sports;
  }
  if (RegExp(
    r'academic|career|job|fair|research|colloqui|seminar|forum|quiz|exam|symposium|workshop|lecture|science|lab',
  ).hasMatch(text)) {
    return EventCategory.academic;
  }
  return EventCategory.institutional;
}

bool isEventCheckedIn(
  Map<String, dynamic> event,
  List<Map<String, dynamic>> attendanceHistory,
) {
  if (event['is_checked_in'] == true) return true;
  final id = _asInt(event['id']);
  final title = (event['title'] ?? '').toString().trim().toLowerCase();
  for (final record in attendanceHistory) {
    final status = (record['status'] ?? 'present').toString().toLowerCase();
    if (status == 'absent') continue;
    final recId = _asInt(record['event_id']);
    if (id > 0 && recId == id) return true;
    final recTitle = (record['event_title'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    if (title.isNotEmpty && recTitle == title) return true;
  }
  return false;
}

DateTime? eventCheckedInAt(
  Map<String, dynamic> event,
  List<Map<String, dynamic>> attendanceHistory,
) {
  final id = _asInt(event['id']);
  final title = (event['title'] ?? '').toString().trim().toLowerCase();
  for (final record in attendanceHistory) {
    final status = (record['status'] ?? 'present').toString().toLowerCase();
    if (status == 'absent') continue;
    final recId = _asInt(record['event_id']);
    final recTitle = (record['event_title'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    if ((id > 0 && recId == id) || (title.isNotEmpty && recTitle == title)) {
      return _parseDate(record['attended_at']) ??
          _parseDate(event['checked_in_at']);
    }
  }
  return _parseDate(event['checked_in_at']);
}

bool isEventRequired(Map<String, dynamic> event) {
  final explicit = event['is_required'] ?? event['required'];
  if (explicit is bool) return explicit;
  return eventCategoryFor(event) == EventCategory.institutional;
}

/// Static dummy campus events spanning two months across all categories.
List<Map<String, dynamic>> buildDummyEvents(DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  DateTime atDayOffset(int days, int hour, int minute) {
    final day = today.add(Duration(days: days));
    return DateTime(day.year, day.month, day.day, hour, minute);
  }

  DateTime nextMonthOn(int day, int hour, int minute) =>
      DateTime(now.year, now.month + 1, day, hour, minute);

  return [
    {
      'id': 9001,
      'title': 'Foundation Day Opening',
      'event_type': 'Institutional',
      'points': 10,
      'event_date': atDayOffset(0, 8, 0).toIso8601String(),
      'end_time': atDayOffset(0, 12, 0).toIso8601String(),
      'location': 'SMCT Gymnasium',
      'is_active': true,
      'is_required': true,
      'is_checked_in': true,
      'checked_in_at': atDayOffset(0, 7, 42).toIso8601String(),
    },
    {
      'id': 9002,
      'title': 'Marian Thanksgiving Mass',
      'event_type': 'Institutional',
      'points': 5,
      'event_date': atDayOffset(1, 7, 30).toIso8601String(),
      'location': "St. Mary's Chapel",
      'is_active': true,
      'is_required': true,
    },
    {
      'id': 9003,
      'title': 'Career Fair 2026',
      'event_type': 'Academic',
      'points': 5,
      'event_date': atDayOffset(3, 9, 0).toIso8601String(),
      'location': 'Covered Court',
      'is_active': true,
      'is_required': false,
    },
    {
      'id': 9004,
      'title': 'Basketball Finals',
      'event_type': 'Sports',
      'points': 5,
      'event_date': atDayOffset(4, 15, 0).toIso8601String(),
      'location': 'Gym Court A',
      'is_active': true,
      'is_required': false,
    },
    {
      'id': 9005,
      'title': 'Research Colloquium',
      'event_type': 'Academic',
      'points': 5,
      'event_date': atDayOffset(5, 13, 0).toIso8601String(),
      'location': 'AVR Hall',
      'is_active': true,
      'is_required': false,
    },
    {
      'id': 9006,
      'title': "Women's Volleyball Semifinals",
      'event_type': 'Sports',
      'points': 5,
      'event_date': atDayOffset(7, 14, 0).toIso8601String(),
      'location': 'Gym Court B',
      'is_active': true,
      'is_required': false,
    },
    {
      'id': 9007,
      'title': 'Student Leaders General Assembly',
      'event_type': 'Institutional',
      'points': 5,
      'event_date': atDayOffset(10, 10, 0).toIso8601String(),
      'location': 'Main Auditorium',
      'is_active': true,
      'is_required': true,
    },
    {
      'id': 9008,
      'title': 'AI & Computing Symposium',
      'event_type': 'Academic',
      'points': 5,
      'event_date': nextMonthOn(8, 9, 30).toIso8601String(),
      'location': 'IT Innovation Lab',
      'is_active': true,
      'is_required': false,
    },
    {
      'id': 9009,
      'title': 'Intramurals Opening Parade',
      'event_type': 'Sports',
      'points': 10,
      'event_date': nextMonthOn(14, 7, 0).toIso8601String(),
      'location': 'Campus Oval',
      'is_active': true,
      'is_required': true,
    },
    {
      'id': 9010,
      'title': 'Community Outreach Day',
      'event_type': 'Institutional',
      'points': 10,
      'event_date': nextMonthOn(21, 8, 0).toIso8601String(),
      'location': 'Tagum Civic Plaza',
      'is_active': true,
      'is_required': false,
    },
  ];
}

/// Uses full dummy schedule when no live events exist, and supplements a single
/// live demo row with upcoming dummy events so all categories stay populated.
List<Map<String, dynamic>> mergeDummyEventsIfSparse(
  List<Map<String, dynamic>> liveEvents,
  DateTime now,
) {
  if (liveEvents.length >= 2) return liveEvents;
  final dummies = buildDummyEvents(now);
  if (liveEvents.isEmpty) return dummies;

  final existingIds = liveEvents.map((e) => _asInt(e['id'])).toSet();
  final existingTitles = liveEvents
      .map((e) => (e['title'] ?? '').toString().trim().toLowerCase())
      .toSet();
  final liveHasToday = liveEvents.any((e) {
    final dt = _parseDate(e['event_date']);
    return dt != null && _isSameDay(dt, now);
  });

  return [
    ...liveEvents,
    for (final dummy in dummies)
      if (!existingIds.contains(_asInt(dummy['id'])) &&
          !existingTitles.contains(
            (dummy['title'] ?? '').toString().trim().toLowerCase(),
          ) &&
          !(liveHasToday &&
              _parseDate(dummy['event_date']) != null &&
              _isSameDay(_parseDate(dummy['event_date'])!, now)))
        dummy,
  ];
}

String _eventSvgAssetFor(Map<String, dynamic> event) {
  final text = '${event['event_type'] ?? ''} ${event['title'] ?? ''}'
      .toLowerCase();
  if (RegExp(r'career|job|business|fair').hasMatch(text)) {
    return 'assets/icons/event_briefcase.svg';
  }
  if (RegExp(
    r'sport|basketball|volleyball|intramural|tournament|finals|athletic',
  ).hasMatch(text)) {
    return 'assets/icons/event_basketball.svg';
  }
  if (RegExp(r'research|science|colloqui|lab|stem').hasMatch(text)) {
    return 'assets/icons/alert_flask.svg';
  }
  return 'assets/icons/event_calendar.svg';
}

int? _featuredEventId(List<Map<String, dynamic>> sorted, DateTime now) {
  for (final event in sorted) {
    final dt = _parseDate(event['event_date']);
    if (dt != null && _isSameDay(dt, now)) {
      return _asInt(event['id']);
    }
  }
  for (final event in sorted) {
    if (event['is_active'] == true) {
      return _asInt(event['id']);
    }
  }
  return null;
}

List<Map<String, dynamic>> _sortEventsForTimeline(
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
    final aUpcoming = !da.isBefore(todayStart);
    final bUpcoming = !db.isBefore(todayStart);
    if (aUpcoming != bUpcoming) return aUpcoming ? -1 : 1;
    return aUpcoming ? da.compareTo(db) : db.compareTo(da);
  });
  return copy;
}

List<_MonthGroup> _groupByMonth(List<Map<String, dynamic>> events) {
  final groups = <_MonthGroup>[];
  String? currentKey;
  for (final event in events) {
    final dt = _parseDate(event['event_date']);
    final key = dt != null ? '${dt.year}-${dt.month}' : 'upcoming';
    if (key != currentKey) {
      currentKey = key;
      groups.add(
        _MonthGroup(
          key: key,
          title: dt != null
              ? '${_months[dt.month - 1]} ${dt.year}'
              : 'Upcoming',
          semester: dt != null ? _semesterLabel(dt.month) : '',
          events: [event],
        ),
      );
    } else {
      groups.last.events.add(event);
    }
  }
  return groups;
}

String _semesterLabel(int month) {
  if (month >= 8) return '1st semester';
  if (month <= 5) return '2nd semester';
  return 'Summer';
}

String _formatFeaturedSubtitle(Map<String, dynamic> event) {
  final location = (event['location'] ?? '').toString().trim();
  final endDt = _parseDate(event['end_time'] ?? event['ends_at']);
  final startDt = _parseDate(event['event_date']);

  if (endDt != null) {
    final endText = 'until ${_formatTime(endDt)}';
    return location.isNotEmpty ? '$location, $endText' : endText;
  }
  if (startDt != null) {
    final timeText = _formatTime(startDt);
    return location.isNotEmpty ? '$location, $timeText' : timeText;
  }
  return location;
}

String _formatStandardSubtitle(Map<String, dynamic> event) {
  final location = (event['location'] ?? '').toString().trim();
  final dt = _parseDate(event['event_date']);
  if (dt != null && location.isNotEmpty) {
    return '${_formatTime(dt)}, $location';
  }
  if (dt != null) return _formatTime(dt);
  return location;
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

String _formatTime(DateTime dt) {
  final period = dt.hour >= 12 ? 'PM' : 'AM';
  final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final minute = dt.minute.toString().padLeft(2, '0');
  return '$hour:$minute $period';
}
