import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' show Material;

import '../../../backend/models/student.dart';
import '../../../backend/services/app_api.dart';
import '../../../backend/services/student_portal_api.dart';
import '../dashboard/dashboard_screen.dart';

const _bg = Color(0xFFF4F6FC);
const _blue = Color(0xFF0115FA);
const _ink = Color(0xFF141416);
const _secondary = Color(0xFF646C80);
const _placeholder = Color(0xFF8E93A2);
const _separator = Color(0xFFE7EAF2);
const _cardRadius = BorderRadius.all(Radius.circular(24));

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.api});

  final StudentPortalApi? api;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _studentNoController = TextEditingController();
  final _passwordController = TextEditingController();
  final _studentNoFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _keepSignedIn = true;
  bool _obscurePassword = true;
  bool _loading = false;
  String? _error;

  StudentPortalApi get _api => widget.api ?? AppApi.instance;

  @override
  void dispose() {
    _studentNoController.dispose();
    _passwordController.dispose();
    _studentNoFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_loading) return;
    final studentNo = _studentNoController.text.trim();
    final password = _passwordController.text.trim().toUpperCase();

    if (studentNo.isEmpty) {
      setState(() => _error = 'Enter your School ID.');
      _studentNoFocus.requestFocus();
      return;
    }
    if (password.isEmpty) {
      setState(() => _error = 'Enter your password.');
      _passwordFocus.requestFocus();
      return;
    }

    _passwordController.value = _passwordController.value.copyWith(
      text: password,
      selection: TextSelection.collapsed(offset: password.length),
    );
    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final Student? student = await _api.loginWithStudentId(
        studentNo: studentNo,
        lastNamePassword: password,
      );

      if (!mounted) return;
      if (student == null) {
        setState(() => _error = 'School ID not found.');
        return;
      }

      Navigator.of(context).pushReplacement(
        CupertinoPageRoute<void>(
          builder: (_) => DashboardScreen(student: student),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showInfoDialog({required String title, required String message}) {
    showCupertinoDialog<void>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text(title),
        content: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(message),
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
    final compact = MediaQuery.sizeOf(context).height < 740;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: CupertinoColors.transparent,
        systemNavigationBarColor: _bg,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: Material(
          color: _bg,
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, viewport) {
                return SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: 460,
                        minHeight: viewport.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            16,
                            compact ? 24 : 44,
                            16,
                            12,
                          ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Center(
                                  child: Image.asset(
                                    'assets/school_seal.png',
                                    width: compact ? 92 : 108,
                                    height: compact ? 92 : 108,
                                    semanticLabel:
                                        'St. Mary’s College of Tagum seal',
                                  ),
                                ),
                                SizedBox(height: compact ? 16 : 22),
                                Semantics(
                                  header: true,
                                  child: const Text(
                                    'Welcome back',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: _ink,
                                      fontSize: 32,
                                      height: 1.15,
                                      letterSpacing: -0.8,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Sign in with your school account',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: _secondary,
                                    fontSize: 16,
                                    height: 1.35,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                SizedBox(height: compact ? 24 : 34),
                                AutofillGroup(
                                  child: _GroupedCredentialsCard(
                                    studentNoController: _studentNoController,
                                    passwordController: _passwordController,
                                    studentNoFocus: _studentNoFocus,
                                    passwordFocus: _passwordFocus,
                                    obscurePassword: _obscurePassword,
                                    keepSignedIn: _keepSignedIn,
                                    enabled: !_loading,
                                    onToggleObscure: () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                                    onToggleKeepSignedIn: (value) {
                                      HapticFeedback.selectionClick();
                                      setState(() => _keepSignedIn = value);
                                    },
                                    onChanged: _error == null
                                        ? null
                                        : () => setState(() => _error = null),
                                    onSubmit: _login,
                                  ),
                                ),
                                if (_error != null)
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      12,
                                      10,
                                      12,
                                      0,
                                    ),
                                    child: Semantics(
                                      liveRegion: true,
                                      child: Text(
                                        _error!,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: CupertinoColors.systemRed,
                                          fontSize: 13.5,
                                          height: 1.3,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 20),
                                CupertinoButton(
                                  color: _blue,
                                  disabledColor: _blue.withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(999),
                                  minimumSize: const Size.fromHeight(54),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 16,
                                  ),
                                  onPressed: _loading ? null : _login,
                                  child: _loading
                                      ? const CupertinoActivityIndicator(
                                          color: CupertinoColors.white,
                                        )
                                      : const Text(
                                          'Sign in',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: CupertinoColors.white,
                                            fontSize: 17,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: -0.2,
                                          ),
                                        ),
                                ),
                                const SizedBox(height: 8),
                                Center(
                                  child: CupertinoButton(
                                    minimumSize: const Size(44, 44),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    onPressed: _loading
                                        ? null
                                        : () => _showInfoDialog(
                                            title: 'Password help',
                                            message:
                                                'Use your school-issued ID and your last name in capital letters. If you still cannot sign in, contact campus ICT or the registrar.',
                                          ),
                                    child: const Text(
                                      'Forgot password?',
                                      style: TextStyle(
                                        color: _blue,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(height: compact ? 18 : 28),
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: 52,
                                  runSpacing: 16,
                                  children: [
                                    _QuickSignInButton(
                                      label: 'School ID',
                                      glyph: _QuickSignInGlyph.contactless,
                                      enabled: !_loading,
                                      onPressed: () => _showInfoDialog(
                                        title: 'Tap School ID',
                                        message:
                                            'Contactless school ID sign-in is not yet enabled on this device. Enter your School ID and password above to sign in.',
                                      ),
                                    ),
                                    _QuickSignInButton(
                                      label: 'Face ID',
                                      glyph: _QuickSignInGlyph.faceId,
                                      enabled: !_loading,
                                      onPressed: () => _showInfoDialog(
                                        title: 'Face ID',
                                        message:
                                            'Biometric sign-in is not yet set up on this device. Sign in with your School ID and password above.',
                                      ),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                SizedBox(height: compact ? 16 : 24),
                                Center(
                                  child: CupertinoButton(
                                    minimumSize: const Size(44, 44),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    onPressed: _loading
                                        ? null
                                        : () => _showInfoDialog(
                                            title: 'Campus ICT Support',
                                            message:
                                                'Sign in with the School ID issued by St. Mary’s College of Tagum and your last name in capital letters. For account issues, visit the campus ICT office.',
                                          ),
                                    child: const Text(
                                      'Need help? Contact campus ICT',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: _secondary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        letterSpacing: -0.15,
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
                },
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupedCredentialsCard extends StatelessWidget {
  const _GroupedCredentialsCard({
    required this.studentNoController,
    required this.passwordController,
    required this.studentNoFocus,
    required this.passwordFocus,
    required this.obscurePassword,
    required this.keepSignedIn,
    required this.enabled,
    required this.onToggleObscure,
    required this.onToggleKeepSignedIn,
    required this.onChanged,
    required this.onSubmit,
  });

  final TextEditingController studentNoController;
  final TextEditingController passwordController;
  final FocusNode studentNoFocus;
  final FocusNode passwordFocus;
  final bool obscurePassword;
  final bool keepSignedIn;
  final bool enabled;
  final VoidCallback onToggleObscure;
  final ValueChanged<bool> onToggleKeepSignedIn;
  final VoidCallback? onChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final labelWidth = (104 * textScale.clamp(1.0, 1.35)).toDouble();

    return DecoratedBox(
      decoration: const ShapeDecoration(
        color: CupertinoColors.white,
        shape: RoundedSuperellipseBorder(borderRadius: _cardRadius),
        shadows: [
          BoxShadow(
            color: Color(0x0A0C193E),
            blurRadius: 20,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRSuperellipse(
        borderRadius: _cardRadius,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _FormInputRow(
              label: 'School ID',
              labelWidth: labelWidth,
              focusNode: studentNoFocus,
              child: CupertinoTextField.borderless(
                key: const Key('school-id-field'),
                controller: studentNoController,
                focusNode: studentNoFocus,
                enabled: enabled,
                placeholder: '2023-01542',
                placeholderStyle: const TextStyle(
                  color: _placeholder,
                  fontSize: 16,
                  letterSpacing: -0.2,
                ),
                style: const TextStyle(
                  color: _ink,
                  fontSize: 16,
                  letterSpacing: -0.2,
                ),
                cursorColor: _blue,
                autocorrect: false,
                enableSuggestions: false,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.username],
                padding: const EdgeInsets.symmetric(vertical: 16),
                onChanged: (_) => onChanged?.call(),
                onSubmitted: (_) => passwordFocus.requestFocus(),
              ),
            ),
            const _InsetHairline(),
            _FormInputRow(
              label: 'Password',
              labelWidth: labelWidth,
              focusNode: passwordFocus,
              trailing: CupertinoButton(
                key: const Key('toggle-password-visibility'),
                minimumSize: const Size(44, 44),
                padding: EdgeInsets.zero,
                onPressed: enabled ? onToggleObscure : null,
                child: Semantics(
                  label: obscurePassword ? 'Show password' : 'Hide password',
                  child: Icon(
                    obscurePassword
                        ? CupertinoIcons.eye
                        : CupertinoIcons.eye_slash,
                    color: _secondary,
                    size: 21,
                  ),
                ),
              ),
              child: CupertinoTextField.borderless(
                key: const Key('password-field'),
                controller: passwordController,
                focusNode: passwordFocus,
                enabled: enabled,
                obscureText: obscurePassword,
                placeholder: 'Required',
                placeholderStyle: const TextStyle(
                  color: _placeholder,
                  fontSize: 16,
                  letterSpacing: -0.2,
                ),
                style: const TextStyle(
                  color: _ink,
                  fontSize: 16,
                  letterSpacing: -0.2,
                ),
                cursorColor: _blue,
                autocorrect: false,
                enableSuggestions: false,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                padding: const EdgeInsets.symmetric(vertical: 16),
                onChanged: (_) => onChanged?.call(),
                onSubmitted: (_) => onSubmit(),
              ),
            ),
            const _InsetHairline(),
            MergeSemantics(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: enabled
                    ? () => onToggleKeepSignedIn(!keepSignedIn)
                    : null,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 14, 10),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Keep me signed in',
                          style: TextStyle(
                            color: _ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      CupertinoSwitch(
                        key: const Key('keep-signed-in-switch'),
                        value: keepSignedIn,
                        activeTrackColor: _blue,
                        onChanged: enabled ? onToggleKeepSignedIn : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormInputRow extends StatelessWidget {
  const _FormInputRow({
    required this.label,
    required this.labelWidth,
    required this.focusNode,
    required this.child,
    this.trailing,
  });

  final String label;
  final double labelWidth;
  final FocusNode focusNode;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final stacked = MediaQuery.textScalerOf(context).scale(16) >= 24;
    const labelStyle = TextStyle(
      color: _ink,
      fontSize: 16,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.2,
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: focusNode.requestFocus,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            stacked ? 12 : 0,
            trailing == null ? 18 : 6,
            stacked ? 4 : 0,
          ),
          child: stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(label, style: labelStyle),
                    Row(children: [Expanded(child: child), ?trailing]),
                  ],
                )
              : Row(
                  children: [
                    SizedBox(
                      width: labelWidth,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Text(label, style: labelStyle),
                      ),
                    ),
                    Expanded(child: child),
                    ?trailing,
                  ],
                ),
        ),
      ),
    );
  }
}

class _InsetHairline extends StatelessWidget {
  const _InsetHairline();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 18),
      child: SizedBox(
        height: 0.75,
        width: double.infinity,
        child: ColoredBox(color: _separator),
      ),
    );
  }
}

enum _QuickSignInGlyph { contactless, faceId }

class _QuickSignInButton extends StatelessWidget {
  const _QuickSignInButton({
    required this.label,
    required this.glyph,
    required this.enabled,
    required this.onPressed,
  });

  final String label;
  final _QuickSignInGlyph glyph;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      minimumSize: const Size(64, 88),
      padding: EdgeInsets.zero,
      onPressed: enabled ? onPressed : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              color: CupertinoColors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x0D0C193E),
                  blurRadius: 16,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: SizedBox.square(
              dimension: 62,
              child: Center(
                child: CustomPaint(
                  size: const Size.square(26),
                  painter: _QuickSignInGlyphPainter(glyph),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: const TextStyle(
              color: _ink,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.15,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickSignInGlyphPainter extends CustomPainter {
  const _QuickSignInGlyphPainter(this.glyph);

  final _QuickSignInGlyph glyph;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    final stroke = Paint()
      ..color = _blue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.3 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (glyph == _QuickSignInGlyph.contactless) {
      final center = Offset(3.4 * s, 12 * s);
      const sweep = 1.22;
      const start = -sweep / 2;
      stroke.strokeWidth = 2.6 * s;
      for (final radius in [5.4, 10.1, 14.8]) {
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius * s),
          start,
          sweep,
          false,
          stroke,
        );
      }
      return;
    }

    // Face ID glyph: four rounded corner brackets + circular face, eyes, smile.
    stroke.strokeWidth = 2.1 * s;
    const min = 3.2;
    const max = 20.8;
    const arm = 4.2;
    const r = 2.2;
    final brackets = Path()
      // Top-left
      ..moveTo(min * s, (min + arm) * s)
      ..lineTo(min * s, (min + r) * s)
      ..quadraticBezierTo(min * s, min * s, (min + r) * s, min * s)
      ..lineTo((min + arm) * s, min * s)
      // Top-right
      ..moveTo((max - arm) * s, min * s)
      ..lineTo((max - r) * s, min * s)
      ..quadraticBezierTo(max * s, min * s, max * s, (min + r) * s)
      ..lineTo(max * s, (min + arm) * s)
      // Bottom-right
      ..moveTo(max * s, (max - arm) * s)
      ..lineTo(max * s, (max - r) * s)
      ..quadraticBezierTo(max * s, max * s, (max - r) * s, max * s)
      ..lineTo((max - arm) * s, max * s)
      // Bottom-left
      ..moveTo((min + arm) * s, max * s)
      ..lineTo((min + r) * s, max * s)
      ..quadraticBezierTo(min * s, max * s, min * s, (max - r) * s)
      ..lineTo(min * s, (max - arm) * s);
    canvas.drawPath(brackets, stroke);

    canvas.drawCircle(Offset(12 * s, 12 * s), 5.6 * s, stroke..strokeWidth = 1.9 * s);

    final fill = Paint()..color = _blue;
    canvas.drawCircle(Offset(10.1 * s, 11.1 * s), 1.05 * s, fill);
    canvas.drawCircle(Offset(13.9 * s, 11.1 * s), 1.05 * s, fill);

    canvas.drawArc(
      Rect.fromCircle(center: Offset(12 * s, 11.8 * s), radius: 2.8 * s),
      math.pi * 0.18,
      math.pi * 0.64,
      false,
      stroke..strokeWidth = 1.65 * s,
    );
  }

  @override
  bool shouldRepaint(_QuickSignInGlyphPainter oldDelegate) =>
      oldDelegate.glyph != glyph;
}
