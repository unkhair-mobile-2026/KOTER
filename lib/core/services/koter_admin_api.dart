import 'koter_api.dart';

/// Query dan aksi admin yang menampilkan data lengkap sebelum keputusan diambil.
///
/// Sengaja dipisah dari koter_api.dart (extension, bukan perubahan class) agar
/// tidak bentrok dengan perubahan lain pada file tersebut.
extension KoterAdminApi on KoterApi {
  /// Event lengkap untuk ditinjau: organizer, kategori, dan semua tipe tiket.
  Future<Map<String, dynamic>> eventForReview(String id) async {
    final row = await client
        .from('events')
        .select(
          '*, organizers(id, legal_name, contact_email, status, description), '
          'event_categories(name), ticket_types(name, price_idr, capacity)',
        )
        .eq('id', id)
        .single();
    return Map<String, dynamic>.from(row);
  }

  /// Organizer lengkap dengan nama dan telepon akun pemiliknya.
  Future<Map<String, dynamic>> organizerForReview(String id) async {
    final row = await client
        .from('organizers')
        .select('*, profiles(full_name, phone)')
        .eq('id', id)
        .single();
    return Map<String, dynamic>.from(row);
  }

  /// Jumlah event milik organizer per status, misalnya {published: 3, rejected: 1}.
  Future<Map<String, int>> organizerTrackRecord(String organizerId) async {
    final rows = List<Map<String, dynamic>>.from(
      await client.from('events').select('status').eq('organizer_id', organizerId),
    );
    final counts = <String, int>{};
    for (final row in rows) {
      final status = '${row['status']}';
      counts[status] = (counts[status] ?? 0) + 1;
    }
    return counts;
  }

  /// Semua laporan beserta event yang dilaporkan dan nama pelapor.
  Future<List<Map<String, dynamic>>> reportsDetailed() async {
    final rows = await client
        .from('reports')
        .select(
          '*, events(id, title, venue, starts_at, status, organizers(legal_name)), '
          'profiles!reporter_id(full_name)',
        )
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  /// Pengajuan refund yang menunggu keputusan, lengkap dengan pesanan,
  /// pembayaran, item tiket, dan status check-in tiket.
  Future<List<Map<String, dynamic>>> refundsDetailed() async {
    final rows = await client
        .from('refund_requests')
        .select(
          '*, profiles!buyer_id(full_name, phone), '
          'orders(id, total_idr, status, created_at, '
          'payments(status, provider, settled_at), '
          'order_items(quantity, unit_price_idr, '
          'ticket_types(name, events(title, starts_at)), '
          'tickets(public_number, status, checked_in_at)))',
        )
        .eq('status', 'pending')
        .order('created_at');
    return List<Map<String, dynamic>>.from(rows);
  }

  /// 100 transaksi terbaru lengkap dengan pembeli, item, dan pembayaran.
  Future<List<Map<String, dynamic>>> transactionsDetailed() async {
    final rows = await client
        .from('orders')
        .select(
          '*, profiles!buyer_id(full_name, phone), '
          'payments(status, provider, provider_reference, amount_idr, settled_at), '
          'order_items(quantity, unit_price_idr, '
          'ticket_types(name, events(title, starts_at)))',
        )
        .order('created_at', ascending: false)
        .limit(100);
    return List<Map<String, dynamic>>.from(rows);
  }

  /// 100 entri audit log terbaru dengan nama admin pelaku.
  Future<List<Map<String, dynamic>>> auditLogsDetailed() async {
    final rows = await client
        .from('audit_logs')
        .select('*, profiles!actor_id(full_name)')
        .order('created_at', ascending: false)
        .limit(100);
    return List<Map<String, dynamic>>.from(rows);
  }

  // Keputusan dengan catatan. Aturan "alasan wajib saat menolak" ditegakkan
  // oleh database (migrasi 008), layar hanya membantu mengisinya.

  Future<void> decideEvent(String id, bool approve, {String? note}) async {
    await client.rpc('admin_review_event', params: {
      'p_event_id': id,
      'p_approve': approve,
      'p_note': note,
    });
  }

  Future<void> decideOrganizer(String id, bool approve, {String? note}) async {
    await client.rpc('admin_review_organizer', params: {
      'p_id': id,
      'p_approve': approve,
      'p_note': note,
    });
  }

  Future<void> decideRefund(String id, bool approve, {String? note}) async {
    await client.rpc('admin_review_refund', params: {
      'p_refund_id': id,
      'p_approve': approve,
      'p_note': note,
    });
  }

  Future<void> decideReport(String id, String status, {String? note}) async {
    await client.rpc('admin_review_report', params: {
      'p_report_id': id,
      'p_status': status,
      'p_note': note,
    });
  }
}