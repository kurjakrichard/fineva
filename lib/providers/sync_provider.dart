import 'dart:async';
import 'dart:io' show File;

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:powersync/powersync.dart'
    show ConnectRequest, PowerSyncDatabase, SyncOptions, SyncStatus;

import '../data/data_export.dart';
import 'finance/date_period.dart';
import 'finance/finance_notifier.dart';
import 'shared_preferences_provider.dart';

enum SyncMode {
  /// Never switched on, or left for good: an ordinary local app.
  off,

  /// Not connected, but the changes are collected for later.
  paused,
  on,
}

/// What a sync that is on is doing.
enum SyncActivity {
  working,
  done,
  offline,

  /// The server is there, but something went wrong; it is tried again.
  error,

  /// The session ended: it needs the password again.
  signedOut,
}

class SyncState extends Equatable {
  const SyncState({
    this.mode = SyncMode.off,
    this.activity = SyncActivity.working,
    this.email = '',
    this.pending = 0,
    this.conflicts = 0,
    this.error,
  });

  final SyncMode mode;

  /// Only when [mode] is on.
  final SyncActivity activity;

  /// The account's.
  final String email;

  /// How many changed rows the server doesn't have yet.
  final int pending;

  /// How many uploads the server didn't apply (`AppSchema.syncConflicts`).
  final int conflicts;

  /// Of the last try, for the details.
  final String? error;

  SyncState copyWith({
    SyncMode? mode,
    SyncActivity? activity,
    int? pending,
    int? conflicts,
    String? Function()? error,
  }) => SyncState(
    mode: mode ?? this.mode,
    activity: activity ?? this.activity,
    email: email,
    pending: pending ?? this.pending,
    conflicts: conflicts ?? this.conflicts,
    error: error == null ? this.error : error(),
  );

  @override
  List<Object?> get props => [mode, activity, email, pending, conflicts, error];
}

/// What there is on the two sides before the first sync, so what has to be
/// asked of the user (docs/szinkron_terv.md, 7).
class SyncStart {
  const SyncStart({required this.server, required this.device});

  /// The users (id and name) on each.
  final Map<String, String> server;
  final Map<String, String> device;

  /// Both have data: the user chooses.
  bool get needsChoice => server.isNotEmpty && device.isNotEmpty;

  /// Both can only be kept if they are different users; the same ones
  /// changed on both sides would be mixed.
  bool get canKeepBoth => !device.keys.any(server.containsKey);
}

final syncServerProvider = Provider<SyncServer>((ref) => SupabaseServer());

final syncOptionsProvider = Provider<SyncOptions>((ref) => const SyncOptions());

/// The online sync (a test for now: a switch in Settings). While it is on
/// the changes go up and come down by themselves; this follows them, and
/// reloads the data. Off, nothing of it runs and nothing is sent.
class SyncNotifier extends Notifier<SyncState> {
  SharedUtility get _settings => ref.read(sharedUtilityProvider);
  FinanceDatasource get _datasource => ref.read(financeDatasourceProvider);
  SyncServer get _server => ref.read(syncServerProvider);

  final _following = <StreamSubscription<void>>[];
  Timer? _reload;
  Future<void> _last = Future.value();

  @override
  SyncState build() {
    ref.onDispose(_unfollow);
    final account = _settings.getSyncAccount();
    if (account == null) return const SyncState();
    Future.microtask(() => _inOrder(_resume));
    return SyncState(
      mode: _settings.getSyncPaused() ? SyncMode.paused : SyncMode.on,
      email: account.email,
    );
  }

  /// One after the other: e.g. a quick off and on.
  Future<T> _inOrder<T>(Future<T> Function() action) {
    final result = _last.then((_) => action());
    _last = result.then<void>(
      (_) {},
      onError: (Object e) => debugPrint('Sync: $e'),
    );
    return result;
  }

  // ---- Switching on for the first time ----

  /// Signs in and looks at what there is on the two sides; then [start] or
  /// [cancelStart]. Throws a [SignInException], or another error if the
  /// server can't be reached.
  Future<SyncStart> prepare(String email, String password) =>
      _inOrder(() async {
        final server = _server;
        final datasource = _datasource;
        await server.signIn(email, password);
        try {
          final connector = SyncConnector(
            server,
            accountId: server.account!.id,
            queueId: '',
          );
          final onServer = await serverUsers(
            connector,
            '${await datasource.path}.peek',
          );
          final here = await datasource.getAll(Profile.table, Profile.fromMap);
          return SyncStart(
            server: onServer,
            device: {for (final profile in here) profile.id!: profile.name},
          );
        } catch (_) {
          await server.signOut();
          rethrow;
        }
      });

