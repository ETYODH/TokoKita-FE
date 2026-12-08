import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/app_transitions.dart';
import '../../config/theme.dart';
import '../../services/api_service.dart';
import '../../widgets/empty_state.dart';
import 'tambah_akun_screen.dart';

class DaftarAkunScreen extends StatefulWidget {
  const DaftarAkunScreen({super.key});

  @override
  State<DaftarAkunScreen> createState() => _DaftarAkunScreenState();
}

class _DaftarAkunScreenState extends State<DaftarAkunScreen> {
  List<dynamic> _users = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  Future<void> _fetchUsers() async {
    setState(() => _loading = true);

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';
    final data = await ApiService.getAllUsers(token);

    if (!mounted) return;
    setState(() {
      // Hanya tampilkan akun staff (admin & kasir).
      _users = data.where((user) {
        if (user is! Map) return false;
        final role = (user['role'] ?? '').toString().toLowerCase();
        return role == 'admin' || role == 'kasir';
      }).toList();
      _loading = false;
    });
  }

  Future<void> _bukaTambah() async {
    await Navigator.push(
      context,
      SharedAxisPageRoute(page: TambahAkunScreen()),
    );
    if (!mounted) return;
    _fetchUsers();
  }

  int _jumlahRole(String role) => _users.where((u) {
    return u is Map && (u['role'] ?? '').toString().toLowerCase() == role;
  }).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Manage Staff Accounts'),
        actions: [
          IconButton(
            tooltip: 'Reload',
            onPressed: _fetchUsers,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _bukaTambah,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text(
          'Add Account',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _Ringkasan(
                          icon: Icons.admin_panel_settings_outlined,
                          label: 'Admin',
                          value: '${_jumlahRole('admin')}',
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _Ringkasan(
                          icon: Icons.point_of_sale_outlined,
                          label: 'Cashier',
                          value: '${_jumlahRole('kasir')}',
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _fetchUsers,
                    color: AppColors.primary,
                    child: _users.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              const SizedBox(height: 40),
                              EmptyState(
                                icon: Icons.people_outline_rounded,
                                title: 'No staff accounts yet',
                                subtitle:
                                    'Add a cashier or admin account so they can log in to the staff area.',
                                actionLabel: 'Add Account',
                                onAction: _bukaTambah,
                              ),
                            ],
                          )
                        : ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.lg,
                              0,
                              AppSpacing.lg,
                              100,
                            ),
                            itemCount: _users.length,
                            itemBuilder: (context, index) =>
                                _kartuAkun(_users[index] as Map),
                          ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _kartuAkun(Map user) {
    final String role = (user['role'] ?? 'kasir').toString().toLowerCase();
    final bool isAdmin = role == 'admin';
    final String username = (user['username'] ?? user['nama'] ?? 'No Name')
        .toString();

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.cardBorder,
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: isAdmin ? AppColors.primarySoft : const Color(0xFFEAF2FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isAdmin
                  ? Icons.admin_panel_settings_rounded
                  : Icons.point_of_sale_rounded,
              size: 21,
              color: isAdmin ? AppColors.primaryDark : AppColors.info,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  isAdmin
                      ? 'Full access to reports & accounts'
                      : 'Access to transactions & products',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: isAdmin ? AppColors.primarySoft : const Color(0xFFEAF2FF),
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Text(
              role == 'admin' ? 'ADMIN' : 'CASHIER',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: isAdmin ? AppColors.primaryDark : AppColors.info,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Ringkasan extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _Ringkasan({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
