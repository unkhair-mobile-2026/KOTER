import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_text_styles.dart';
import '../widgets/koter_header.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/social_auth_button.dart';
import 'register_screen.dart';
import 'role_selection_screen.dart';

/// Screen 01 - Login Koter
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() {
    // Navigasi ke pemilihan role atau dashboard
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const RoleSelectionScreen(),
      ),
    );
  }

  void _handleForgotPassword() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardSurface,
        title: const Text('Lupa Password', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Instruksi reset password akan dikirimkan ke email atau nomor HP Anda yang terdaftar.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup', style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Background Konser dengan gradient overlay
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: screenHeight * 0.45,
            child: Container(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/images/concert_bg.png'),
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(
                    Colors.black38,
                    BlendMode.darken,
                  ),
                ),
              ),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.3),
                      AppColors.background.withOpacity(0.95),
                      AppColors.background,
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Konten Utama
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 20),

                // Brand Emblem Header
                const KoterHeader(
                  title: 'Koter',
                  subtitle: 'Informasi dan Pemesanan Tiket Konser\ndi Kota Ternate',
                ),

                const Spacer(),

                // Kartu Form Login (Curved Top Sheet)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface.withOpacity(0.96),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(32),
                      topRight: Radius.circular(32),
                    ),
                    border: Border.all(
                      color: AppColors.cardBorder.withOpacity(0.6),
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Judul & Deskripsi
                      const Text(
                        'Login',
                        style: AppTextStyles.cardTitle,
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Masuk untuk menikmati berbagai\nevent konser di Kota Ternate',
                        style: AppTextStyles.cardSubtitle,
                      ),
                      const SizedBox(height: 22),

                      // Input Email / No HP
                      CustomTextField(
                        controller: _emailController,
                        hintText: 'Email atau Nomor HP',
                        prefixIcon: Icons.mail_outline,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 14),

                      // Input Password
                      CustomTextField(
                        controller: _passwordController,
                        hintText: 'Masukkan Password',
                        prefixIcon: Icons.lock_outline,
                        isPassword: true,
                      ),
                      const SizedBox(height: 10),

                      // Link Lupa Password
                      Align(
                        alignment: Alignment.centerRight,
                        child: GestureDetector(
                          onTap: _handleForgotPassword,
                          child: const Text(
                            'Lupa Password?',
                            style: AppTextStyles.linkText,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Tombol Login
                      ElevatedButton(
                        onPressed: _handleLogin,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Text('Login', style: AppTextStyles.buttonText),
                            SizedBox(width: 8),
                            Icon(Icons.arrow_forward, size: 18),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Pembatas "atau masuk dengan"
                      Center(
                        child: Text(
                          'atau masuk dengan',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Tombol Sosial (Google & Apple)
                      Row(
                        children: [
                          SocialAuthButton(
                            type: SocialType.google,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const RoleSelectionScreen(),
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 12),
                          SocialAuthButton(
                            type: SocialType.apple,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const RoleSelectionScreen(),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),

                      // Footer Belum Punya Akun
                      Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Belum punya akun? ',
                              style: AppTextStyles.footerText,
                            ),
                            GestureDetector(
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const RegisterScreen(),
                                  ),
                                );
                              },
                              child: const Text(
                                'Daftar Sekarang',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
