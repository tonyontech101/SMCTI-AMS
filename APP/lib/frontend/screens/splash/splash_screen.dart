import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'mrn_mark.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final _intro =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 3900),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) widget.onFinished();
      });
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_intro.isCompleted || MediaQuery.sizeOf(context).isEmpty) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1;
    } else if (!_started) {
      _started = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_intro.isCompleted && !_intro.isAnimating) {
          _intro.forward();
        }
      });
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
      ),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xff1b2cff), Color(0xff0115fa), Color(0xff030fab)],
            stops: [0, .49, 1],
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, bounds) {
                final unit = math.min(
                  2.2,
                  math.min(bounds.maxWidth / 212, bounds.maxHeight / 300),
                );
                return Column(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          12 * unit,
                          40 * unit,
                          12 * unit,
                          0,
                        ),
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 92 * unit,
                                  height: 92 * unit * 780 / 1610,
                                  child: CustomPaint(
                                    painter: MrnMarkPainter(_intro),
                                  ),
                                ),
                                SizedBox(height: 14 * unit),
                                FadeTransition(
                                  opacity: _intro.drive(
                                    CurveTween(
                                      curve: const Interval(
                                        .49,
                                        .66,
                                        curve: Curves.easeOut,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    'MRN Event Tracker',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 17 * unit,
                                      height: 1.14,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -.22 * unit,
                                    ),
                                  ),
                                ),
                                SizedBox(height: 3 * unit),
                                FadeTransition(
                                  opacity: _intro.drive(
                                    CurveTween(
                                      curve: const Interval(
                                        .63,
                                        .79,
                                        curve: Curves.easeOut,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    'Your campus events, one tap away',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10 * unit,
                                      height: 1.25,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        12 * unit,
                        0,
                        12 * unit,
                        2 * unit,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset(
                              'assets/school_seal.png',
                              width: 20 * unit,
                              height: 20 * unit,
                              excludeFromSemantics: true,
                            ),
                            SizedBox(width: 7 * unit),
                            Text(
                              'St. Mary’s College of Tagum',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                                fontSize: 9 * unit,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
