
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../app/theme/koter_theme.dart';
import '../../../../core/services/koter_api.dart';
import '../../../../shared/widgets/koter_ui.dart';
import '../../../events/presentation/screens/event_detail_screen.dart';

class CustomerShell extends ConsumerStatefulWidget {
  const CustomerShell({super.key});

  @override
  ConsumerState<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends ConsumerState<CustomerShell> {
  int index = 0, refresh = 0;
  final search = TextEditingController();
  String query = '';

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final api = ref.watch(apiProvider);
    final pages = [_home(api), _explore(api), _tickets(api), _profile(api)];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'KOTER.',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => _NotificationsScreen(api: api),
              ),
            ),
            icon: const Icon(Icons.notifications_outlined),
          ),
        ],
      ),
      body: pages[index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.search),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(Icons.confirmation_number_outlined),
            label: 'Tiket',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  Widget _home(KoterApi api) => RefreshIndicator(
    onRefresh: () async => setState(() => refresh++),
    child: KoterAsync<List<Map<String, dynamic>>>(
      key: ValueKey('home$refresh'),
      future: api.events(),
      empty: 'Belum ada event yang dipublikasikan.',
      builder: (ctx, list) => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'Selamat datang di Ternate 👋',
            style: TextStyle(color: KoterColors.muted),
          ),
          const Text(
            'Temukan momen\nyang berkesan.',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 15),
          InkWell(
            onTap: () => setState(() => index = 1),
            child: const Card(
              child: ListTile(
                leading: Icon(Icons.search),
                title: Text('Cari konser, festival dan event...'),
              ),
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(17),
            child: Stack(
              alignment: Alignment.bottomLeft,
              children: [
                Image.asset(
                  'assets/images/images (1).jpg',
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
                Container(
                  height: 200,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.transparent, Color(0xED0C0D14)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    '${list.first['title']}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 23,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 19),
          const Text(
            'Event mendatang',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
          ...list.map((e) => _eventTile(e)),
        ],
      ),
    ),
  );

  Widget _explore(KoterApi api) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          controller: search,
          onChanged: (v) => setState(() => query = v.toLowerCase()),
          decoration: const InputDecoration(
            hintText: 'Cari event atau lokasi...',
            prefixIcon: Icon(Icons.search),
          ),
        ),
      ),
      Expanded(
        child: KoterAsync<List<Map<String, dynamic>>>(
          key: ValueKey('explore$refresh'),
          future: api.events(),
          builder: (ctx, list) {
            final found = list.where((e) =>
                '${e['title']} ${e['venue']} ${e['description']}'
                    .toLowerCase()
                    .contains(query)).toList();

            if (found.isEmpty) {
              return const EmptyMessage('Tidak ada event yang cocok.');
            }

            return ListView(
              padding: const EdgeInsets.all(12),
              children: found.map(_eventTile).toList(),
            );
          },
        ),
      ),
    ],
  );

  Widget _eventTile(Map<String, dynamic> e) {
    final types = List<Map<String, dynamic>>.from(e['ticket_types'] ?? []);
    final lowest = types.isEmpty
        ? null
        : types
            .map((t) => (t['price_idr'] as num).toInt())
            .reduce((a, b) => a < b ? a : b);

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: e['poster_path'] != null
              ? Image.network(
                  Supabase.instance.client.storage
                      .from('event-posters')
                      .getPublicUrl('${e['poster_path']}'),
                  width: 76,
                  height: 84,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Image.asset(
                    'assets/images/download (2).jpg',
                    width: 76,
                    height: 84,
                    fit: BoxFit.cover,
                  ),
                )
              : Image.asset(
                  'assets/images/download (2).jpg',
                  width: 76,
                  height: 84,
                  fit: BoxFit.cover,
                ),
        ),
        title: Text(
          '${e['title']}',
          maxLines: 2,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${e['venue']}'),
            Text(
              dateText(e['starts_at']),
              style: const TextStyle(fontSize: 10),
            ),
            Text(
              lowest == null ? 'Belum ada tiket' : 'Mulai ${money(lowest)}',
              style: const TextStyle(
                color: KoterColors.purple,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => EventDetailScreen(event: e)),
        ).then((_) {
          if (mounted) setState(() => refresh++);
        }),
      ),
    );
  }

  Widget _tickets(KoterApi api) {
    return RefreshIndicator(
      onRefresh: () async => setState(() => refresh++),
      child: KoterAsync<List<Map<String, dynamic>>>(
        key: ValueKey('tickets$refresh'),
        future: api.myTickets(),
        empty: 'Belum ada tiket. Beli tiket event favoritmu dahulu.',
        builder: (ctx, tickets) {
          return ListView(
            padding: const EdgeInsets.all(14),
            children: tickets.map<Widget>((ticket) {
              return Card(
                child: ListTile(
                  title: Text(
                    '${ticket['event_title']}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    '${ticket['public_number']} • ${ticket['status']}\n'
                    '${dateText(ticket['starts_at'])}',
                  ),
                  isThreeLine: true,
                  trailing: const Icon(Icons.qr_code),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => KoterPage(
                          title: 'Tiket digital',
                          child: ListView(
                            padding: const EdgeInsets.all(24),
                            children: [
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(23),
                                  child: Column(
                                    children: [
                                      Text(
                                        '${ticket['event_title']}',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        '${ticket['ticket_type']} • ${ticket['venue']}',
                                      ),
                                      Text(dateText(ticket['starts_at'])),
                                      const SizedBox(height: 22),
                                      QrImageView(
                                        data: '${ticket['qr_token']}',
                                        version: QrVersions.auto,
                                        size: 240,
                                        backgroundColor: Colors.white,
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        '${ticket['public_number']}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      Text('Status: ${ticket['status']}'),
                                      const SizedBox(height: 12),
                                      const Text(
                                        'Jangan bagikan QR Code ini kepada orang lain.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: KoterColors.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }

  Widget _profile(KoterApi api) => KoterAsync<Map<String, dynamic>>(
    key: ValueKey('profile$refresh'),
    future: api.profile(),
    builder: (ctx, p) => ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const SizedBox(height: 14),
        const CircleAvatar(
          radius: 34,
          child: Icon(Icons.person, size: 36),
        ),
        const SizedBox(height: 12),
        Text(
          '${p['full_name']}',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          '${api.user?.email}',
          textAlign: TextAlign.center,
          style: const TextStyle(color: KoterColors.muted),
        ),
        const SizedBox(height: 18),
        Card(
          child: ListTile(
            leading: const Icon(Icons.edit),
            title: const Text('Edit profil'),
            onTap: () => _editProfile(api, p),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.favorite_outline),
            title: const Text('Event favorit'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => _FavoritesScreen(api: api),
              ),
            ),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.receipt_outlined),
            title: const Text('Riwayat pesanan'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => _OrdersScreen(api: api),
              ),
            ),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.business_outlined),
            title: const Text('Daftar sebagai organizer'),
            onTap: () => _applyOrganizer(api),
          ),
        ),
        const SizedBox(height: 15),
        KoterButton(
          text: 'Keluar',
          icon: Icons.logout,
          onPressed: () => api.signOut(),
        ),
      ],
    ),
  );

  Future<void> _editProfile(
    KoterApi api,
    Map<String, dynamic> p,
  ) async {
    final name = TextEditingController(text: '${p['full_name']}');
    final phone = TextEditingController(text: '${p['phone'] ?? ''}');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit profil'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Nama'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phone,
              decoration: const InputDecoration(labelText: 'Telepon'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await api.updateProfile(name.text, phone.text);
      if (mounted) {
        message(context, 'Profil diperbarui');
        setState(() => refresh++);
      }
    } catch (e) {
      if (mounted) message(context, friendlyError(e), error: true);
    }
  }

  // PERBAIKAN PENDAFTARAN ORGANIZER
  Future<void> _applyOrganizer(KoterApi api) async {
    if (!mounted) return;

    final name = TextEditingController();
    final email = TextEditingController();
    final desc = TextEditingController();

    try {
      // Formulir ditampilkan terlebih dahulu
      final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Daftar sebagai organizer'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'Nama organisasi',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email kontak',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: desc,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi organisasi',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Ajukan'),
            ),
          ],
        ),
      );

      if (yes != true || !mounted) return;

      if (name.text.trim().isEmpty ||
          email.text.trim().isEmpty ||
          desc.text.trim().isEmpty) {
        message(context, 'Semua kolom wajib diisi', error: true);
        return;
      }

      if (!email.text.contains('@')) {
        message(context, 'Format email tidak valid', error: true);
        return;
      }

      // Pemeriksaan Supabase dilakukan setelah formulir
      final org = await api.myOrganizer();

      if (!mounted) return;

      if (org != null) {
        message(
          context,
          'Status pengajuan organizer: ${org['status']}',
        );
        return;
      }

      await api.applyOrganizer(
        name.text.trim(),
        email.text.trim(),
        desc.text.trim(),
      );

      if (mounted) {
        message(
          context,
          'Pengajuan organizer berhasil dikirim. Menunggu verifikasi admin.',
        );
        setState(() => refresh++);
      }
    } catch (e) {
      if (mounted) {
        message(context, friendlyError(e), error: true);
      }
    } finally {
      name.dispose();
      email.dispose();
      desc.dispose();
    }
  }
}

class _OrdersScreen extends StatelessWidget {
  const _OrdersScreen({required this.api});

  final KoterApi api;

  @override
  Widget build(BuildContext context) => KoterPage(
    title: 'Riwayat pesanan',
    child: KoterAsync<List<Map<String, dynamic>>>(
      future: api.myOrders(),
      builder: (ctx, list) => ListView(
        children: list.map((o) {
          return Card(
            child: ListTile(
              title: Text(
                'Order ${'${o['id']}'.substring(0, 8)}',
              ),
              subtitle: Text(
                'Status: ${o['status']} • ${dateText(o['created_at'])}',
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (action) async {
                  try {
                    if (action == 'cancel') {
                      await api.cancelOrder('${o['id']}');
                    } else {
                      final controller = TextEditingController();

                      final reason = await showDialog<String>(
                        context: context,
                        builder: (dialog) => AlertDialog(
                          title: const Text('Ajukan refund'),
                          content: TextField(
                            controller: controller,
                            minLines: 2,
                            maxLines: 4,
                            decoration: const InputDecoration(
                              hintText: 'Jelaskan alasan refund (minimal 10 karakter)',
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dialog),
                              child: const Text('Batal'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(
                                dialog,
                                controller.text,
                              ),
                              child: const Text('Kirim'),
                            ),
                          ],
                        ),
                      );

                      if (reason == null) return;
                      await api.requestRefund('${o['id']}', reason);
                    }

                    if (context.mounted) {
                      message(
                        context,
                        'Permintaan berhasil diproses. Buka ulang halaman untuk memperbarui.',
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      message(context, friendlyError(e), error: true);
                    }
                  }
                },
                itemBuilder: (_) => [
                  if (o['status'] == 'pending')
                    const PopupMenuItem(
                      value: 'cancel',
                      child: Text('Batalkan pesanan'),
                    ),
                  if (o['status'] == 'paid')
                    const PopupMenuItem(
                      value: 'refund',
                      child: Text('Ajukan refund'),
                    ),
                  PopupMenuItem(
                    enabled: false,
                    child: Text(money(o['total_idr'])),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    ),
  );
}

class _FavoritesScreen extends StatelessWidget {
  const _FavoritesScreen({required this.api});

  final KoterApi api;

  @override
  Widget build(BuildContext context) => KoterPage(
    title: 'Favorit',
    child: KoterAsync<List<Map<String, dynamic>>>(
      future: api.favorites(),
      builder: (ctx, list) => ListView(
        children: list.map((f) {
          return Card(
            child: ListTile(
              title: Text(
                '${(f['events'] as Map?)?['title'] ?? f['event_id']}',
              ),
              subtitle: Text(
                '${(f['events'] as Map?)?['venue'] ?? ''}',
              ),
              leading: const Icon(Icons.favorite),
            ),
          );
        }).toList(),
      ),
    ),
  );
}

class _NotificationsScreen extends StatelessWidget {
  const _NotificationsScreen({required this.api});

  final KoterApi api;

  @override
  Widget build(BuildContext context) => KoterPage(
    title: 'Notifikasi',
    child: KoterAsync<List<Map<String, dynamic>>>(
      future: api.notifications(),
      builder: (ctx, list) => ListView(
        children: list.map((n) {
          return Card(
            child: ListTile(
              leading: const Icon(Icons.notifications),
              title: Text('${n['title']}'),
              subtitle: Text('${n['body']}'),
            ),
          );
        }).toList(),
      ),
    ),
  );
}
