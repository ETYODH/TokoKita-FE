import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../services/api_service.dart';
import '../../widgets/form_widgets.dart';

class TambahAkunScreen extends StatefulWidget {
  const TambahAkunScreen({super.key});

  @override
  State<TambahAkunScreen> createState() => _TambahAkunScreenState();
}

class _TambahAkunScreenState extends State<TambahAkunScreen> {
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  String _role = 'kasir';
  bool _lihatPassword = false;
  bool _loading = false;

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final username = _userCtrl.text.trim();
    final password = _passCtrl.text;

    if (username.isEmpty || password.isEmpty) {
      _pesan('Username and password are required.', isError: true);
      return;
    }

    if (password.length < 6) {
      _pesan('Password must be at least 6 characters.', isError: true);
      return;
    }

    setState(() => _loading = true);

    final hasil = await ApiService.registerStaff(
      username: username,
      password: password,
      role: _role,
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (hasil.ok) {
      _pesan(
        '${_role == 'admin' ? 'Admin' : 'Cashier'} account created successfully!',
      );
      Navigator.pop(context, true);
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
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Add Staff Account'),
      ),
      bottomNavigationBar: FormSaveBar(
        label: 'Save Account',
        loading: _loading,
        onPressed: _simpan,
        icon: Icons.person_add_alt_1_rounded,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xs,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const FormSectionLabel('Staff Account'),
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.cardBorder,
                boxShadow: AppShadows.soft,
              ),
              child: Column(
                children: [
                  TextField(
                    controller: _userCtrl,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    decoration: const InputDecoration(
                      labelText: 'Username *',
                      hintText: 'Example: cashier2',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _passCtrl,
                    obscureText: !_lihatPassword,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(
                      labelText: 'Password *',
                      hintText: 'At least 6 characters',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        tooltip: _lihatPassword
                            ? 'Hide password'
                            : 'Show password',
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
                  const SizedBox(height: AppSpacing.lg),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Role (Position)',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: _PilihanRole(
                          icon: Icons.point_of_sale_rounded,
                          label: 'Cashier',
                          caption: 'Transactions & products',
                          selected: _role == 'kasir',
                          onTap: () => setState(() => _role = 'kasir'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _PilihanRole(
                          icon: Icons.admin_panel_settings_rounded,
                          label: 'Admin',
                          caption: 'Reports & accounts',
                          selected: _role == 'admin',
                          onTap: () => setState(() => _role = 'admin'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const FormTips(
              icon: Icons.shield_outlined,
              text:
                  'Cashier accounts can manage products and view transactions. '
                  'Admin accounts get access to reports and staff account creation. '
                  'Share the password only with the relevant staff.',
            ),
          ],
        ),
      ),
    );
  }
}

class _PilihanRole extends StatelessWidget {
  final IconData icon;
  final String label;
  final String caption;
  final bool selected;
  final VoidCallback onTap;

  const _PilihanRole({
    required this.icon,
    required this.label,
    required this.caption,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primarySoft : AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: selected
                        ? AppColors.primaryDark
                        : AppColors.textSecondary,
                  ),
                  const Spacer(),
                  Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 18,
                    color: selected ? AppColors.primary : AppColors.textMuted,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? AppColors.primaryDark
                      : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
