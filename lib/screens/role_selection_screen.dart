import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_text_styles.dart';
import '../widgets/koter_header.dart';
import '../widgets/role_selection_card.dart';

enum UserRole { pengguna, penyelenggara }

/// Screen 03 - Pilih Role Google Apple Koter
class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  UserRole _selectedRole = UserRole.pengguna;

  void _handleContinue() {
    final roleName = _selectedRole == UserRole.pengguna
        ? 'Pengguna (Cari konser dan pesan tiket)'
        : 'Penyelenggara (Kelola konser dan penjualan tiket)';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardSurface,
        title: const Text('Berhasil Masuk!',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Text(
          'Anda masuk sebagai $roleName di Koter Ternate.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text('Mulai Eksplorasi Konser',
                style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Pilih Role', style: AppTextStyles.screenHeader),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 12),

              // Header Emblem Koter
              const KoterHeader(
                title: 'Koter',
                subtitle:
                    'Pilih role untuk melanjutkan\ndengan akun Google atau Apple',
                showLogoGlow: true,
              ),

              const SizedBox(height: 32),

              // Container "Masuk sebagai"
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface.withOpacity(0.95),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppColors.cardBorder.withOpacity(0.6),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Masuk sebagai',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Opsi Role: Pengguna
                    RoleSelectionCard(
                      title: 'Pengguna',
                      subtitle: 'Cari konser dan pesan tiket',
                      icon: Icons.person_outline,
                      isSelected: _selectedRole == UserRole.pengguna,
                      onTap: () {
                        setState(() {
                          _selectedRole = UserRole.pengguna;
                        });
                      },
                    ),
                    const SizedBox(height: 14),

                    // Opsi Role: Penyelenggara
                    RoleSelectionCard(
                      title: 'Penyelenggara',
                      subtitle: 'Kelola konser dan penjualan tiket',
                      icon: Icons.person_pin_outlined,
                      isSelected: _selectedRole == UserRole.penyelenggara,
                      onTap: () {
                        setState(() {
                          _selectedRole = UserRole.penyelenggara;
                        });
                      },
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // Tombol Lanjutkan
              ElevatedButton(
                onPressed: _handleContinue,
                child: const Text('Lanjutkan', style: AppTextStyles.buttonText),
              ),
              const SizedBox(height: 12),

              // Catatan verifikasi Penyelenggara
              const Text(
                'Role Penyelenggara hanya dapat digunakan jika akun telah diverifikasi oleh Admin.',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                  height: 1.3,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),

              // Link Bukan akun Anda? Kembali
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: const Text(
                  'Bukan akun Anda? Kembali',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
