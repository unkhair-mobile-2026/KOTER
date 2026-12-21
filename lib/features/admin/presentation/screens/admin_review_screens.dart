import 'package:flutter/material.dart';
import '../../../../app/theme/koter_theme.dart';
import '../../../../core/services/koter_admin_api.dart';
import '../../../../core/services/koter_api.dart';
import '../../../../shared/widgets/koter_ui.dart';

// =============================================================================
// Label dan helper
// =============================================================================

const _eventStatusLabel = <String, String>{
  'draft': 'Draft',
  'pending': 'Menunggu persetujuan',
  'published': 'Terbit',
  'rejected': 'Ditolak',
  'completed': 'Selesai',
  'cancelled': 'Dibatalkan',
};
const _organizerStatusLabel = <String, String>{
  'pending': 'Menunggu verifikasi',
  'verified': 'Terverifikasi',
  'rejected': 'Ditolak',
  'suspended': 'Ditangguhkan',
};
const _reportStatusLabel = <String, String>{
  'open': 'Baru',
  'reviewing': 'Ditinjau',
  'resolved': 'Selesai',
  'dismissed': 'Diabaikan',
};
const _orderStatusLabel = <String, String>{
  'pending': 'Menunggu bayar',
  'paid': 'Dibayar',
  'expired': 'Kedaluwarsa',
  'cancelled': 'Dibatalkan',
  'refunded': 'Dikembalikan',
};
const _paymentStatusLabel = <String, String>{
  'pending': 'Menunggu',
  'succeeded': 'Berhasil',
  'failed': 'Gagal',
  'refunded': 'Dikembalikan',
};
const _auditOperationLabel = <String, String>{
  'publish_event': 'Event disetujui',
  'reject_event': 'Event ditolak',
  'verify_organizer': 'Organizer diverifikasi',
  'reject_organizer': 'Organizer ditolak',
  'approve_refund_request': 'Pengajuan refund disetujui',
  'reject_refund_request': 'Pengajuan refund ditolak',
  'review_report': 'Laporan ditinjau',
  'enable_account': 'Akun diaktifkan',
  'disable_account': 'Akun dinonaktifkan',
  'create_category': 'Kategori dibuat',
  'set_service_fee': 'Biaya layanan diubah',
  'set_simulation': 'Mode simulasi diubah',
};

String _label(Map<String, String> labels, dynamic value) =>
    labels['$value'] ?? '$value';

/// Teks tidak kosong, atau [fallback] bila null/kosong.
String _s(dynamic value, [String fallback = '-']) {
  final text = '${value ?? ''}'.trim();
  return text.isEmpty ? fallback : text;
}

String _shortId(dynamic id) {
  final text = '$id';
  return text.length > 8 ? text.substring(0, 8) : text;
}

String _price(dynamic value) =>
    (num.tryParse('$value') ?? 0) == 0 ? 'Gratis' : money(value);

/// Relasi to-one bisa datang sebagai Map atau List berisi satu Map,
/// tergantung deteksi relasi PostgREST. Fungsi ini menerima keduanya.
Map<String, dynamic>? _asMap(dynamic value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  if (value is List && value.isNotEmpty && value.first is Map) {
    return Map<String, dynamic>.from(value.first as Map);
  }
  return null;
}

List<Map<String, dynamic>> _asList(dynamic value) {
  if (value is List) {
    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }
  if (value is Map) return [Map<String, dynamic>.from(value)];
  return const [];
}

Color _statusColor(String status) {
  switch (status) {
    case 'published':
    case 'verified':
    case 'approved':
    case 'resolved':
    case 'succeeded':
    case 'paid':
      return KoterColors.success;
    case 'pending':
    case 'open':
    case 'reviewing':
      return Colors.orangeAccent;
    case 'rejected':
    case 'failed':
    case 'cancelled':
    case 'expired':
    case 'suspended':
      return Colors.redAccent;
    default:
      return KoterColors.muted;
  }
}

/// Dialog konfirmasi + catatan. Mengembalikan teks catatan ('' bila kosong dan
/// opsional), atau null bila admin membatalkan.
Future<String?> _askDecisionNote(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required bool noteRequired,
  String? helper,
}) {
  final controller = TextEditingController();
  String? error;
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setLocal) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (helper != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  helper,
                  style: const TextStyle(color: KoterColors.muted),
                ),
              ),
            TextField(
              controller: controller,
              minLines: 3,
              maxLines: 5,
              maxLength: 500,
              decoration: InputDecoration(
                labelText: noteRequired
                    ? 'Alasan (wajib, minimal 10 karakter)'
                    : 'Catatan internal (opsional)',
                errorText: error,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final text = controller.text.trim();
              if (noteRequired && text.length < 10) {
                setLocal(() => error = 'Minimal 10 karakter');
                return;
              }
              Navigator.pop(dialogContext, text);
            },
            child: Text(confirmLabel),
          ),
        ],
      ),
    ),
  );
}

