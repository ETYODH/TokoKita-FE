import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../services/api_service.dart';
import '../../widgets/auth_shell.dart';

class RegisterUserScreen extends StatefulWidget {
  const RegisterUserScreen({super.key});

  @override
  State<RegisterUserScreen> createState() => _RegisterUserScreenState();
}

class _RegisterUserScreenState extends State<RegisterUserScreen> {
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _loading = false;
  bool _lihatPassword = false;

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final username = _userCtrl.text.trim();
    final password = _passCtrl.text;
    final konfirmasi = _confirmCtrl.text;

    if (username.isEmpty || password.isEmpty || konfirmasi.isEmpty) {
      _pesan('All fields are required.', isError: true);
      return;
    }

    if (password.length < 6) {
      _pesan('Password must be at least 6 characters.', isError: true);
      return;
    }

    if (password != konfirmasi) {
      _pesan('Passwords do not match.', isError: true);
      return;
    }

    setState(() => _loading = true);

    final hasil = await ApiService.registerStaff(
      username: username,
      password: password,
      role: 'pembeli',
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (hasil.ok) {
      Navigator.pop(context, username);
    } else {
      _pesan(hasil.message, isError: true);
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
      icon: Icons.person_add_alt_1_rounded,
      title: 'Create Customer Account',
      subtitle: 'Daftar gratis dan mulai belanja lebih mudah.',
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
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Password',
              hintText: 'At least 6 characters',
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
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _confirmCtrl,
            obscureText: !_lihatPassword,
            autocorrect: false,
            enableSuggestions: false,
            onSubmitted: (_) => _register(),
            decoration: const InputDecoration(
              labelText: 'Confirm Password',
              prefixIcon: Icon(Icons.lock_reset_rounded),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          AuthButton(label: 'Sign Up', loading: _loading, onPressed: _register),
          const SizedBox(height: AppSpacing.md),
          AuthLinkRow(
            question: 'Already have an account?',
            actionLabel: 'Sign In',
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
