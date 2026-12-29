import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart' show Material;

import '../../../backend/services/student_portal_api.dart';
import '../login/login_screen.dart';
import '../splash/mrn_mark.dart';

const _blue = Color(0xff0115fa);

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key, this.api});

  final StudentPortalApi? api;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: CupertinoColors.transparent,
        systemNavigationBarColor: CupertinoColors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Material(
        color: CupertinoColors.white,
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.only(bottom: 16),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Expanded(
                    child: SingleChildScrollView(child: _Introduction()),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: CupertinoButton(
                      color: _blue,
                      borderRadius: BorderRadius.circular(999),
                      minimumSize: const Size.fromHeight(54),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      onPressed: () => Navigator.of(context).pushReplacement(
                        CupertinoPageRoute<void>(
                          builder: (_) => LoginScreen(api: api),
                        ),
                      ),
                      child: const Text(
                        'Get started',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: CupertinoColors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 17,
                          letterSpacing: -0.2,
                        ),
                      ),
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

class _Introduction extends StatelessWidget {
  const _Introduction();

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    return LayoutBuilder(
      builder: (context, bounds) {
        final width = bounds.maxWidth;
        final photoHeight = (height * (height < 740 ? .59 : .62)).clamp(
          width * 1.03,
          width * 560 / 390,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              alignment: Alignment.topCenter,
              children: [
                SizedBox(
                  width: width,
                  height: photoHeight,
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (rect) => const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [.82, 1],
                      colors: [
                        CupertinoColors.white,
                        CupertinoColors.transparent,
                      ],
                    ).createShader(rect),
                    child: Image.asset(
                      'assets/Marian Student.jpg',
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(minHeight: photoHeight),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16, width * .72, 16, 28),
                      child: const _CheckInPreview(),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Semantics(
                header: true,
                child: Text(
                  'Every campus\nevent in one tap',
                  style: TextStyle(
                    color: const Color(0xff141416),
                    fontSize: math.min(37, width * .095),
                    height: 1.12,
                    letterSpacing: -0.9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Text(
                'Tap your school ID to check in. Your activity card and reminders keep up on their own.',
                style: TextStyle(
                  color: Color(0xff505771),
                  fontSize: 17,
                  height: 1.44,
                  letterSpacing: -0.2,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CheckInPreview extends StatelessWidget {
  const _CheckInPreview();

  @override
  Widget build(BuildContext context) {
    final cardRadius = BorderRadius.circular(24);
    return Semantics(
      label: "Example notification: You're checked in, Foundation Day, 7:42 AM",
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: RoundedSuperellipseBorder(borderRadius: cardRadius),
          shadows: const [
            BoxShadow(
              color: Color(0x1A0C193E),
              blurRadius: 24,
              spreadRadius: -2,
              offset: Offset(0, 10),
            ),
            BoxShadow(
              color: Color(0x0D0C193E),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: ClipRSuperellipse(
          borderRadius: cardRadius,
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: const Color(0xDDF4F5F8),
                shape: RoundedSuperellipseBorder(
                  borderRadius: cardRadius,
                  side: const BorderSide(color: Color(0xCCFFFFFF)),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 18, 14),
                child: Row(
                  children: [
                    DecoratedBox(
                      decoration: ShapeDecoration(
                        color: _blue,
                        shape: RoundedSuperellipseBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Center(
                          child: CustomPaint(
                            size: const Size(28, 13.5),
                            painter: MrnMarkPainter(
                              const AlwaysStoppedAnimation(1.0),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            "You're checked in",
                            style: TextStyle(
                              color: Color(0xff141416),
                              fontSize: 16,
                              height: 1.2,
                              letterSpacing: -0.3,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Foundation Day, 7:42 AM',
                            style: TextStyle(
                              color: Color(0xff4a4f61),
                              fontSize: 15,
                              height: 1.25,
                              letterSpacing: -0.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    SvgPicture.asset(
                      'assets/icons/ui_check_circle_fill.svg',
                      width: 26,
                      height: 26,
                      excludeFromSemantics: true,
                    ),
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