/// Menjalankan aksi keputusan dan menampilkan hasilnya. true bila berhasil.
Future<bool> _runDecision(
  BuildContext context,
  Future<void> Function() action,
  String successMessage,
) async {
  try {
    await action();
    if (context.mounted) message(context, successMessage);
    return true;
  } catch (error) {
    if (context.mounted) message(context, friendlyError(error), error: true);
    return false;
  }
}

// =============================================================================
// Widget kecil bersama
// =============================================================================

class _PageData {
  const _PageData({required this.body, this.bottom});
  final Widget body;
  final Widget? bottom;
}

/// Scaffold yang memuat data dulu, lalu membangun isi halaman.
class _AsyncScaffold<T> extends StatelessWidget {
  const _AsyncScaffold({
    required this.title,
    required this.future,
    required this.builder,
  });
  final String title;
  final Future<T> future;
  final _PageData Function(BuildContext, T) builder;

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return Scaffold(
              appBar: AppBar(title: Text(title)),
              body: const Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) {
            return Scaffold(
              appBar: AppBar(title: Text(title)),
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Gagal memuat data: ${friendlyError(snapshot.error!)}',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            );
          }
          final page = builder(context, snapshot.data as T);
          return Scaffold(
            appBar: AppBar(title: Text(title)),
            body: SafeArea(child: page.body),
            bottomNavigationBar: page.bottom,
          );
        },
      );
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.children);
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              ...children,
            ],
          ),
        ),
      );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 112,
              child: Text(
                label,
                style: const TextStyle(color: KoterColors.muted, fontSize: 13),
              ),
            ),
            Expanded(child: Text(value)),
          ],
        ),
      );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip(this.text, this.color);
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withAlpha(38),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withAlpha(120)),
        ),
        child: Text(
          text,
          style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
        ),
      );
}

class _Flag {
  const _Flag(this.text, {this.severe = false});
  final String text;
  final bool severe;
}

/// Daftar hal yang perlu diperhatikan admin sebelum memutuskan.
class _FlagList extends StatelessWidget {
  const _FlagList(this.flags);
  final List<_Flag> flags;

  @override
  Widget build(BuildContext context) => _Section(
        'Pemeriksaan otomatis',
        flags.isEmpty
            ? const [
                Row(
                  children: [
                    Icon(Icons.check_circle_outline,
                        color: KoterColors.success, size: 20),
                    SizedBox(width: 8),
                    Expanded(child: Text('Tidak ada hal yang perlu diperhatikan.')),
                  ],
                ),
              ]
            : [
                for (final flag in flags)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          flag.severe
                              ? Icons.error_outline
                              : Icons.warning_amber_rounded,
                          color: flag.severe
                              ? Colors.redAccent
                              : Colors.orangeAccent,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(flag.text)),
                      ],
                    ),
                  ),
              ],
      );
}

/// Bar tombol keputusan di bagian bawah layar.
class _DecisionBar extends StatelessWidget {
  const _DecisionBar({
    required this.busy,
    required this.negativeLabel,
    required this.positiveLabel,
    required this.onNegative,
    required this.onPositive,
    this.extra,
  });
  final bool busy;
  final String negativeLabel;
  final String positiveLabel;
  final VoidCallback onNegative;
  final VoidCallback onPositive;
  final Widget? extra;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (extra != null) extra!,
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: busy ? null : onNegative,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.redAccent,
                      ),
                      child: Text(negativeLabel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: busy ? null : onPositive,
                      child: Text(positiveLabel),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
}

class _PosterPlaceholder extends StatelessWidget {
  const _PosterPlaceholder(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        height: 90,
        decoration: BoxDecoration(
          color: KoterColors.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(text, style: const TextStyle(color: KoterColors.muted)),
        ),
      );
}

String _trackRecordText(Map<String, int> record) {
  final total = record.values.fold<int>(0, (sum, count) => sum + count);
  return 'Total $total event • terbit ${record['published'] ?? 0} • '
      'menunggu ${record['pending'] ?? 0} • ditolak ${record['rejected'] ?? 0} • '
      'selesai ${record['completed'] ?? 0}';
}

// =============================================================================
// Tinjau event
// =============================================================================

class _EventReviewData {
  const _EventReviewData(this.event, this.record);
  final Map<String, dynamic> event;
  final Map<String, int> record;
}

class EventReviewScreen extends StatefulWidget {
  const EventReviewScreen({super.key, required this.api, required this.eventId});
  final KoterApi api;
  final String eventId;

  @override
  State<EventReviewScreen> createState() => _EventReviewScreenState();
}

class _EventReviewScreenState extends State<EventReviewScreen> {
  late final Future<_EventReviewData> _future = _load();
  bool _busy = false;

  Future<_EventReviewData> _load() async {
    final event = await widget.api.eventForReview(widget.eventId);
    final org = _asMap(event['organizers']);
    final record = org == null
        ? <String, int>{}
        : await widget.api.organizerTrackRecord('${org['id']}');
    return _EventReviewData(event, record);
  }

