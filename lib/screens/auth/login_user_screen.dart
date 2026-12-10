import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/app_transitions.dart';
import '../../config/theme.dart';
import '../../services/api_service.dart';
import '../../services/realtime_service.dart';
import '../../widgets/auth_shell.dart';
import '../user/main_screen.dart';
import 'register_user_screen.dart';

class LoginUserScreen extends StatefulWidget {
  /// Bila true (dibuka dari checkout), layar akan menutup diri setelah login
  /// berhasil alih-alih membuka Beranda baru.
  final bool kembaliSetelahLogin;

  const LoginUserScreen({super.key, this.kembaliSetelahLogin = false});

  @override
  State<LoginUserScreen> createState() => _LoginUserScreenState();
}

class _LoginUserScreenState extends State<LoginUserScreen> {
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  bool _loading = false;
  bool _lihatPassword = false;

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final username = _userCtrl.text.trim();
    final password = _passCtrl.text;

    if (username.isEmpty || password.isEmpty) {
      _pesan('Username and password are required.', isError: true);
      return;
    }

    setState(() => _loading = true);
    final hasil = await ApiService.login(username, password);

    if (!mounted) return;

    if (!hasil.ok) {
      setState(() => _loading = false);
      _pesan(hasil.message, isError: true);
      return;
    }

    final data = hasil.data ?? const <String, dynamic>{};
    final user = data['user'];
    final String role = user is Map
        ? (user['role'] ?? '').toString().toLowerCase()
        : '';

    if (role != 'pembeli') {
      setState(() => _loading = false);
      _pesan(
        'This is not a customer account. Please use Staff Login.',
        isError: true,
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', data['token']?.toString() ?? '');
    await prefs.setString('role', role);
    await prefs.setString(
      'username',
      user is Map ? (user['username']?.toString() ?? username) : username,
    );
    final rawId = user is Map ? user['id'] : null;
    if (rawId is num) await prefs.setInt('userId', rawId.toInt());

    RealtimeService.instance.connect();

    if (!mounted) return;
    setState(() => _loading = false);

    if (widget.kembaliSetelahLogin) {
      Navigator.pop(context, true);
    } else {
      Navigator.pushReplacement(
        context,
        FadePageRoute(page: const MainScreen(initialIndex: 0)),
      );
    }
  }

  Future<void> _bukaDaftar() async {
    final hasil = await Navigator.push<String>(
      context,
      FadePageRoute(page: const RegisterUserScreen()),
    );

    if (hasil != null && hasil.isNotEmpty && mounted) {
      _userCtrl.text = hasil;
      _pesan('Account created successfully. Please log in.');
    }
  }

  void _pesan(String teks, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(teks),
          backgroundColor: isError ? AppColors.danger : AppColors.primaryDark,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      icon: Icons.person_rounded,
      title: 'Welcome Back',
      subtitle: 'Masuk untuk mulai berbelanja kebutuhan pokokmu.',
      child: Column(
        children: [
          TextField(
            controller: _userCtrl,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Username',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _passCtrl,
            obscureText: !_lihatPassword,
            autocorrect: false,
            enableSuggestions: false,
            onSubmitted: (_) => _login(),
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                tooltip: _lihatPassword ? 'Hide password' : 'Show password',
                onPressed: () =>
                    setState(() => _lihatPassword = !_lihatPassword),
                icon: Icon(
                  _lihatPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          AuthButton(label: 'Login', loading: _loading, onPressed: _login),
          const SizedBox(height: AppSpacing.md),
          AuthLinkRow(
            question: "Don't have an account?",
            actionLabel: 'Sign Up',
            onTap: _bukaDaftar,
          ),
        ],
      ),
    );
  }
}
