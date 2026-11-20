import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/koter_theme.dart';

class RolePreviewScreen extends StatelessWidget {
  const RolePreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final roles = [
      ('Customer', 'Temukan konser dan beli tiket', Icons.confirmation_number, '/customer'),
      ('Organizer', 'Kelola event dan penjualan', Icons.event_available, '/organizer'),
      ('Admin', 'Kelola platform KOTER', Icons.admin_panel_settings, '/admin'),
    ];
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(24),
              shrinkWrap: true,
              children: [
                const SizedBox(height: 28),
                const Text(
                  'KOTER.',
                  style: TextStyle(fontSize: 38, fontWeight: FontWeight.w900),
                ),
                const Text(
                  'KONSER TERNATE',
                  style: TextStyle(
                    color: KoterColors.purple,
                    letterSpacing: 3,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Discover. Book. Experience.',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Pilih tampilan role untuk melihat fondasi antarmuka KOTER. '
                  'Pemilihan ini hanya mode preview pengembangan, bukan autentikasi.',
                  style: TextStyle(color: KoterColors.muted, height: 1.5),
                ),
                const SizedBox(height: 28),
                for (final role in roles)
                  Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      leading: CircleAvatar(
                        backgroundColor: KoterColors.surfaceElevated,
                        child: Icon(role.$3, color: KoterColors.purple),
                      ),
                      title: Text(
                        role.$1,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(role.$2),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () => context.go(role.$4),
                    ),
                  ),
                const SizedBox(height: 12),
                const Text(
                  'KOTER • Flutter foundation',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: KoterColors.muted, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