  Future<void> cancelStart() => _inOrder(_server.signOut);

  /// Switches it on after [prepare]: with a backup of what is here. With
  /// [useServer] the server's data comes in place of this device's,
  /// otherwise this device's goes up beside it. Returns when the first
  /// download is done, or after [patience]: it goes on by itself then.
  Future<void> start({
    required bool useServer,
    Duration patience = const Duration(minutes: 1),
  }) => _inOrder(() async {
    final account = _server.account!;
    final settings = _settings;
    final datasource = _datasource;
    final db = await datasource.database;
    if ((await datasource.getAll(Profile.table, Profile.fromMap)).isNotEmpty) {
      // Without it the sync isn't switched on.
      await _backup(AutoBackupKind.start);
    }
    final queue = SyncQueue(db);
    // What an earlier sync may have left.
    await queue.stop();
    settings.setSync(account, queueId: RowIds.fresh());
    await queue.start(uploadExisting: !useServer, deleteExisting: useServer);
    state = SyncState(mode: SyncMode.on, email: account.email);
    _follow(db);
    await _connect();
    try {
      await db.waitForFirstSync().timeout(patience);
    } on TimeoutException {
      // The status shows it.
    }
    await _reloadData();
    await _update();
  });

  // ---- On and off ----

  /// At the app's start and after a restored backup.
  Future<void> _resume() async {
    if (!ref.mounted) return;
    try {
      final db = await _datasource.database;
      if (!await SyncQueue(db).isOn) {
        // Another database than the one that synced: it has to be switched
        // on again, with a choice.
        await _forget();
        return;
      }
      if (!ref.mounted) return;
      _follow(db);
      if (!_settings.getSyncPaused()) await _connect();
      await _update();
    } catch (e) {
      debugPrint('The sync could not go on: $e');
      if (!ref.mounted) return;
      state = state.copyWith(
        activity: SyncActivity.error,
        error: () => e.toString(),
      );
    }
  }

  /// Stops until [resume]; the changes are still collected.
  Future<void> pause() => _inOrder(() async {
    if (state.mode != SyncMode.on) return;
    _settings.setSyncPaused(true);
    state = state.copyWith(mode: SyncMode.paused, error: () => null);
    await (await _datasource.database).disconnect();
    await _update();
  });

  Future<void> resume() => _inOrder(() async {
    if (state.mode != SyncMode.paused) return;
    _settings.setSyncPaused(false);
    state = state.copyWith(mode: SyncMode.on, activity: SyncActivity.working);
    await _connect();
    await _update();
  });

  /// After the session ended ([SyncActivity.signedOut]), with the same
  /// account. Throws a [SignInException].
  Future<void> signInAgain(String email, String password) => _inOrder(() async {
    final server = _server;
    await server.signIn(email, password);
    if (server.account?.id != _settings.getSyncAccount()?.id) {
      await server.signOut();
      throw const SignInException(SignInError.otherAccount);
    }
    if (state.mode == SyncMode.on) await _connect();
    await _update();
  });

  /// Leaves the server for good: the data stays here and there, but what
  /// isn't uploaded yet ([SyncState.pending]) stays only here.
  Future<void> leave() => _inOrder(() async {
    _unfollow();
    await SyncQueue(await _datasource.database).stop();
    await _forget();
  });

  // ---- Conflicts ----

  /// The user's decision about [conflict]: [apply] puts its changes in
  /// place of what there is now, here first, and they go up as any other
  /// change; otherwise what there is now stays. Then the server forgets it.
  /// Throws [ConflictNotApplied], or another error if the server can't be
  /// reached (it can be decided again).
  Future<void> decide(SyncConflict conflict, {required bool apply}) =>
      _inOrder(() async {
        final server = _server;
        if (apply) {
          final finance = ref.read(financeProvider.notifier);
          try {
            await _datasource.applyConflict(conflict.id);
          } catch (e) {
            throw ConflictNotApplied(e);
          }
          final invoices = <String>{
            for (final row in conflict.rows)
              for (final values in [row.changed, row.current])
                if (row.table == Invoice.table)
                  row.id
                else if (values?['invoice_id'] case final String id)
                  id,
          };
          for (final id in invoices) {
            await finance.rebook(id);
          }
          await finance.load();
        }
        await server.dropConflict(conflict.id);
      });

