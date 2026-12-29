/// The server of the sync (docs/szinkron_terv.md). These are public: they
/// are in every copy of the app, and the server lets in only who is signed
/// in. Never put a `secret` or `service_role` key here.
abstract final class SyncConfig {
  static const String supabaseUrl = 'https://wiruckfmdyareijmjkib.supabase.co';
  static const String supabaseKey =
      'sb_publishable_GZao_Smua5AS-uv9oOEmGQ_usP84JSI';
  static const String powerSyncUrl =
      'https://6b33ebb8900fb0f83dadfdd6.powersync.journeyapps.com';
}
