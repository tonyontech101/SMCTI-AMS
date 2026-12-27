import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

const _ink = Color(0xFF112149);
const _blue = Color(0xFF163EF5);
const _muted = Color(0xFF607092);

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, bounds) {
              if (bounds.maxWidth <= 0 || bounds.maxHeight <= 0) {
                return const SizedBox.shrink();
              }
              // Scale the portrait composition as a unit. Short windows scroll.
              final scale = math.min(
                bounds.maxWidth / 258,
                (bounds.maxHeight / 510).clamp(1.0, 1.8),
              );
              return Column(
                children: [
                  ColoredBox(
                    color: const Color(0xFF168EFF),
                    child: SizedBox(width: double.infinity, height: 2 * scale),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      child: SizedBox(
                        width: double.infinity,
                        child: Column(
                          children: [
                            SizedBox(height: 18 * scale),
                            Text(
                              'SMCT  /  STUDENT PORTAL',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _blue,
                                fontSize: 7.5 * scale,
                                height: 1.3,
                                letterSpacing: 1.25 * scale,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 72 * scale),
                            _SchoolSeal(size: 167 * scale),
                            SizedBox(height: 25 * scale),
                            Text(
                              'Your campus.\nCloser than ever.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _ink,
                                fontSize: 21 * scale,
                                fontWeight: FontWeight.w700,
                                height: 1.32,
                                letterSpacing: -.85 * scale,
                              ),
                            ),
                            SizedBox(height: 13 * scale),
                            Text(
                              'Getting your student space ready',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _muted,
                                fontSize: 9.2 * scale,
                                height: 1.3,
                              ),
                            ),
                            SizedBox(height: 14 * scale),
                            Semantics(
                              label: 'Loading student portal',
                              child: Container(
                                width: 63 * scale,
                                height: 2.6 * scale,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEDF1FF),
                                  borderRadius: BorderRadius.circular(
                                    3 * scale,
                                  ),
                                ),
                                alignment: Alignment.centerLeft,
                                child: FractionallySizedBox(
                                  widthFactor: .36,
                                  heightFactor: 1,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: _blue,
                                      borderRadius: BorderRadius.circular(
                                        3 * scale,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: 27 * scale),
                            Text(
                              'St. Mary\u2019s College of Tagum, Inc.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _muted,
                                fontSize: 7.7 * scale,
                                height: 1.3,
                              ),
                            ),
                            SizedBox(height: 12 * scale),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SchoolSeal extends StatelessWidget {
  const _SchoolSeal({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final dot = size * .048;
    return SizedBox(
      width: size,
      height: size + dot / 2,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                width: size / 330,
                color: const Color(0xFFDCE5FC),
              ),
            ),
            child: Container(
              width: size * .86,
              height: size * .86,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  width: size / 330,
                  color: const Color(0xFFEDF1FF),
                ),
              ),
              child: Image.asset(
                'assets/school_seal.png',
                width: size * .64,
                semanticLabel: 'Official school seal',
              ),
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: Container(
              width: dot,
              height: dot,
              decoration: const BoxDecoration(
                color: Color(0xFFF0B525),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
