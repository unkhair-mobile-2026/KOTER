
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_bootstrap.dart';

final apiProvider = Provider<KoterApi>(
  (ref) => KoterApi(Supabase.instance.client),
);

class KoterApi {
  KoterApi(this.client);

  final SupabaseClient client;

  // ============================================================
  // AUTHENTICATION & USER
  // ============================================================

  User? get user => client.auth.currentUser;

  String get uid => user?.id ?? '';

  bool get configured => SupabaseBootstrap.configured;

  Future<Map<String, dynamic>> profile() async {
    return Map<String, dynamic>.from(
      await client
          .from('profiles')
          .select()
          .eq('id', uid)
          .single(),
    );
  }

  Future<Map<String, dynamic>?> myOrganizer() async {
    final data = await client
        .from('organizers')
        .select()
        .eq('owner_id', uid)
        .maybeSingle();

    return data == null
        ? null
        : Map<String, dynamic>.from(data);
  }

  Future<void> updateProfile(
    String name,
    String phone,
  ) async {
    await client.rpc(
      'update_my_profile',
      params: {
        'p_name': name,
        'p_phone': phone,
      },
    );
  }

  Future<void> applyOrganizer(
    String name,
    String email,
    String description,
  ) async {
    await client.rpc(
      'apply_as_organizer',
      params: {
        'p_name': name,
        'p_email': email,
        'p_description': description,
      },
    );
  }

  Future<void> signOut() async {
    await client.auth.signOut();
  }

  // ============================================================
  // EVENTS
  // ============================================================