  /// Restores a backup (`FinanceNotifier.restore`): the sync is off after
  /// it, otherwise the old data would go over the server's.
  Future<void> restore(Uint8List bytes) {
    final finance = ref.read(financeProvider.notifier);
    if (state.mode == SyncMode.off) return finance.restore(bytes);
    return _inOrder(() async {
      _unfollow();
      try {
        await finance.restore(bytes);
      } finally {
        await _resume();
      }
    });
  }

  Future<void> restoreAuto(AutoBackup backup) async =>
      restore(await File(backup.path).readAsBytes());

  Future<void> _forget() async {
    _settings.removeSync();
    state = const SyncState();
    await _server.signOut();
  }

  Future<void> _connect() async {
    final server = _server;
    final settings = _settings;
    final options = ref.read(syncOptionsProvider);
    final datasource = _datasource;
    await server.open();
    final account = settings.getSyncAccount();
    if (account == null || server.account?.id != account.id) return;
    final connector = SyncConnector(
      server,
      accountId: account.id,
      queueId: settings.getSyncQueue(),
    );
    await (await datasource.database).connect(
      connector: ConnectRequest(
        endpoint: server.downloadUrl,
        authenticator: connector,
        uploader: connector,
      ),
      options: options,
    );
    await _dailyBackup();
  }

  // ---- Following it ----

  void _follow(PowerSyncDatabase db) {
    _unfollow();
    _following.addAll([
      db.statusStream.listen((_) => _update()),
      db
          .onChange(
            [...AppSchema.synced.keys, AppSchema.syncConflicts],
            throttle: const Duration(milliseconds: 100),
            triggerImmediately: false,
          )
          .listen((_) {
            _update();
            _reloadSoon();
          }),
      _server.accountChanges.listen((_) => _inOrder(_accountChanged)),
    ]);
  }

  void _unfollow() {
    for (final following in _following) {
      following.cancel();
    }
    _following.clear();
    _reload?.cancel();
    _reload = null;
  }

  Future<void> _accountChanged() async {
    if (!ref.mounted || state.mode != SyncMode.on) return;
    if (_server.account == null) {
      await (await _datasource.database).disconnect();
    }
    await _update();
  }

  /// Something changed, here or from the server (that isn't told apart):
  /// the whole state is loaded again, once for changes close together.
  void _reloadSoon() {
    _reload ??= Timer(const Duration(milliseconds: 200), () {
      _reload = null;
      _reloadData();
    });
  }

  Future<void> _reloadData() async {
    try {
      final finance = ref.read(financeProvider.notifier);
      // The sorszám isn't synced.
      await _datasource.renumberAll();
      await finance.load();
      if (ref.mounted && state.mode == SyncMode.on) await _dailyBackup();
    } catch (e) {
      debugPrint('Reloading after the sync failed: $e');
    }
  }

  /// Counts [state] again.
  Future<void> _update() async {
    if (!ref.mounted || state.mode == SyncMode.off) return;
    try {
      final db = await _datasource.database;
      final pending = (await db.getUploadQueueStats()).count;
      final conflicts = await db.get(
        'SELECT COUNT(*) AS n FROM ${AppSchema.syncConflicts}',
      );
      if (!ref.mounted || state.mode == SyncMode.off) return;
      final status = db.currentStatus;
      final signedOut =
          state.mode == SyncMode.on &&
          _server.account?.id != _settings.getSyncAccount()?.id;
      state = state.copyWith(
        activity: signedOut
            ? SyncActivity.signedOut
            : activityOf(status, pending),
        pending: pending,
        conflicts: conflicts['n'] as int,
        error: () => (status.uploadError ?? status.downloadError)?.toString(),
      );
    } catch (e) {
      // E.g. the database is closed for a restore.
      debugPrint('The state of the sync is not known: $e');
    }
  }

  @visibleForTesting
  static SyncActivity activityOf(SyncStatus status, int pending) {
    if (!status.connected) {
      // Trying again after an error: still offline.
      return status.connecting && status.downloadError == null
          ? SyncActivity.working
          : SyncActivity.offline;
    }
    if (status.uploadError != null || status.downloadError != null) {
      return SyncActivity.error;
    }
    return status.downloading ||
            status.uploading ||
            pending > 0 ||
            status.hasSynced != true
        ? SyncActivity.working
        : SyncActivity.done;
  }

