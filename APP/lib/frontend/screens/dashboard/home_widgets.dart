import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

const kHomeBg = Color(0xFFF5F6FB);
const kHomeBlue = Color(0xFF0115FA);
const kHomeInk = Color(0xFF141416);
const kHomeSecondary = Color(0xFF646C80);
const kHomeSeparator = Color(0xFFE7EAF2);
const kHomeTileBg = Color(0xFFEEF1FE);
const kHomeGold = Color(0xFFFCD12A);
const kHomeAlertRed = Color(0xFFC81E2B);
const kHomeCardRadius = BorderRadius.all(Radius.circular(24));

const kHomeCardShadow = [
  BoxShadow(
    color: Color(0x0A0C193E),
    blurRadius: 20,
    offset: Offset(0, 6),
  ),
];

/// Floating translucent Apple-style pill navigation bar (without Tap ID FAB).
class FloatingGlassTabBar extends StatelessWidget {
  const FloatingGlassTabBar({
    super.key,
    required this.selectedIndex,
    required this.hasUnreadAlerts,
    required this.onSelected,
  });

  final int selectedIndex;
  final bool hasUnreadAlerts;
  final ValueChanged<int> onSelected;

  static const _tabs = [
    (
      label: 'Home',
      icon: 'assets/icons/nav_home.svg',
      activeIcon: 'assets/icons/nav_home_fill.svg',
    ),
    (
      label: 'Events',
      icon: 'assets/icons/nav_events.svg',
      activeIcon: 'assets/icons/nav_events_fill.svg',
    ),
    (
      label: 'Alerts',
      icon: 'assets/icons/nav_alerts.svg',
      activeIcon: 'assets/icons/nav_alerts_fill.svg',
    ),
    (
      label: 'Profile',
      icon: 'assets/icons/nav_profile.svg',
      activeIcon: 'assets/icons/nav_profile_fill.svg',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(999);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: DecoratedBox(
            decoration: ShapeDecoration(
              shape: RoundedSuperellipseBorder(borderRadius: radius),
              shadows: const [
                BoxShadow(
                  color: Color(0x180C193E),
                  blurRadius: 24,
                  spreadRadius: -2,
                  offset: Offset(0, 8),
                ),
                BoxShadow(
                  color: Color(0x0A0C193E),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: ClipRSuperellipse(
              borderRadius: radius,
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: const Color(0xEBFFFFFF),
                    shape: RoundedSuperellipseBorder(
                      borderRadius: radius,
                      side: const BorderSide(color: Color(0xE6FFFFFF)),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Row(
                      children: [
                        for (var i = 0; i < _tabs.length; i++)
                          Expanded(
                            child: _TabPillItem(
                              label: _tabs[i].label,
                              svgAsset: selectedIndex == i
                                  ? _tabs[i].activeIcon
                                  : _tabs[i].icon,
                              selected: selectedIndex == i,
                              showDot: i == 2 && hasUnreadAlerts,
                              onTap: () => onSelected(i),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabPillItem extends StatelessWidget {
  const _TabPillItem({
    required this.label,
    required this.svgAsset,
    required this.selected,
    required this.showDot,
    required this.onTap,
  });

  final String label;
  final String svgAsset;
  final bool selected;
  final bool showDot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? kHomeBlue : kHomeInk;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: CupertinoButton(
        minimumSize: const Size(44, 52),
        padding: EdgeInsets.zero,
        onPressed: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFE7EBFE) : CupertinoColors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  SvgPicture.asset(
                    svgAsset,
                    width: 22,
                    height: 22,
                    excludeFromSemantics: true,
                  ),
                  if (showDot)
                    const Positioned(
                      right: -2,
                      top: -1,
                      child: SizedBox.square(
                        dimension: 7,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Color(0xFFE11D48),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: fg,
                  fontSize: 11.5,
                  height: 1.15,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Multi-segment attendance progress ring matching the Home card aesthetic.
class AttendanceProgressRing extends StatelessWidget {
  const AttendanceProgressRing({
    super.key,
    required this.completed,
    required this.total,
    required this.hasWarning,
    required this.hasAlert,
  });

  final int completed;
  final int total;
  final bool hasWarning;
  final bool hasAlert;

  @override
  Widget build(BuildContext context) {
    final ratio = total <= 0 ? 0.0 : (completed / total).clamp(0.0, 1.0);
    return SizedBox.square(
      dimension: 68,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size.square(68),
            painter: _AttendanceRingPainter(
              progress: ratio,
              hasWarning: hasWarning,
              hasAlert: hasAlert,
            ),
          ),
          Text(
            '$completed',
            style: const TextStyle(
              color: kHomeInk,
              fontSize: 21,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _AttendanceRingPainter extends CustomPainter {
  const _AttendanceRingPainter({
    required this.progress,
    required this.hasWarning,
    required this.hasAlert,
  });

  final double progress;
  final bool hasWarning;
  final bool hasAlert;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 7.5;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = const Color(0xFFE1E7FA)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    // Reserve a small gap at the top-left when alert/warning dots are shown.
    final accentCount = (hasAlert ? 1 : 0) + (hasWarning ? 1 : 0);
    final maxBlueSweep = math.pi * 2 - (accentCount > 0 ? 0.95 : 0.0);
    final blueSweep = progress > 0
        ? math.max(0.14, progress * maxBlueSweep)
        : 0.0;

    if (blueSweep > 0) {
      final bluePaint = Paint()
        ..color = kHomeBlue
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        rect,
        -math.pi / 2 + 0.14,
        blueSweep,
        false,
        bluePaint,
      );
    }

    // Accent status dots near the top-left of the ring (red for alert, gold for warning).
    if (hasAlert) {
      _drawDot(canvas, center, radius, -math.pi * 0.72, const Color(0xFFE11D48));
    }
    if (hasWarning) {
      _drawDot(canvas, center, radius, -math.pi * 0.60, const Color(0xFFF6C915));
    }
  }

  void _drawDot(
    Canvas canvas,
    Offset center,
    double radius,
    double angle,
    Color color,
  ) {
    final pos = Offset(
      center.dx + radius * math.cos(angle),
      center.dy + radius * math.sin(angle),
    );
    canvas.drawCircle(pos, 3.8, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_AttendanceRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.hasWarning != hasWarning ||
      oldDelegate.hasAlert != hasAlert;
}

/// Clean Apple-style circular student avatar badge (uniform silhouette + initials fallback).
class StudentAvatarBadge extends StatelessWidget {
  const StudentAvatarBadge({super.key, required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 44,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: Color(0xFFDBE7FB),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Color(0x0D0C193E),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: ClipOval(
          child: CustomPaint(
            painter: _StudentAvatarPainter(),
            child: Semantics(
              label: 'Student profile $initials',
              excludeSemantics: true,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }
}

class _StudentAvatarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // White shirt shoulders
    final shirt = Path()
      ..moveTo(w * 0.14, h * 1.02)
      ..quadraticBezierTo(w * 0.24, h * 0.72, w * 0.50, h * 0.72)
      ..quadraticBezierTo(w * 0.76, h * 0.72, w * 0.86, h * 1.02)
      ..close();
    canvas.drawPath(shirt, Paint()..color = CupertinoColors.white);

    // Royal blue SMCT collar / necktie accent
    final collar = Path()
      ..moveTo(w * 0.36, h * 0.76)
      ..lineTo(w * 0.50, h * 0.94)
      ..lineTo(w * 0.64, h * 0.76)
      ..lineTo(w * 0.58, h * 1.02)
      ..lineTo(w * 0.42, h * 1.02)
      ..close();
    canvas.drawPath(collar, Paint()..color = const Color(0xFF1C359B));

    // Neck
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * 0.50, h * 0.71),
          width: w * 0.19,
          height: h * 0.22,
        ),
        Radius.circular(w * 0.08),
      ),
      Paint()..color = const Color(0xFFF3C9A8),
    );

    // Hair back
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.40),
        width: w * 0.56,
        height: h * 0.48,
      ),
      Paint()..color = const Color(0xFF2B211E),
    );

    // Face
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.47),
        width: w * 0.42,
        height: h * 0.44,
      ),
      Paint()..color = const Color(0xFFF6D2B5),
    );

    // Hair fringe
    final fringe = Path()
      ..moveTo(w * 0.26, h * 0.44)
      ..quadraticBezierTo(w * 0.30, h * 0.20, w * 0.52, h * 0.20)
      ..quadraticBezierTo(w * 0.74, h * 0.21, w * 0.74, h * 0.44)
      ..quadraticBezierTo(w * 0.62, h * 0.32, w * 0.50, h * 0.36)
      ..quadraticBezierTo(w * 0.38, h * 0.30, w * 0.26, h * 0.44)
      ..close();
    canvas.drawPath(fringe, Paint()..color = const Color(0xFF2B211E));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Featured campus event hero card (intentionally without any Tap ID button).
class FeaturedEventHeroCard extends StatelessWidget {
  const FeaturedEventHeroCard({
    super.key,
    required this.badgeLabel,
    required this.title,
    required this.location,
    required this.timeCaption,
    required this.isLive,
    this.onTap,
  });

  final String badgeLabel;
  final String title;
  final String location;
  final String timeCaption;
  final bool isLive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(26);
    return Semantics(
      button: onTap != null,
      label: '$badgeLabel: $title, $location, $timeCaption',
      child: GestureDetector(
        onTap: onTap,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            shape: RoundedSuperellipseBorder(borderRadius: radius),
            shadows: const [
              BoxShadow(
                color: Color(0x1C0C193E),
                blurRadius: 24,
                spreadRadius: -4,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: ClipRSuperellipse(
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 224),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      'assets/SMCT students-HomeCard.jpg',
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, -0.82),
                      excludeFromSemantics: true,
                    ),
                  ),
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.0, 0.34, 0.68, 1.0],
                          colors: [
                            Color(0x120A1542),
                            Color(0x280A1542),
                            Color(0xBF0A1542),
                            Color(0xEB081138),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: isLive
                                ? kHomeGold
                                : const Color(0xEBFFFFFF),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox.square(
                                  dimension: 7,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: isLive ? kHomeInk : kHomeBlue,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Flexible(
                                  child: Text(
                                    badgeLabel,
                                    style: const TextStyle(
                                      color: kHomeInk,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.15,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 62),
                        Text(
                          title,
                          style: const TextStyle(
                            color: CupertinoColors.white,
                            fontSize: 28,
                            height: 1.12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.7,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          location,
                          style: const TextStyle(
                            color: CupertinoColors.white,
                            fontSize: 15.5,
                            height: 1.25,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.15,
                          ),
                        ),
                        if (timeCaption.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            timeCaption,
                            style: const TextStyle(
                              color: Color(0xDEFFFFFF),
                              fontSize: 14,
                              height: 1.25,
                              letterSpacing: -0.1,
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
