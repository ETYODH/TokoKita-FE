import 'package:flutter/material.dart';
import '../config/app_transitions.dart';
import '../config/theme.dart';
import 'auth/login_staff_screen.dart';
import 'auth/login_user_screen.dart';

class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            // Dekorasi bentuk abstrak hijau pudar
            Positioned(
              top: -70,
              left: -70,
              child: _Blob(size: 230, opacity: 0.10),
            ),
            Positioned(
              bottom: -60,
              right: -60,
              child: _Blob(size: 250, opacity: 0.08),
            ),
            Positioned(
              top: 120,
              right: -30,
              child: _Blob(size: 110, opacity: 0.05),
            ),

            // Tombol Login Staff di pojok kanan atas
            Positioned(
              top: AppSpacing.sm,
              right: AppSpacing.md,
              child: TextButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  FadePageRoute(page: LoginStaffScreen()),
                ),
                icon: const Icon(Icons.badge_outlined, size: 18),
                label: const Text('Login'),
              ),
            ),

            // Konten utama
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xxl,
                  vertical: AppSpacing.huge,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Logo
                    Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        color: AppColors.primarySoft,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.eco_rounded,
                        size: 30,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'TokoKita',
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        color: AppColors.primaryDark,
                        fontSize: 34,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    // Ilustrasi keranjang sembako
                    const SizedBox(height: AppSpacing.xxl),
                    SizedBox(
                      width: 240,
                      height: 210,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 190,
                            height: 190,
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft.withValues(
                                alpha: 0.7,
                              ),
                              shape: BoxShape.circle,
                            ),
                          ),
                          Positioned(
                            top: 30,
                            left: 26,
                            child: _FloatingIcon(
                              icon: Icons.local_drink_rounded,
                              color: AppColors.warning,
                            ),
                          ),
                          Positioned(
                            top: 18,
                            right: 34,
                            child: _FloatingIcon(
                              icon: Icons.cookie_rounded,
                              color: AppColors.info,
                            ),
                          ),
                          Positioned(
                            bottom: 34,
                            right: 20,
                            child: _FloatingIcon(
                              icon: Icons.rice_bowl_rounded,
                              color: AppColors.primary,
                            ),
                          ),
                          Container(
                            width: 132,
                            height: 132,
                            decoration: BoxDecoration(
                              gradient: AppColors.primaryGradient,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.3,
                                  ),
                                  blurRadius: 28,
                                  offset: const Offset(0, 12),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.shopping_basket_rounded,
                              size: 62,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: AppSpacing.xxl),
                    Text(
                      'Belanja Kebutuhan Pokok\nTanpa Ribet',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.textPrimary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Murah, lengkap, dan siap diantar\nlangsung ke rumahmu.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.huge),

                    // Aksi utama
                    ElevatedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        FadePageRoute(page: LoginUserScreen()),
                      ),
                      icon: const Icon(Icons.login_rounded, size: 20),
                      label: const Text('Start Shopping'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      "Don't have an account? Sign up for free on the login page.",
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  final double size;
  final double opacity;

  const _Blob({required this.size, required this.opacity});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: opacity),
        shape: BoxShape.circle,
      ),
    );
  }
}

class _FloatingIcon extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _FloatingIcon({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: AppShadows.soft,
      ),
      child: Icon(icon, size: 22, color: color),
    );
  }
}