  // ---- Backups ----

  Future<void> _backup(AutoBackupKind kind) async {
    final datasource = _datasource;
    final backups = await datasource.autoBackups;
    await backups.save(kind, await datasource.backup());
  }

  bool _backingUp = false;

  /// A backup each day while the sync is tried; its failure stops nothing.
  Future<void> _dailyBackup() async {
    if (_backingUp) return;
    _backingUp = true;
    try {
      final last = (await (await _datasource.autoBackups).list())
          .where((b) => b.kind == AutoBackupKind.daily)
          .firstOrNull;
      final today = currentDay();
      if (last != null && !last.made.isBefore(today)) return;
      if (ref.mounted) await _backup(AutoBackupKind.daily);
    } catch (e) {
      debugPrint('The daily backup failed: $e');
    } finally {
      _backingUp = false;
    }
  }
}

final syncProvider = NotifierProvider<SyncNotifier, SyncState>(
  SyncNotifier.new,
);

/// The changes the server didn't apply, for the user to decide.
final syncConflictsProvider = FutureProvider.autoDispose<List<SyncConflict>>((
  ref,
) async {
  // Compared with the current rows: again after every change.
  ref.watch(financeProvider);
  final state = ref.watch(syncProvider.select((s) => (s.mode, s.conflicts)));
  if (state.$1 == SyncMode.off || state.$2 == 0) return const [];
  return ref.read(financeDatasourceProvider).getConflicts();
}, retry: (_, _) => null);

/// The names the conflicts refer to, of every user.
class ConflictNames {
  const ConflictNames({
    this.accounts = const {},
    this.categories = const {},
    this.invoices = const {},
  });

  final Map<String, Account> accounts;
  final Map<String, EntryCategory> categories;
  final Map<String, Invoice> invoices;
}

final conflictNamesProvider = FutureProvider.autoDispose<ConflictNames>((
  ref,
) async {
  ref.watch(financeProvider);
  final datasource = ref.read(financeDatasourceProvider);
  Future<Map<String, T>> all<T extends DbModel>(
    String table,
    T Function(Map<String, Object?>) fromMap,
  ) async => {
    for (final item in await datasource.getAll(table, fromMap)) item.id!: item,
  };
  return ConflictNames(
    accounts: await all(Account.table, Account.fromMap),
    categories: await all(EntryCategory.table, EntryCategory.fromMap),
    invoices: await all(Invoice.table, Invoice.fromMap),
  );
}, retry: (_, _) => null);

/// What is wrong with the current user's data although each change was
/// right by itself: made on two devices at once.
class SyncProblems extends Equatable {
  const SyncProblems({this.overpaid = const [], this.closed = const []});

  /// Invoices with more payments than their amount.
  final List<Invoice> overpaid;

  /// Closed accounts with later entries or a balance.
  final List<Account> closed;

  int get count => overpaid.length + closed.length;

  @override
  List<Object?> get props => [overpaid, closed];
}

/// Only while the sync is used: without it the app doesn't let these
/// happen.
final syncProblemsProvider = Provider<SyncProblems>((ref) {
  final off = ref.watch(syncProvider.select((s) => s.mode == SyncMode.off));
  if (off) return const SyncProblems();
  final state = ref.watch(financeProvider);
  bool wrong(Account account, DateTime day) {
    final check = state.closingCheck(account, day);
    return check.balance != 0 || check.later > 0;
  }

  return SyncProblems(
    overpaid: [
      for (final invoice in state.invoices)
        if (!paymentsFit(invoice)) invoice,
    ],
    closed: [
      for (final account in state.accounts)
        if (account.closedDate case final day? when wrong(account, day))
          account,
    ],
  );
});

/// How many things wait for the user ([SyncConflict]s and [SyncProblems]).
final syncDecisionsProvider = Provider<int>(
  (ref) =>
      ref.watch(syncProvider.select((s) => s.conflicts)) +
      ref.watch(syncProblemsProvider.select((p) => p.count)),
);

/// The backups the app made by itself, the newest first.
final autoBackupsProvider = FutureProvider.autoDispose<List<AutoBackup>>(
  (ref) async =>
      (await ref.watch(financeDatasourceProvider).autoBackups).list(),
  retry: (_, _) => null,
);
