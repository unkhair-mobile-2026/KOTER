import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_bootstrap.dart';
final apiProvider = Provider<KoterApi>((ref) => KoterApi(Supabase.instance.client));
class KoterApi {
  KoterApi(this.client);
  final SupabaseClient client;
  User? get user => client.auth.currentUser;
  String get uid => user?.id ?? '';
  Future<Map<String,
  dynamic>> profile() async => Map<String,
      dynamic>.from(await client.from('profiles').select().eq('id',
  uid).single());
  Future<Map<String,
  dynamic>?> myOrganizer() async {
      final data = await client.from('organizers').select().eq('owner_id',
    uid).maybeSingle();
    return data == null ? null : Map<String,
    dynamic>.from(data);
  }
  Future<List<Map<String,
    dynamic>>> events({
      String? status,
      bool mine = false
  }) async {
    if(mine) {
      final org = await myOrganizer();
      if(org == null) return[];
        final rows = await client.from('events').select('*,ticket_types(*)').eq('organizer_id',
        org['id']).order('created_at',
      ascending:false);
      return List<Map<String,
      dynamic>>.from(rows);
    }
      final rows = await client.from('events').select('*,ticket_types(*)').eq('status',
    status ?? 'published').order('starts_at');
    return List<Map<String,
    dynamic>>.from(rows);
  }
  Future<List<Map<String,
  dynamic>>> categories() async => List<Map<String,
  dynamic>>.from(await client.from('event_categories').select().order('name'));
  Future<List<Map<String,
  dynamic>>> myOrders() async => List<Map<String,
      dynamic>>.from(await client.from('orders').select('*,order_items(*,ticket_types(name,events(title)))').eq(
      'buyer_id',
      uid).order('created_at',
  ascending:false));
  Future<List<Map<String,
  dynamic>>> myTickets() async => List<Map<String,
  dynamic>>.from(await client.rpc('my_tickets'));
  Future<List<Map<String,
  dynamic>>> notifications() async => List<Map<String,
      dynamic>>.from(await client.from('notifications').select().eq('user_id',
      uid).order('created_at',
  ascending:false));
  Future<List<Map<String,
  dynamic>>> favorites() async => List<Map<String,
      dynamic>>.from(await client.from('favorites').select('event_id,events(title,venue,starts_at)').eq(
      'user_id',
  uid));
    Future<void> favorite(String eventId,
  bool add) async {
    if(add){
        await client.from('favorites').insert({
          'user_id':uid,
          'event_id':eventId
      });
    } else {
        await client.from('favorites').delete().eq('event_id',
        eventId).eq('user_id',
      uid);
    }
  }
    Future<void> updateProfile(String name,
  String phone) async {
      await client.rpc('update_my_profile',
      params:{
        'p_name':name,
        'p_phone':phone
    });
  }
    Future<void> applyOrganizer(String name,
    String email,
  String description) async {
      await client.rpc('apply_as_organizer',
      params:{
        'p_name':name,
        'p_email':email,
        'p_description':description
    });
  }
    Future<String> createEvent({
      required String title,
      required String description,
      required String venue,
      required String address,
      required DateTime starts,
      required DateTime ends,
      String? categoryId,
      String? posterPath
      }) async =>(await client.rpc('organizer_create_event',
      params:{
        'p_title':title,
        'p_description':description,
        'p_venue':venue,
        'p_address':address,
        'p_starts_at':starts.toUtc().toIso8601String(),
        'p_ends_at':ends.toUtc().toIso8601String(),
        'p_category_id':categoryId,
        'p_poster_path':posterPath
  })) as String;
    Future<void> editEvent(String id,
    {
      required String title,
      required String description,
      required String venue,
      required String address,
      required DateTime starts,
      required DateTime ends
  }) async {
      await client.rpc('organizer_update_event',
      params:{
        'p_event_id':id,
        'p_title':title,
        'p_description':description,
        'p_venue':venue,
        'p_address':address,
        'p_starts_at':starts.toUtc().toIso8601String(),
        'p_ends_at':ends.toUtc().toIso8601String()
    });
  }
    Future<void> addTicketType(String eventId,
    String name,
    int price,
  int capacity) async {
      await client.rpc('organizer_add_ticket_type',
      params:{
        'p_event_id':eventId,
        'p_name':name,
        'p_price_idr':price,
        'p_capacity':capacity
    });
  }
  Future<void> submitEvent(String id) async {
      await client.rpc('organizer_submit_event',
      params:{
        'p_event_id':id
    });
  }
    Future<String> createOrder(String typeId,
      int quantity) async =>(await client.rpc('create_ticket_order',
      params:{
        'p_ticket_type_id':typeId,
        'p_quantity':quantity
  })) as String;
      Future<int> paySimulation(String orderId) async =>(await client.rpc('simulate_ticket_payment',
      params:{
        'p_order_id':orderId
  })) as int;
      Future<String> checkIn(String token) async =>(await client.rpc('organizer_check_in',
      params:{
        'p_qr_token':token
  })) as String;
  Future<Map<String,
  dynamic>> organizerStats() async => Map<String,
  dynamic>.from(await client.rpc('organizer_stats'));
  Future<Map<String,
  dynamic>> adminStats() async => Map<String,
  dynamic>.from(await client.rpc('admin_stats'));
  Future<List<Map<String,
  dynamic>>> pendingEvents() async => List<Map<String,
      dynamic>>.from(await client.from('events').select('*,organizers(legal_name)').eq('status',
  'pending').order('created_at'));
  Future<List<Map<String,
  dynamic>>> organizers() async => List<Map<String,
      dynamic>>.from(await client.from('organizers').select().order('created_at',
  ascending:false));
  Future<List<Map<String,
  dynamic>>> users() async => List<Map<String,
      dynamic>>.from(await client.from('profiles').select().order('created_at',
  ascending:false));
  Future<List<Map<String,
  dynamic>>> transactions() async => List<Map<String,
      dynamic>>.from(await client.from('orders').select('*,payments(*)').order('created_at',
  ascending:false).limit(100));
    Future<void> reviewOrganizer(String id,
  bool approve) async {
      await client.rpc('admin_review_organizer',
      params:{
        'p_id':id,
        'p_approve':approve
    });
  }
    Future<void> reviewEvent(String id,
  bool approve) async {
      await client.rpc('admin_review_event',
      params:{
        'p_event_id':id,
        'p_approve':approve
    });
  }
  Future<void> simulationEnabled(bool enabled) async {
      await client.rpc('admin_set_simulation',
      params:{
        'p_enabled':enabled
    });
  }
    Future<void> reportEvent(String eventId,
  String reason) async {
      await client.from('reports').insert({
        'reporter_id':uid,
        'event_id':eventId,
        'reason':reason
    });
  }
  Future<List<Map<String,
  dynamic>>> salesReport() async => List<Map<String,
  dynamic>>.from(await client.rpc('organizer_sales_report'));
  Future<void> cancelOrder(String id) async {
      await client.rpc('cancel_pending_order',
      params:{
        'p_order_id':id
    });
  }
    Future<void> requestRefund(String id,
  String reason) async {
      await client.rpc('request_refund',
      params:{
        'p_order_id':id,
        'p_reason':reason
    });
  }
  Future<List<Map<String,
  dynamic>>> refunds() async => List<Map<String,
      dynamic>>.from(await client.from('refund_requests').select().eq('status',
  'pending'));
    Future<void> reviewRefund(String id,
  bool approved) async {
      await client.rpc('admin_review_refund',
      params:{
        'p_refund_id':id,
        'p_approve':approved
    });
  }
    Future<void> setAccountActive(String id,
  bool enabled) async {
      await client.rpc('admin_set_account_active',
      params:{
        'p_user_id':id,
        'p_active':enabled
    });
  }
    Future<void> addCategory(String name,
  String slug) async {
      await client.rpc('admin_add_category',
      params:{
        'p_name':name,
        'p_slug':slug
    });
  }
  Future<void> setServiceFee(int amount) async {
      await client.rpc('admin_set_service_fee',
      params:{
        'p_fee_idr':amount
    });
  }
  Future<List<Map<String,
  dynamic>>> reports() async => List<Map<String,
      dynamic>>.from(await client.from('reports').select().order('created_at',
  ascending:false));
  Future<List<Map<String,
  dynamic>>> auditLogs() async => List<Map<String,
      dynamic>>.from(await client.from('audit_logs').select().order('created_at',
  ascending:false).limit(100));
    Future<void> reviewReport(String id,
  String status) async {
      await client.rpc('admin_review_report',
      params:{
        'p_report_id':id,
        'p_status':status
    });
  }
  Future<void> signOut() async {
    await client.auth.signOut();
  }
  bool get configured => SupabaseBootstrap.configured;
}
