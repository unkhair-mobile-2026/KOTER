import 'package:supabase_flutter/supabase_flutter.dart';

/// A read-only gateway for published event records.
class SupabaseEventsRepository {
  const SupabaseEventsRepository(this._client);
  final SupabaseClient _client;

  Future<List<Map<String, dynamic>>> fetchPublishedEvents() async {
    final rows = await _client
        .from('events')
        .select('id,title,description,venue,address,starts_at,ends_at,poster_path,status')
        .eq('status', 'published')
        .order('starts_at', ascending: true);
    return List<Map<String, dynamic>>.from(rows);
  }
}
