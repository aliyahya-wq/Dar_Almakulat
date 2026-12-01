import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: 'https://mvkvsmjamzuyddriodew.supabase.co',
      publishableKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im12a3ZzbWphbXp1eWRkcmlvZGV3Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODUyNTc4MDEsImV4cCI6MjEwMDgzMzgwMX0.hKfss3X9oZMwtObdYVrNgyVEKPQBQCF0jSS6GhEVLsg',
    );
  }
}