  List<_Flag> _flags(
    Map<String, dynamic> event,
    Map<String, dynamic>? org,
    List<Map<String, dynamic>> types,
    Map<String, int> record,
  ) {
    final flags = <_Flag>[];
    if (org == null || '${org['status']}' != 'verified') {
      flags.add(const _Flag('Organizer belum berstatus terverifikasi.', severe: true));
    }
    if (types.isEmpty) {
      flags.add(const _Flag(
        'Belum ada kategori tiket, event belum bisa dijual.',
        severe: true,
      ));
    }
    final start = DateTime.tryParse('${event['starts_at']}');
    if (start != null && start.isBefore(DateTime.now())) {
      flags.add(const _Flag('Tanggal mulai event sudah lewat.', severe: true));
    }
    final saleEnd = DateTime.tryParse('${event['sale_ends_at'] ?? ''}');
    if (start != null && saleEnd != null && saleEnd.isAfter(start)) {
      flags.add(const _Flag('Penjualan tiket berakhir setelah event dimulai.'));
    }
    if ('${event['description'] ?? ''}'.trim().length < 30) {
      flags.add(const _Flag('Deskripsi kurang dari 30 karakter.'));
    }
    if ('${event['poster_path'] ?? ''}'.isEmpty) {
      flags.add(const _Flag('Belum ada poster.'));
    }
    if ('${event['address'] ?? ''}'.trim().isEmpty) {
      flags.add(const _Flag('Alamat lengkap kosong.'));
    }
    final rejected = record['rejected'] ?? 0;
    if (rejected > 0) {
      flags.add(_Flag('Organizer ini pernah memiliki $rejected event yang ditolak.'));
    }
    return flags;
  }

  Future<void> _decide(bool approve, String title) async {
    final note = await _askDecisionNote(
      context,
      title: approve ? 'Setujui "$title"?' : 'Tolak "$title"?',
      helper: approve
          ? 'Event akan langsung tampil untuk semua pengguna.'
          : 'Alasan ini akan terlihat oleh organizer.',
      confirmLabel: approve ? 'Setujui & publikasikan' : 'Tolak event',
      noteRequired: !approve,
    );
    if (note == null || !mounted) return;
    setState(() => _busy = true);
    final ok = await _runDecision(
      context,
      () => widget.api.decideEvent(widget.eventId, approve, note: note),
      approve ? 'Event dipublikasikan' : 'Event ditolak',
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() => _busy = false);
    }
  }

  _PageData _page(_EventReviewData data) {
    final event = data.event;
    final org = _asMap(event['organizers']);
    final category = _asMap(event['event_categories']);
    final types = _asList(event['ticket_types']);
    final status = '${event['status']}';
    final title = _s(event['title']);
    final posterPath = '${event['poster_path'] ?? ''}';

    var capacity = 0;
    num potential = 0;
    for (final type in types) {
      final cap = int.tryParse('${type['capacity']}') ?? 0;
      final price = num.tryParse('${type['price_idr']}') ?? 0;
      capacity += cap;
      potential += price * cap;
    }

    final saleStart = event['sale_starts_at'];
    final saleEnd = event['sale_ends_at'];
    final sale = (saleStart == null && saleEnd == null)
        ? 'Tidak diatur'
        : '${saleStart == null ? '-' : dateText(saleStart)} s/d '
            '${saleEnd == null ? '-' : dateText(saleEnd)}';

    return _PageData(
      bottom: status == 'pending'
          ? _DecisionBar(
              busy: _busy,
              negativeLabel: 'Tolak',
              positiveLabel: 'Setujui',
              onNegative: () => _decide(false, title),
              onPositive: () => _decide(true, title),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (posterPath.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                widget.api.client.storage
                    .from('event-posters')
                    .getPublicUrl(posterPath),
                height: 190,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    const _PosterPlaceholder('Poster gagal dimuat'),
              ),
            )
          else
            const _PosterPlaceholder('Organizer belum mengunggah poster'),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: _StatusChip(
              _label(_eventStatusLabel, status),
              _statusColor(status),
            ),
          ),
          if (status != 'pending')
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Event ini tidak lagi menunggu persetujuan, jadi keputusan tidak bisa diubah.',
                style: const TextStyle(color: KoterColors.muted),
              ),
            ),
          const SizedBox(height: 14),
          _FlagList(_flags(event, org, types, data.record)),
          _Section('Informasi event', [
            _InfoRow('Kategori', _s(category?['name'])),
            _InfoRow('Venue', _s(event['venue'])),
            _InfoRow('Alamat', _s(event['address'])),
            _InfoRow('Mulai', dateText(event['starts_at'])),
            _InfoRow('Selesai', dateText(event['ends_at'])),
            _InfoRow('Penjualan', sale),
            _InfoRow('Diajukan', dateText(event['created_at'])),
          ]),
          _Section('Deskripsi', [Text(_s(event['description'], 'Tidak ada deskripsi.'))]),
          _Section('Kategori tiket', [
            if (types.isEmpty)
              const Text(
                'Belum ada kategori tiket.',
                style: TextStyle(color: KoterColors.muted),
              ),
            for (final type in types)
              _InfoRow(
                _s(type['name']),
                '${_price(type['price_idr'])} • kuota ${type['capacity']}',
              ),
            if (types.isNotEmpty) ...[
              const Divider(),
              _InfoRow('Total kuota', '$capacity tiket'),
              _InfoRow('Potensi pendapatan', money(potential)),
            ],
          ]),
          _Section('Penyelenggara', [
            _InfoRow('Nama', _s(org?['legal_name'])),
            _InfoRow(
              'Status',
              org == null ? '-' : _label(_organizerStatusLabel, org['status']),
            ),
            _InfoRow('Email kontak', _s(org?['contact_email'])),
            _InfoRow('Deskripsi', _s(org?['description'])),
            _InfoRow('Rekam jejak', _trackRecordText(data.record)),
          ]),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _AsyncScaffold<_EventReviewData>(
        title: 'Tinjau event',
        future: _future,
        builder: (context, data) => _page(data),
      );
}