  Future<List<Map<String, dynamic>>> events({
    String? status,
    bool mine = false,
  }) async {
    if (mine) {
      final org = await myOrganizer();

      if (org == null) return [];

      final rows = await client
          .from('events')
          .select('*,ticket_types(*)')
          .eq('organizer_id', org['id'])
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(rows);
    }

    final rows = await client
        .from('events')
        .select('*,ticket_types(*)')
        .eq('status', status ?? 'published')
        .order('starts_at');

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> categories() async {
    final rows = await client
        .from('event_categories')
        .select()
        .order('name');

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<String> createEvent({
    required String title,
    required String description,
    required String venue,
    required String address,
    required DateTime starts,
    required DateTime ends,
    String? categoryId,
    String? posterPath,
  }) async {
    return (await client.rpc(
      'organizer_create_event',
      params: {
        'p_title': title,
        'p_description': description,
        'p_venue': venue,
        'p_address': address,
        'p_starts_at': starts.toUtc().toIso8601String(),
        'p_ends_at': ends.toUtc().toIso8601String(),
        'p_category_id': categoryId,
        'p_poster_path': posterPath,
      },
    )) as String;
  }

  Future<void> editEvent(
    String id, {
    required String title,
    required String description,
    required String venue,
    required String address,
    required DateTime starts,
    required DateTime ends,
  }) async {
    await client.rpc(
      'organizer_update_event',
      params: {
        'p_event_id': id,
        'p_title': title,
        'p_description': description,
        'p_venue': venue,
        'p_address': address,
        'p_starts_at': starts.toUtc().toIso8601String(),
        'p_ends_at': ends.toUtc().toIso8601String(),
      },
    );
  }

  Future<void> submitEvent(String id) async {
    await client.rpc(
      'organizer_submit_event',
      params: {
        'p_event_id': id,
      },
    );
  }

  // ============================================================
  // TICKET TYPES
  // ============================================================

  Future<void> addTicketType(
    String eventId,
    String name,
    int price,
    int capacity,
  ) async {
    await client.rpc(
      'organizer_add_ticket_type',
      params: {
        'p_event_id': eventId,
        'p_name': name,
        'p_price_idr': price,
        'p_capacity': capacity,
      },
    );
  }

  // ============================================================
  // CUSTOMER ORDERS
  // ============================================================

  Future<String> createOrder(
    String typeId,
    int quantity,
  ) async {
    return (await client.rpc(
      'create_ticket_order',
      params: {
        'p_ticket_type_id': typeId,
        'p_quantity': quantity,
      },
    )) as String;
  }

  Future<List<Map<String, dynamic>>> myOrders() async {
    final rows = await client
        .from('orders')
        .select(
          '*,order_items(*,ticket_types(name,events(title)))',
        )
        .eq('buyer_id', uid)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> myTickets() async {
    final rows = await client.rpc('my_tickets');

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> cancelOrder(String id) async {
    await client.rpc(
      'cancel_pending_order',
      params: {
        'p_order_id': id,
      },
    );
  }

  // ============================================================
  // MANUAL PAYMENT: QRIS & BANK BRI
  // ============================================================

  /// Upload bukti pembayaran dan mengirimkan data pembayaran
  /// ke Supabase untuk menunggu pemeriksaan Admin.
  ///
  /// Metode pembayaran:
  /// - QRIS
  /// - BRI
  ///
  /// Membutuhkan:
  /// - Storage bucket: payment-proofs
  /// - RPC: submit_payment_proof
  /// - Kolom database sesuai parameter RPC.
  Future<void> submitPaymentProof({
    required String orderId,
    required Uint8List fileBytes,
    required String fileName,
    required String senderName,
    required DateTime paymentDate,
    required String paymentMethod,
    String? referenceNumber,
  }) async {
    // Pastikan pengguna sudah login.
    if (uid.isEmpty) {
      throw Exception(
        'Silakan login terlebih dahulu.',
      );
    }

    // Validasi bukti pembayaran.
    if (fileBytes.isEmpty) {
      throw Exception(
        'Bukti pembayaran tidak boleh kosong.',
      );
    }

    if (fileBytes.length > 5 * 1024 * 1024) {
      throw Exception(
        'Ukuran bukti pembayaran maksimal 5 MB.',
      );
    }

    // Validasi metode pembayaran.
    if (!['QRIS', 'BRI'].contains(paymentMethod)) {
      throw Exception(
        'Metode pembayaran tidak valid.',
      );
    }

    // Validasi ekstensi gambar.
    final extension = fileName
        .toLowerCase()
        .split('.')
        .last;

    final String contentType;

    switch (extension) {
      case 'png':
        contentType = 'image/png';
        break;

      case 'jpg':
      case 'jpeg':
        contentType = 'image/jpeg';
        break;

      default:
        throw Exception(
          'Format gambar harus JPG, JPEG, atau PNG.',
        );
    }

    // Nama file dibuat unik.
    final safeFileName =
        '${DateTime.now().millisecondsSinceEpoch}.$extension';

    // Lokasi file di private Storage.
    final path = '$uid/$orderId/$safeFileName';

    // Upload bukti pembayaran.
    await client.storage
        .from('payment-proofs')
        .uploadBinary(
          path,
          fileBytes,
          fileOptions: FileOptions(
            contentType: contentType,
            upsert: false,
          ),
        );

    try {
      // Simpan informasi pembayaran melalui RPC.
      await client.rpc(
        'submit_payment_proof',
        params: {
          'p_order_id': orderId,
          'p_proof_path': path,
          'p_sender_name': senderName,
          'p_payment_date':
              paymentDate.toIso8601String(),
          'p_reference_number':
              (referenceNumber == null ||
                      referenceNumber.trim().isEmpty)
                  ? null
                  : referenceNumber.trim(),
          'p_payment_method': paymentMethod,
        },
      );
    } catch (e) {
      // Hapus file apabila penyimpanan database gagal.
      try {
        await client.storage
            .from('payment-proofs')
            .remove([path]);
      } catch (_) {
        // Jika penghapusan gagal, file perlu
        // dibersihkan melalui proses backend.
      }

      rethrow;
    }
  }

  // ============================================================
  // NOTIFICATIONS
  // ============================================================

  Future<List<Map<String, dynamic>>> notifications() async {
    final rows = await client
        .from('notifications')
        .select()
        .eq('user_id', uid)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows);
  }

  // ============================================================
  // FAVORITES
  // ============================================================

  Future<List<Map<String, dynamic>>> favorites() async {
    final rows = await client
        .from('favorites')
        .select('event_id,events(title,venue,starts_at)')
        .eq('user_id', uid);

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> favorite(
    String eventId,
    bool add,
  ) async {
    if (add) {
      await client.from('favorites').insert({
        'user_id': uid,
        'event_id': eventId,
      });
    } else {
      await client
          .from('favorites')
          .delete()
          .eq('event_id', eventId)
          .eq('user_id', uid);
    }
  }

  // ============================================================
  // ORGANIZER
  // ============================================================

  Future<String> checkIn(String token) async {
    return (await client.rpc(
      'organizer_check_in',
      params: {
        'p_qr_token': token,
      },
    )) as String;
  }

  Future<Map<String, dynamic>> organizerStats() async {
    return Map<String, dynamic>.from(
      await client.rpc('organizer_stats'),
    );
  }

  Future<List<Map<String, dynamic>>> salesReport() async {
    final rows = await client.rpc(
      'organizer_sales_report',
    );

    return List<Map<String, dynamic>>.from(rows);
  }

  // ============================================================
  // ADMIN DASHBOARD
  // ============================================================

  Future<Map<String, dynamic>> adminStats() async {
    return Map<String, dynamic>.from(
      await client.rpc('admin_stats'),
    );
  }

  Future<List<Map<String, dynamic>>> pendingEvents() async {
    final rows = await client
        .from('events')
        .select('*,organizers(legal_name)')
        .eq('status', 'pending')
        .order('created_at');

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> organizers() async {
    final rows = await client
        .from('organizers')
        .select()
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> users() async {
    final rows = await client
        .from('profiles')
        .select()
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> transactions() async {
    final rows = await client
        .from('orders')
        .select('*,payments(*)')
        .order('created_at', ascending: false)
        .limit(100);

    return List<Map<String, dynamic>>.from(rows);
  }

  // ============================================================
  // ADMIN REVIEW
  // ============================================================

  Future<void> reviewOrganizer(
    String id,
    bool approve,
  ) async {
    await client.rpc(
      'admin_review_organizer',
      params: {
        'p_id': id,
        'p_approve': approve,
      },
    );
  }

  Future<void> reviewEvent(
    String id,
    bool approve,
  ) async {
    await client.rpc(
      'admin_review_event',
      params: {
        'p_event_id': id,
        'p_approve': approve,
      },
    );
  }

  // ============================================================
  // REPORT EVENTS
  // ============================================================

  Future<void> reportEvent(
    String eventId,
    String reason,
  ) async {
    await client.from('reports').insert({
      'reporter_id': uid,
      'event_id': eventId,
      'reason': reason,
    });
  }

  // ============================================================
  // REFUNDS
  // ============================================================

  Future<void> requestRefund(
    String id,
    String reason,
  ) async {
    await client.rpc(
      'request_refund',
      params: {
        'p_order_id': id,
        'p_reason': reason,
      },
    );
  }

  Future<List<Map<String, dynamic>>> refunds() async {
    final rows = await client
        .from('refund_requests')
        .select()
        .eq('status', 'pending');

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> reviewRefund(
    String id,
    bool approved,
  ) async {
    await client.rpc(
      'admin_review_refund',
      params: {
        'p_refund_id': id,
        'p_approve': approved,
      },
    );
  }

  // ============================================================
  // ADMIN ACCOUNT MANAGEMENT
  // ============================================================

  Future<void> setAccountActive(
    String id,
    bool enabled,
  ) async {
    await client.rpc(
      'admin_set_account_active',
      params: {
        'p_user_id': id,
        'p_active': enabled,
      },
    );
  }

  // ============================================================
  // ADMIN EVENT CATEGORIES
  // ============================================================

  Future<void> addCategory(
    String name,
    String slug,
  ) async {
    await client.rpc(
      'admin_add_category',
      params: {
        'p_name': name,
        'p_slug': slug,
      },
    );
  }

  // ============================================================
  // ADMIN SERVICE FEE
  // ============================================================

  Future<void> setServiceFee(int amount) async {
    await client.rpc(
      'admin_set_service_fee',
      params: {
        'p_fee_idr': amount,
      },
    );
  }

  // ============================================================
  // ADMIN REPORTS
  // ============================================================

  Future<List<Map<String, dynamic>>> reports() async {
    final rows = await client
        .from('reports')
        .select()
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows);
  }

  // ============================================================
  // AUDIT LOGS
  // ============================================================

  Future<List<Map<String, dynamic>>> auditLogs() async {
    final rows = await client
        .from('audit_logs')
        .select()
        .order('created_at', ascending: false)
        .limit(100);

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> reviewReport(
    String id,
    String status,
  ) async {
    await client.rpc(
      'admin_review_report',
      params: {
        'p_report_id': id,
        'p_status': status,
      },
    );
  }
}
