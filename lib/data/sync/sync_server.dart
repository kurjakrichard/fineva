/// The account signed in with.
typedef SyncAccount = ({String id, String email});

enum SignInError {
  /// Wrong e-mail or password.
  refused,

  /// No connection to the server.
  offline,

  /// This device syncs with another account.
  otherAccount,
}

class SignInException implements Exception {
  const SignInException(this.error);

  final SignInError error;

  @override
  String toString() => 'SignInException: ${error.name}';
}

/// What the sync needs of the server; the tests have their own.
abstract interface class SyncServer {
  /// The address the changes are downloaded from.
  String get downloadUrl;

  /// Gets it ready, with the account signed in earlier (works offline).
  /// Before this nothing of the server is used. Can be called again.
  Future<void> open();

  /// Null if nobody is signed in.
  SyncAccount? get account;

  /// After every sign in and out, also when the session ends by itself.
  Stream<void> get accountChanges;

  /// Throws a [SignInException].
  Future<void> signIn(String email, String password);

  /// Only on this device.
  Future<void> signOut();

  /// The token for the downloads; throws if nobody is signed in.
  Future<String> token();

  /// The last [token] was refused: the next one has to be new.
  void renewToken();

  /// Uploads a transaction, all of it or nothing (`upload_changes` in
  /// supabase/schema.sql). With the same [id] it is done only once. Throws
  /// if it has to be sent again.
  Future<UploadAnswer> upload(String id, List<Map<String, Object?>> changes);

  /// The user decided about the upload with [id] that wasn't applied: the
  /// server forgets it. (What they chose goes up as any other change.)
  Future<void> dropConflict(String id);
}

enum UploadAnswer {
  applied,

  /// Another device changed the same. The server keeps the changes in
  /// `sync_conflicts`, for the user to decide.
  conflict,

  /// Not valid there; kept likewise.
  refused,
}
