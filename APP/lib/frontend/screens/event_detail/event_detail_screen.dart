import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart' show Material;

import '../dashboard/home_widgets.dart';

/// Event details opened from an event card on Home or Events.
// ponytail: static dummy content until events carry tap windows, attire and
// organizer; Register, reminder and share have no function yet.
class EventDetailScreen extends StatelessWidget {
  const EventDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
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
                  _Hero(topInset: insets.top),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 14, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _TapCard(),
                        SizedBox(height: 12),
                        _DetailsCard(),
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
                      color: kHomeBlue,
                      borderRadius: BorderRadius.circular(999),
                      minimumSize: const Size.fromHeight(54),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      onPressed: () {},
                      child: const Text(
                        'Register',
                        style: TextStyle(
                          color: CupertinoColors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  CupertinoButton(
                    minimumSize: const Size(54, 54),
                    padding: EdgeInsets.zero,
                    onPressed: () {},
                    child: Semantics(
                      label: 'Set reminder',
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          color: Color(0xFFE7EBFE),
                          shape: BoxShape.circle,
                        ),
                        child: SizedBox.square(
                          dimension: 54,
                          child: Center(
                            child: SvgPicture.asset(
                              'assets/icons/detail_reminder_bell.svg',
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
  const _Hero({required this.topInset});

  final double topInset;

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
                      iconAsset: 'assets/icons/ui_share.svg',
                      label: 'Share',
                      onPressed: () {},
                    ),
                  ],
                ),
                const SizedBox(height: 150),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _Chip(
                            iconAsset: 'assets/icons/ui_alert_circle_fill.svg',
                            background: Color(0xF5FDE8E8),
                            foreground: kHomeAlertRed,
                            label: 'Required',
                          ),
                          _Chip(
                            iconAsset: 'assets/icons/ui_flag_fill.svg',
                            background: Color(0xF5EEF2FF),
                            foreground: kHomeBlue,
                            label: 'Institutional',
                          ),
                        ],
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Foundation Day 2026\nGrand Opening',
                        style: TextStyle(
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
    required this.iconAsset,
    required this.label,
    required this.onPressed,
  });

  final String iconAsset;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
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
  const _TapCard();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: _cardDecoration,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _TapWindow(
                iconAsset: 'assets/icons/detail_tap_in.svg',
                label: 'Tap in',
                time: '7:30 AM',
                caption: 'Late after 8:00',
              ),
            ),
            Padding(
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
                time: '11:30 AM',
                caption: 'Closes at 12:00',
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
          const SizedBox(height: 3),
          Text(
            caption,
            style: const TextStyle(color: kHomeSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard();

  static const _rows = [
    ('assets/icons/event_calendar.svg', 'Saturday, 12 December', 'Date'),
    ('assets/icons/detail_location.svg', 'SMCT Gymnasium, Gate 2', 'Venue'),
    ('assets/icons/detail_attire.svg', 'Official SMCT uniform', 'What to wear'),
    (
      'assets/icons/detail_organizer.svg',
      'Office of Student Affairs',
      'Organizer',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: _cardDecoration,
      child: Column(
        children: [
          for (var i = 0; i < _rows.length; i++) ...[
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
                    _rows[i].$1,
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
                          _rows[i].$2,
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
                          _rows[i].$3,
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
