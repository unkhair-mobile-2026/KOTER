import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Keys are supplied at build time. Never embed a service-role key here.
class SupabaseBootstrap {
  const SupabaseBootstrap._();

  static const url = String.fromEnvironment('SUPABASE_URL');
  static const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get configured => url.isNotEmpty && anonKey.isNotEmpty;

  static Future<void> initialize() async {
    if (!configured) {
      debugPrint('KOTER: Supabase not configured; UI preview is available.');
      return;
    }
    await Supabase.initialize(url: url, publishableKey: anonKey);
  }
}