// =============================================================================
// Tinjau organizer
// =============================================================================

class _OrganizerReviewData {
  const _OrganizerReviewData(this.organizer, this.record);
  final Map<String, dynamic> organizer;
  final Map<String, int> record;
}

class OrganizerReviewScreen extends StatefulWidget {
  const OrganizerReviewScreen({
    super.key,
    required this.api,
    required this.organizerId,
  });
  final KoterApi api;
  final String organizerId;

  @override
  State<OrganizerReviewScreen> createState() => _OrganizerReviewScreenState();
}

class _OrganizerReviewScreenState extends State<OrganizerReviewScreen> {
  late final Future<_OrganizerReviewData> _future = _load();
  bool _busy = false;

  Future<_OrganizerReviewData> _load() async {
    final organizer = await widget.api.organizerForReview(widget.organizerId);
    final record = await widget.api.organizerTrackRecord(widget.organizerId);
    return _OrganizerReviewData(organizer, record);
  }

  Future<void> _decide(bool approve, String name) async {
    final note = await _askDecisionNote(
      context,
      title: approve ? 'Verifikasi "$name"?' : 'Tolak "$name"?',
      helper: approve
          ? 'Akun pemilik akan mendapat peran organizer dan bisa membuat event.'
          : 'Alasan ini tersimpan pada pengajuan dan audit log.',
      confirmLabel: approve ? 'Verifikasi' : 'Tolak pengajuan',
      noteRequired: !approve,
    );
    if (note == null || !mounted) return;
    setState(() => _busy = true);
    final ok = await _runDecision(
      context,
      () => widget.api.decideOrganizer(widget.organizerId, approve, note: note),
      approve ? 'Organizer diverifikasi' : 'Organizer ditolak',
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() => _busy = false);
    }
  }

  _PageData _page(_OrganizerReviewData data) {
    final org = data.organizer;
    final owner = _asMap(org['profiles']);
    final status = '${org['status']}';
    final name = _s(org['legal_name']);

    final flags = <_Flag>[];
    if ('${org['description'] ?? ''}'.trim().length < 30) {
      flags.add(const _Flag('Deskripsi organisasi kurang dari 30 karakter.'));
    }
    if ('${org['contact_email'] ?? ''}'.trim().isEmpty) {
      flags.add(const _Flag('Email kontak kosong.', severe: true));
    }
    if ('${owner?['full_name'] ?? ''}'.trim().isEmpty) {
      flags.add(const _Flag('Akun pemilik belum mengisi nama lengkap.'));
    }
    if ('${owner?['phone'] ?? ''}'.trim().isEmpty) {
      flags.add(const _Flag('Akun pemilik belum mengisi nomor telepon.'));
    }

    return _PageData(
      bottom: status == 'pending'
          ? _DecisionBar(
              busy: _busy,
              negativeLabel: 'Tolak',
              positiveLabel: 'Verifikasi',
              onNegative: () => _decide(false, name),
              onPositive: () => _decide(true, name),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            name,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: _StatusChip(
              _label(_organizerStatusLabel, status),
              _statusColor(status),
            ),
          ),
          const SizedBox(height: 14),
          if (status == 'pending') _FlagList(flags),
          _Section('Profil organisasi', [
            _InfoRow('Deskripsi', _s(org['description'])),
            _InfoRow('Email kontak', _s(org['contact_email'])),
            _InfoRow('Terdaftar', dateText(org['created_at'])),
          ]),
          _Section('Akun pemilik', [
            _InfoRow('Nama', _s(owner?['full_name'])),
            _InfoRow('Telepon', _s(owner?['phone'])),
          ]),
          _Section('Rekam jejak', [Text(_trackRecordText(data.record))]),
          if (status != 'pending' && '${org['review_note'] ?? ''}'.isNotEmpty)
            _Section('Keputusan sebelumnya', [
              _InfoRow('Catatan', _s(org['review_note'])),
              _InfoRow('Waktu', dateText(org['reviewed_at'])),
            ]),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _AsyncScaffold<_OrganizerReviewData>(
        title: 'Tinjau organizer',
        future: _future,
        builder: (context, data) => _page(data),
      );
}

// =============================================================================
// Laporan & pengaduan
// =============================================================================

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key, required this.api});
  final KoterApi api;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  late Future<List<Map<String, dynamic>>> _future = widget.api.reportsDetailed();

  void _reload() => setState(() => _future = widget.api.reportsDetailed());

  Future<void> _open(Map<String, dynamic> report, int sameEventCount) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ReportReviewScreen(
          api: widget.api,
          report: report,
          sameEventCount: sameEventCount,
        ),
      ),
    );
    if (changed == true && mounted) _reload();
  }

  static int _rank(String status) =>
      status == 'open' ? 0 : (status == 'reviewing' ? 1 : 2);

  @override
  Widget build(BuildContext context) =>
      _AsyncScaffold<List<Map<String, dynamic>>>(
        title: 'Laporan & pengaduan',
        future: _future,
        builder: (context, loaded) {
          if (loaded.isEmpty) {
            return const _PageData(body: EmptyMessage('Belum ada laporan.'));
          }
          final rows = [...loaded]..sort((a, b) {
              final byStatus =
                  _rank('${a['status']}').compareTo(_rank('${b['status']}'));
              if (byStatus != 0) return byStatus;
              return '${b['created_at']}'.compareTo('${a['created_at']}');
            });
          final perEvent = <String, int>{};
          for (final row in rows) {
            final eventId = '${row['event_id'] ?? ''}';
            if (eventId.isNotEmpty) {
              perEvent[eventId] = (perEvent[eventId] ?? 0) + 1;
            }
          }
          return _PageData(
            body: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                for (final row in rows)
                  Card(
                    child: ListTile(
                      isThreeLine: true,
                      onTap: () => _open(
                        row,
                        perEvent['${row['event_id'] ?? ''}'] ?? 1,
                      ),
                      title: Text(
                        _s(
                          _asMap(row['events'])?['title'],
                          'Laporan umum (tanpa event)',
                        ),
                      ),
                      subtitle: Text(
                        '${_s(row['reason'])}\n'
                        'Pelapor: ${_s(_asMap(row['profiles'])?['full_name'])} • '
                        '${dateText(row['created_at'])}',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: _StatusChip(
                        _label(_reportStatusLabel, row['status']),
                        _statusColor('${row['status']}'),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      );
}

class ReportReviewScreen extends StatefulWidget {
  const ReportReviewScreen({
    super.key,
    required this.api,
    required this.report,
    required this.sameEventCount,
  });
  final KoterApi api;
  final Map<String, dynamic> report;
  final int sameEventCount;

  @override
  State<ReportReviewScreen> createState() => _ReportReviewScreenState();
}

class _ReportReviewScreenState extends State<ReportReviewScreen> {
  bool _busy = false;

  Future<void> _decide(String status) async {
    final isFinal = status != 'reviewing';
    final note = await _askDecisionNote(
      context,
      title: switch (status) {
        'resolved' => 'Selesaikan laporan?',
        'dismissed' => 'Abaikan laporan?',
        _ => 'Tandai sedang ditinjau?',
      },
      helper: switch (status) {
        'resolved' =>
          'Gunakan bila laporan terbukti atau sudah ditindaklanjuti. '
              'Keputusan akhir tidak bisa diubah. Tindakan terhadap event '
              '(misalnya menurunkannya) belum otomatis.',
        'dismissed' =>
          'Gunakan bila laporan tidak berdasar. Keputusan akhir tidak bisa diubah.',
        _ => 'Laporan tetap terbuka dan bisa diputuskan nanti.',
      },
      confirmLabel: switch (status) {
        'resolved' => 'Selesaikan',
        'dismissed' => 'Abaikan',
        _ => 'Tandai ditinjau',
      },
      noteRequired: isFinal,
    );
    if (note == null || !mounted) return;
    setState(() => _busy = true);
    final ok = await _runDecision(
      context,
      () => widget.api.decideReport('${widget.report['id']}', status, note: note),
      'Status laporan diperbarui',
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final event = _asMap(report['events']);
    final reporter = _asMap(report['profiles']);
    final status = '${report['status']}';
    final open = status == 'open' || status == 'reviewing';

    final flags = <_Flag>[];
    if (event == null) {
      flags.add(const _Flag('Laporan tidak terkait event tertentu.'));
    } else {
      if (widget.sameEventCount >= 3) {
        flags.add(_Flag(
          'Event ini sudah dilaporkan ${widget.sameEventCount} kali.',
          severe: true,
        ));
      } else if (widget.sameEventCount == 2) {
        flags.add(const _Flag('Event ini dilaporkan 2 kali.'));
      }
      final eventStatus = '${event['status']}';
      if (eventStatus == 'rejected' || eventStatus == 'cancelled') {
        flags.add(_Flag(
          'Event sudah berstatus ${_label(_eventStatusLabel, eventStatus).toLowerCase()}.',
        ));
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Tinjau laporan')),
      bottomNavigationBar: open
          ? _DecisionBar(
              busy: _busy,
              negativeLabel: 'Abaikan',
              positiveLabel: 'Selesaikan',
              onNegative: () => _decide('dismissed'),
              onPositive: () => _decide('resolved'),
              extra: status == 'open'
                  ? Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _busy ? null : () => _decide('reviewing'),
                        child: const Text('Tandai sedang ditinjau'),
                      ),
                    )
                  : null,
            )
          : null,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: _StatusChip(
                _label(_reportStatusLabel, status),
                _statusColor(status),
              ),
            ),
            const SizedBox(height: 14),
            if (open) _FlagList(flags),
            _Section('Isi laporan', [
              Text(_s(report['reason'])),
              const SizedBox(height: 10),
              _InfoRow('Pelapor', _s(reporter?['full_name'])),
              _InfoRow('Dikirim', dateText(report['created_at'])),
            ]),
            _Section('Event yang dilaporkan', [
              if (event == null)
                const Text(
                  'Tidak ada event terkait.',
                  style: TextStyle(color: KoterColors.muted),
                )
              else ...[
                _InfoRow('Judul', _s(event['title'])),
                _InfoRow('Venue', _s(event['venue'])),
                _InfoRow('Waktu', dateText(event['starts_at'])),
                _InfoRow(
                  'Status event',
                  _label(_eventStatusLabel, event['status']),
                ),
                _InfoRow(
                  'Penyelenggara',
                  _s(_asMap(event['organizers'])?['legal_name']),
                ),
                _InfoRow('Jumlah laporan', '${widget.sameEventCount} untuk event ini'),
              ],
            ]),
            if (!open)
              _Section('Keputusan', [
                _InfoRow('Catatan', _s(report['review_note'])),
                _InfoRow('Waktu', dateText(report['reviewed_at'])),
              ]),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// Pengajuan refund
// =============================================================================

class RefundsScreen extends StatefulWidget {
  const RefundsScreen({super.key, required this.api});
  final KoterApi api;

  @override
  State<RefundsScreen> createState() => _RefundsScreenState();
}

class _RefundsScreenState extends State<RefundsScreen> {
  late Future<List<Map<String, dynamic>>> _future = widget.api.refundsDetailed();

  void _reload() => setState(() => _future = widget.api.refundsDetailed());

  Future<void> _open(Map<String, dynamic> refund) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RefundReviewScreen(api: widget.api, refund: refund),
      ),
    );
    if (changed == true && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) =>
      _AsyncScaffold<List<Map<String, dynamic>>>(
        title: 'Pengajuan refund',
        future: _future,
        builder: (context, rows) {
          if (rows.isEmpty) {
            return const _PageData(
              body: EmptyMessage('Tidak ada pengajuan refund yang menunggu.'),
            );
          }
          return _PageData(
            body: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                for (final row in rows) _card(row),
              ],
            ),
          );
        },
      );

  Widget _card(Map<String, dynamic> row) {
    final order = _asMap(row['orders']);
    final items = _asList(order?['order_items']);
    final eventTitle = items.isEmpty
        ? '-'
        : _s(_asMap(_asMap(items.first['ticket_types'])?['events'])?['title']);
    return Card(
      child: ListTile(
        isThreeLine: true,
        onTap: () => _open(row),
        title: Text(eventTitle),
        subtitle: Text(
          '${_s(_asMap(row['profiles'])?['full_name'])} • '
          'Order ${_shortId(row['order_id'])}\n'
          '${dateText(row['created_at'])}',
        ),
        trailing: Text(
          order == null ? '-' : money(order['total_idr']),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

class RefundReviewScreen extends StatefulWidget {
  const RefundReviewScreen({super.key, required this.api, required this.refund});
  final KoterApi api;
  final Map<String, dynamic> refund;

  @override
  State<RefundReviewScreen> createState() => _RefundReviewScreenState();
}

class _RefundReviewScreenState extends State<RefundReviewScreen> {
  bool _busy = false;

  Future<void> _decide(bool approve) async {
    final note = await _askDecisionNote(
      context,
      title: approve ? 'Setujui peninjauan refund?' : 'Tolak pengajuan refund?',
      helper: approve
          ? 'Persetujuan hanya mencatat hasil peninjauan. Pengembalian dana '
              'dan pembatalan tiket belum diproses otomatis oleh sistem.'
          : 'Alasan ini akan terlihat oleh pembeli.',
      confirmLabel: approve ? 'Setujui' : 'Tolak pengajuan',
      noteRequired: !approve,
    );
    if (note == null || !mounted) return;
    setState(() => _busy = true);
    final ok = await _runDecision(
      context,
      () => widget.api.decideRefund('${widget.refund['id']}', approve, note: note),
      approve ? 'Pengajuan disetujui' : 'Pengajuan ditolak',
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final refund = widget.refund;
    final buyer = _asMap(refund['profiles']);
    final order = _asMap(refund['orders']);
    final payment = _asMap(order?['payments']);
    final items = _asList(order?['order_items']);

    var usedTickets = 0;
    var totalTickets = 0;
    var eventPassed = false;
    for (final item in items) {
      for (final ticket in _asList(item['tickets'])) {
        totalTickets++;
        if ('${ticket['status']}' == 'used') usedTickets++;
      }
      final event = _asMap(_asMap(item['ticket_types'])?['events']);
      final start = DateTime.tryParse('${event?['starts_at'] ?? ''}');
      if (start != null && start.isBefore(DateTime.now())) eventPassed = true;
    }

    final flags = <_Flag>[];
    if (order == null) {
      flags.add(const _Flag('Data pesanan tidak ditemukan.', severe: true));
    } else if ('${order['status']}' != 'paid') {
      flags.add(_Flag(
        'Status pesanan "${_label(_orderStatusLabel, order['status'])}", bukan "Dibayar".',
        severe: true,
      ));
    }
    if (payment == null || '${payment['status']}' != 'succeeded') {
      flags.add(const _Flag('Pembayaran tidak tercatat berhasil.', severe: true));
    }
    if (usedTickets > 0) {
      flags.add(_Flag(
        '$usedTickets dari $totalTickets tiket sudah digunakan untuk check-in.',
        severe: true,
      ));
    }
    if (eventPassed) {
      flags.add(const _Flag('Tanggal event sudah lewat.'));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Tinjau refund')),
      bottomNavigationBar: _DecisionBar(
        busy: _busy,
        negativeLabel: 'Tolak',
        positiveLabel: 'Setujui',
        onNegative: () => _decide(false),
        onPositive: () => _decide(true),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _FlagList(flags),
            _Section('Alasan pembeli', [Text(_s(refund['reason']))]),
            _Section('Pengajuan', [
              _InfoRow('Pembeli', _s(buyer?['full_name'])),
              _InfoRow('Telepon', _s(buyer?['phone'])),
              _InfoRow('Diajukan', dateText(refund['created_at'])),
            ]),
            _Section('Pesanan', [
              _InfoRow('ID order', _s(refund['order_id'])),
              _InfoRow(
                'Status',
                order == null ? '-' : _label(_orderStatusLabel, order['status']),
              ),
              _InfoRow('Total', order == null ? '-' : money(order['total_idr'])),
              _InfoRow(
                'Dipesan',
                order == null ? '-' : dateText(order['created_at']),
              ),
              _InfoRow(
                'Pembayaran',
                payment == null
                    ? 'Tidak tercatat'
                    : '${_label(_paymentStatusLabel, payment['status'])} • '
                        '${_s(payment['provider'])}',
              ),
            ]),
            _Section('Tiket dipesan', [
              if (items.isEmpty)
                const Text(
                  'Tidak ada item.',
                  style: TextStyle(color: KoterColors.muted),
                ),
              for (final item in items) ...[
                Text(
                  _s(_asMap(_asMap(item['ticket_types'])?['events'])?['title']),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${_s(_asMap(item['ticket_types'])?['name'])} × ${item['quantity']} '
                  '@ ${money(item['unit_price_idr'])}',
                ),
                for (final ticket in _asList(item['tickets']))
                  Text(
                    '${_s(ticket['public_number'])} • '
                    '${'${ticket['status']}' == 'used' ? 'sudah dipakai' : _s(ticket['status'])}',
                    style: const TextStyle(color: KoterColors.muted, fontSize: 13),
                  ),
                const SizedBox(height: 8),
              ],
            ]),
            const Text(
              'Persetujuan hanya mencatat hasil peninjauan. Pengembalian dana dan '
              'pembatalan tiket belum diproses otomatis oleh sistem.',
              style: TextStyle(color: KoterColors.muted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// Transaksi
// =============================================================================

class AdminTransactionsView extends StatefulWidget {
  const AdminTransactionsView({super.key, required this.api});
  final KoterApi api;

  @override
  State<AdminTransactionsView> createState() => _AdminTransactionsViewState();
}

class _AdminTransactionsViewState extends State<AdminTransactionsView> {
  late final Future<List<Map<String, dynamic>>> _future =
      widget.api.transactionsDetailed();

  @override
  Widget build(BuildContext context) => KoterAsync<List<Map<String, dynamic>>>(
        future: _future,
        empty: 'Belum ada transaksi.',
        builder: (context, orders) => ListView(
          padding: const EdgeInsets.all(12),
          children: [
            for (final order in orders)
              Card(
                child: ListTile(
                  isThreeLine: true,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TransactionDetailScreen(order: order),
                    ),
                  ),
                  title: Text(_eventTitleOf(order)),
                  subtitle: Text(
                    '${_s(_asMap(order['profiles'])?['full_name'])} • '
                    'Order ${_shortId(order['id'])}\n'
                    '${_label(_orderStatusLabel, order['status'])} • '
                    '${dateText(order['created_at'])}',
                  ),
                  trailing: Text(
                    money(order['total_idr']),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
          ],
        ),
      );

  static String _eventTitleOf(Map<String, dynamic> order) {
    final items = _asList(order['order_items']);
    if (items.isEmpty) return 'Pesanan tanpa item';
    final first = _s(_asMap(_asMap(items.first['ticket_types'])?['events'])?['title']);
    return items.length > 1 ? '$first +${items.length - 1} item' : first;
  }
}

class TransactionDetailScreen extends StatelessWidget {
  const TransactionDetailScreen({super.key, required this.order});
  final Map<String, dynamic> order;

  @override
  Widget build(BuildContext context) {
    final buyer = _asMap(order['profiles']);
    final payment = _asMap(order['payments']);
    final items = _asList(order['order_items']);
    final status = '${order['status']}';

    final flags = <_Flag>[];
    if (status == 'paid' && (payment == null || '${payment['status']}' != 'succeeded')) {
      flags.add(const _Flag(
        'Pesanan berstatus Dibayar, tetapi pembayaran tidak tercatat berhasil.',
        severe: true,
      ));
    }
    if (payment != null &&
        '${payment['status']}' == 'succeeded' &&
        '${payment['amount_idr']}' != '${order['total_idr']}') {
      flags.add(const _Flag(
        'Nominal pembayaran berbeda dari total pesanan.',
        severe: true,
      ));
    }
    if (status == 'pending') {
      final expires = DateTime.tryParse('${order['expires_at']}');
      if (expires != null && expires.isBefore(DateTime.now())) {
        flags.add(const _Flag('Reservasi sudah melewati batas waktu pembayaran.'));
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Detail transaksi')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              money(order['total_idr']),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: _StatusChip(
                _label(_orderStatusLabel, status),
                _statusColor(status),
              ),
            ),
            const SizedBox(height: 14),
            if (flags.isNotEmpty) _FlagList(flags),
            _Section('Pesanan', [
              _InfoRow('ID order', _s(order['id'])),
              _InfoRow('Dibuat', dateText(order['created_at'])),
              _InfoRow('Batas bayar', dateText(order['expires_at'])),
            ]),
            _Section('Pembeli', [
              _InfoRow('Nama', _s(buyer?['full_name'])),
              _InfoRow('Telepon', _s(buyer?['phone'])),
            ]),
            _Section('Tiket', [
              for (final item in items) ...[
                Text(
                  _s(_asMap(_asMap(item['ticket_types'])?['events'])?['title']),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${_s(_asMap(item['ticket_types'])?['name'])} × ${item['quantity']} '
                  '@ ${money(item['unit_price_idr'])}',
                ),
                const SizedBox(height: 8),
              ],
            ]),
            _Section('Pembayaran', [
              if (payment == null)
                const Text(
                  'Belum ada data pembayaran.',
                  style: TextStyle(color: KoterColors.muted),
                )
              else ...[
                _InfoRow(
                  'Status',
                  _label(_paymentStatusLabel, payment['status']),
                ),
                _InfoRow('Metode', _s(payment['provider'])),
                _InfoRow('Referensi', _s(payment['provider_reference'])),
                _InfoRow('Nominal', money(payment['amount_idr'])),
                _InfoRow(
                  'Selesai',
                  payment['settled_at'] == null
                      ? '-'
                      : dateText(payment['settled_at']),
                ),
              ],
            ]),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// Audit log
// =============================================================================

class AuditLogScreen extends StatefulWidget {
  const AuditLogScreen({super.key, required this.api});
  final KoterApi api;

  @override
  State<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends State<AuditLogScreen> {
  late final Future<List<Map<String, dynamic>>> _future =
      widget.api.auditLogsDetailed();

  static List<String> _lines(Map<String, dynamic> details) {
    final lines = <String>[];
    void add(String label, dynamic value) {
      final text = '${value ?? ''}'.trim();
      if (text.isNotEmpty) lines.add('$label: $text');
    }

    add('Event', details['title'] ?? details['event_title']);
    add('Organizer', details['organizer'] ?? details['legal_name']);
    if (details['order_id'] != null) add('Order', _shortId(details['order_id']));
    final amount = details['amount_idr'] ?? details['amount'];
    if (amount != null) add('Nominal', money(amount));
    if (details['status'] != null) {
      add('Status', _label(_reportStatusLabel, details['status']));
    }
    add('Alasan/catatan', details['note']);
    return lines;
  }

  @override
  Widget build(BuildContext context) => KoterPage(
        title: 'Audit log',
        child: KoterAsync<List<Map<String, dynamic>>>(
          future: _future,
          empty: 'Belum ada aktivitas tercatat.',
          builder: (context, rows) => ListView(
            padding: const EdgeInsets.all(12),
            children: [
              for (final row in rows) _entry(row),
            ],
          ),
        ),
      );

  Widget _entry(Map<String, dynamic> row) {
    final actor = _asMap(row['profiles']);
    final lines = _lines(_asMap(row['details']) ?? <String, dynamic>{});
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _label(_auditOperationLabel, row['operation']),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              '${_s(actor?['full_name'], 'Sistem')} • ${dateText(row['created_at'])}',
              style: const TextStyle(color: KoterColors.muted, fontSize: 12),
            ),
            if (lines.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '${_s(row['entity_type'])} • ID ${_shortId(row['entity_id'])}',
                  style: const TextStyle(color: KoterColors.muted, fontSize: 13),
                ),
              )
            else
              for (final line in lines)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(line),
                ),
          ],
        ),
      ),
    );
  }
}