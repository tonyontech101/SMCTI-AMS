import 'package:material_ui/material_ui.dart';

import '../../../backend/models/student.dart';
import '../../../backend/services/app_api.dart';
import '../dashboard/dashboard_screen.dart';
import 'marian_banner.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _studentNoController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _enterPassword = false;
  bool _loading = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _studentNoController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final studentNo = _studentNoController.text.trim();
    final password = _passwordController.text.trim().toUpperCase();
    _passwordController.value = _passwordController.value.copyWith(
      text: password,
      selection: TextSelection.collapsed(offset: password.length),
    );

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final Student? student = await AppApi.instance.loginWithStudentId(
        studentNo: studentNo,
        lastNamePassword: password,
      );

      if (!mounted) return;
      if (student == null) {
        setState(() => _error = 'Student ID not found.');
        return;
      }

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => DashboardScreen(student: student)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _continue() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_enterPassword) {
      _login();
    } else {
      setState(() {
        _enterPassword = true;
        _error = null;
      });
    }
  }

  void _showAccountHelp() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Student account help'),
        content: const Text(
          'Use the student ID issued by the school and your last name in capital letters. '
          'If you have not received a student ID, contact the school registrar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF11214A);
    const blue = Color(0xFF173DD1);
    const muted = Color(0xFF637392);
    const borderColor = Color(0xFFDDE5F8);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: const BorderSide(color: borderColor),
    );
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 30),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Image.asset(
                          'assets/school_seal.png',
                          width: 48,
                          height: 48,
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'St. Mary\u2019s College\nof Tagum, Inc.',
                            style: TextStyle(
                              color: navy,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              height: 1.25,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    const MarianBanner(),
                    const SizedBox(height: 28),
                    const Text(
                      'Welcome, Marian.',
                      style: TextStyle(
                        color: navy,
                        fontSize: 30,
                        letterSpacing: -1.2,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 7),
                    const Text(
                      'Your school life, connected in one place.',
                      style: TextStyle(color: muted, fontSize: 15),
                    ),
                    const SizedBox(height: 32),
                    Text(
                      _enterPassword ? 'Last name password' : 'Student ID',
                      style: const TextStyle(
                        color: navy,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      key: ValueKey(_enterPassword),
                      controller: _enterPassword
                          ? _passwordController
                          : _studentNoController,
                      enabled: !_loading,
                      autofocus: _enterPassword,
                      obscureText: _enterPassword && _obscurePassword,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.done,
                      autofillHints: [
                        _enterPassword
                            ? AutofillHints.password
                            : AutofillHints.username,
                      ],
                      onFieldSubmitted: (_) => _continue(),
                      decoration: InputDecoration(
                        hintText: _enterPassword
                            ? 'Enter your last name'
                            : 'Enter your student ID',
                        hintStyle: const TextStyle(color: muted),
                        filled: true,
                        fillColor: const Color(0xFFF7F9FD),
                        prefixIcon: Icon(
                          _enterPassword ? Icons.lock : Icons.badge,
                          color: blue,
                          size: 20,
                        ),
                        suffixIcon: _enterPassword
                            ? IconButton(
                                tooltip: _obscurePassword
                                    ? 'Show password'
                                    : 'Hide password',
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                              )
                            : null,
                        border: border,
                        enabledBorder: border,
                        focusedBorder: border.copyWith(
                          borderSide: const BorderSide(color: blue, width: 1.5),
                        ),
                      ),
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? (_enterPassword
                                ? 'Enter your last name.'
                                : 'Enter your student ID.')
                          : null,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _enterPassword
                          ? 'Use your last name in capital letters.'
                          : 'Use the student ID issued by your school.',
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    const SizedBox(height: 22),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: blue,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(57),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: _loading ? null : _continue,
                      child: _loading
                          ? const SizedBox.square(
                              dimension: 19,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _enterPassword
                                  ? 'Sign in'
                                  : 'Continue with student ID',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _enterPassword
                          ? 'Signing in with ${_studentNoController.text.trim()}'
                          : 'Sign in with your school-issued student account.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                    TextButton(
                      onPressed: _loading
                          ? null
                          : (_enterPassword
                                ? () => setState(() {
                                    _enterPassword = false;
                                    _passwordController.clear();
                                    _error = null;
                                  })
                                : _showAccountHelp),
                      child: Text(
                        _enterPassword
                            ? 'Change student ID'
                            : 'New student? Get account help',
                        style: const TextStyle(
                          color: blue,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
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
