import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../widgets/stat_card.dart';

/// Screen 05 - Tampilan Awal Penyelenggara (Dashboard Konser EO)
class OrganizerDashboardScreen extends StatefulWidget {
  const OrganizerDashboardScreen({super.key});

  @override
  State<OrganizerDashboardScreen> createState() =>
      _OrganizerDashboardScreenState();
}

class _OrganizerDashboardScreenState extends State<OrganizerDashboardScreen> {
  int _currentNavIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withOpacity(0.2),
                border: Border.all(color: AppColors.primary, width: 1.5),
              ),
              child: const Center(
                child: Icon(Icons.business_center, size: 18, color: Colors.white),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: const [
                    Text(
                      'HMTI Fest',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(Icons.verified, size: 15, color: Colors.blue),
                  ],
                ),
                const Text(
                  'Penyelenggara Terverifikasi Admin',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none, color: Colors.white),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner Selamat Datang & Quick Action Buat Konser
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F1E3D), Color(0xFF070D1F)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(color: AppColors.cardBorder, width: 1.2),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Kelola Konser Ternate',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Pantau penjualan tiket & check-in gate secara real-time.',
                          style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      minimumSize: const Size(0, 36),
                    ),
                    onPressed: () {},
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text(
                      'Buat Konser',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Metrik Statistik 2x2 Grid
            const Text(
              'Statistik Penjualan Tiket',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.35,
              children: const [
                StatCard(
                  title: 'Total Pendapatan',
                  value: 'Rp 148,5 Jt',
                  subtitle: '+18.4% bulan ini',
                  icon: Icons.account_balance_wallet_outlined,
                  iconColor: Colors.blue,
                ),
                StatCard(
                  title: 'Tiket Terjual',
                  value: '2.450 / 3.000',
                  subtitle: '81.6% kuota terisi',
                  icon: Icons.confirmation_number_outlined,
                  iconColor: Colors.emerald,
                ),
                StatCard(
                  title: 'Check-in Gate',
                  value: '1.890 Org',
                  subtitle: 'Terverifikasi QR',
                  icon: Icons.qr_code_scanner,
                  iconColor: Colors.amber,
                ),
                StatCard(
                  title: 'Event Aktif',
                  value: '3 Konser',
                  subtitle: '2 Berjalan, 1 Draft',
                  icon: Icons.event_available,
                  iconColor: Colors.purple,
                ),
              ],
            ),
            const SizedBox(height: 22),

            // Tindakan Cepat (Quick Tools)
            const Text(
              'Menu Operasional EO',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildQuickTool(Icons.qr_code_scanner, 'Scan Tiket', AppColors.primary),
                const SizedBox(width: 10),
                _buildQuickTool(Icons.bar_chart, 'Laporan', Colors.teal),
                const SizedBox(width: 10),
                _buildQuickTool(Icons.groups_outlined, 'Daftar Tamu', Colors.indigo),
                const SizedBox(width: 10),
                _buildQuickTool(Icons.settings_outlined, 'Pengaturan', Colors.slate),
              ],
            ),
            const SizedBox(height: 22),

            // Daftar Konser yang Sedang Dikelola
            Row(
              mainAxisAlignment: MainAxisAlignment.between,
              children: const [
                Text(
                  'Konser yang Dikelola',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'Semua (3)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Card Event 1
            _buildManagedEventCard(
              title: 'Sounds of Gamalama Fest 2026',
              date: '15 Nov 2026 • Stadion Gelora Kie Raha',
              sold: 1450,
              total: 1500,
              status: 'Aktif & Penjualan Dibuka',
            ),
            const SizedBox(height: 12),

            // Card Event 2
            _buildManagedEventCard(
              title: 'Malam Akustik Falajawa Live',
              date: '28 Nov 2026 • Landmark Pantai Falajawa',
              sold: 600,
              total: 800,
              status: 'Aktif & Early Bird Habis',
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.cardSurface,
          border: Border(top: BorderSide(color: AppColors.cardBorder, width: 1)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentNavIndex,
          onTap: (index) {
            setState(() {
              _currentNavIndex = index;
            });
          },
          backgroundColor: Colors.transparent,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.textMuted,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.dashboard_outlined), label: 'Dashboard'),
            BottomNavigationBarItem(icon: Icon(Icons.event_note), label: 'Event Saya'),
            BottomNavigationBarItem(icon: Icon(Icons.qr_code_scanner), label: 'Scanner'),
            BottomNavigationBarItem(icon: Icon(Icons.monetization_on_outlined), label: 'Keuangan'),
          ],
        ),
      ),
    );
  }

  static Widget _buildQuickTool(IconData icon, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _buildManagedEventCard({
    required String title,
    required String date,
    required int sold,
    required int total,
    required String status,
  }) {
    final double percent = sold / total;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.between,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  status,
                  style: const TextStyle(fontSize: 9, color: AppColors.success, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            date,
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.between,
            children: [
              Text(
                'Terjual: $sold / $total Tiket',
                style: const TextStyle(fontSize: 11, color: Colors.white70),
              ),
              Text(
                '${(percent * 100).toInt()}%',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percent,
              minHeight: 6,
              backgroundColor: const Color(0xFF131D33),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}
