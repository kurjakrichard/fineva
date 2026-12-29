import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'sync_config.dart';
import 'sync_server.dart';

/// The real server. Supabase is started only by [open], so an app that has
/// never synced doesn't connect to it.
class SupabaseServer implements SyncServer {
  SupabaseClient? _client;
  Future<void>? _opening;
  Future<void>? _renewing;
  final _changes = StreamController<void>.broadcast();

  SupabaseClient get _opened =>
      _client ?? (throw StateError('The server is not opened'));

  @override
  String get downloadUrl => SyncConfig.powerSyncUrl;

  @override
  Future<void> open() => _opening ??= _open().onError<Object>((e, st) {
    _opening = null; // can be tried again
    return Future.error(e, st);
  });

  Future<void> _open() async {
    final supabase = await Supabase.initialize(
      url: SyncConfig.supabaseUrl,
      publishableKey: SyncConfig.supabaseKey,
      // Only e-mail and password: no links to come back by.
      authOptions: const FlutterAuthClientOptions(detectSessionInUri: false),
    );
    _client = supabase.client;
    supabase.client.auth.onAuthStateChange.listen(
      (_) => _changes.add(null),
      // E.g. no network for a new token: it is tried again.
      onError: (_) {},
    );
  }

  @override
  SyncAccount? get account {
    final user = _client?.auth.currentUser;
    return user == null ? null : (id: user.id, email: user.email ?? '');
  }

  @override
  Stream<void> get accountChanges => _changes.stream;

  @override
  Future<void> signIn(String email, String password) async {
    await open();
    try {
      await _opened.auth.signInWithPassword(email: email, password: password);
    } on AuthRetryableFetchException {
      throw const SignInException(SignInError.offline);
    } on AuthException catch (e) {
      debugPrint('Sign in refused: ${e.code}');
      throw const SignInException(SignInError.refused);
    } catch (e) {
      debugPrint('Sign in failed: $e');
      throw const SignInException(SignInError.offline);
    }
  }

  @override
  Future<void> signOut() async {
    await open();
    try {
      await _opened.auth.signOut(scope: SignOutScope.local);
    } catch (e) {
      // Offline: the server wasn't told, but the session is gone from here.
      debugPrint('Sign out failed on the server: $e');
    }
  }

  @override
  Future<String> token() async {
    await _renewing;
    final auth = _opened.auth;
    var session = auth.currentSession;
    if (session != null && session.isExpired) {
      session = (await auth.refreshSession()).session;
    }
    if (session == null) throw StateError('Not signed in');
    return session.accessToken;
  }

  @override
  void renewToken() {
    // Its error is ignored here: the next connection reports it.
    _renewing = _client?.auth
        .refreshSession()
        .timeout(const Duration(seconds: 5))
        .then<void>((_) {}, onError: (_) {});
  }

  @override
  Future<UploadAnswer> upload(
    String id,
    List<Map<String, Object?>> changes,
  ) async {
    final answer = await _opened.rpc<Object?>(
      'upload_changes',
      params: {'p_id': id, 'p_changes': changes},
    );
    // An answer this app doesn't know throws: the changes stay queued.
    return UploadAnswer.values.byName((answer! as Map)['status'] as String);
  }

  @override
  Future<void> dropConflict(String id) => _opened.rpc<Object?>(
    'resolve_conflict',
    params: {'p_id': id, 'p_mine': false},
  );
}
