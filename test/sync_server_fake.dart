import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fineva/data/data_export.dart';

/// A server for the tests: just enough of the PowerSync protocol for the
/// downloads (one bucket with every row), and `upload_changes` with the
/// check of the row before (the real one: tool/server_test.dart).
class FakeSyncServer {
  static const account = (id: 'account-1', email: 'a@example.com');
  static const other = (id: 'account-2', email: 'b@example.com');
  static const password = 'right';

  late HttpServer _http;
  final Map<String, Map<String, Map<String, Object?>>> tables = {};
  final List<Map<String, Object?>> _ops = [];
  final Map<String, UploadAnswer> uploads = {};
  final _changed = StreamController<void>.broadcast();
  int _writeCheckpoint = 0;

  /// The connections made to it, of any kind.
  int requests = 0;

  /// The answer of the next upload is lost: it is done, but the device
  /// gets an error.
  bool loseAnswer = false;
  bool online = true;

  /// The next upload isn't valid for the server.
  bool refuse = false;

  String get url => 'http://127.0.0.1:${_http.port}';

  Future<void> start() async {
    _http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _http.listen((request) async {
      requests++;
      try {
        if (!online) {
          request.response.statusCode = 503;
          await request.response.close();
        } else if (request.uri.path.endsWith('write-checkpoint2.json')) {
          _writeCheckpoint++;
          request.response.write(
            jsonEncode({
              'data': {'write_checkpoint': '$_writeCheckpoint'},
            }),
          );
          await request.response.close();
          _changed.add(null);
        } else {
          await _stream(request);
        }
      } catch (_) {
        // The device disconnected.
      }
    });
  }

  Future<void> stop() async {
    await _changed.close();
    await _http.close(force: true);
  }

  Future<void> _stream(HttpRequest request) async {
    final body = jsonDecode(await utf8.decodeStream(request)) as Map;
    var after = 0;
    for (final bucket in (body['buckets'] as List? ?? const [])) {
      after = int.parse('${(bucket as Map)['after']}');
    }
    final response = request.response
      ..bufferOutput = false
      ..headers.contentType = ContentType('application', 'x-ndjson');
    void send(Object line) => response.write('${jsonEncode(line)}\n');
    void checkpoint() {
      final last = _ops.length;
      send({
        'checkpoint': {
          'last_op_id': '$last',
          'write_checkpoint': _writeCheckpoint == 0
              ? null
              : '$_writeCheckpoint',
          'buckets': [
            {'bucket': 'all', 'checksum': 0, 'priority': 3, 'count': last},
          ],
        },
      });
      if (last > after) {
        send({
          'data': {
            'bucket': 'all',
            'has_more': false,
            'after': '$after',
            'next_after': '$last',
            'data': _ops.sublist(after, last),
          },
        });
        after = last;
      }
      send({
        'checkpoint_complete': {'last_op_id': '$last'},
      });
    }

    checkpoint();
    await for (final _ in _changed.stream) {
      checkpoint();
      await response.flush();
    }
  }

  void put(String table, String id, Map<String, Object?> data) {
    (tables[table] ??= {})[id] = data;
    _op('PUT', table, id, {'id': id, ...data});
  }

  void _remove(String table, String id) {
    if (tables[table]?.remove(id) != null) _op('REMOVE', table, id, null);
  }

  void _op(String op, String table, String id, Map<String, Object?>? data) =>
      _ops.add({
        'op_id': '${_ops.length + 1}',
        'op': op,
        'object_type': table,
        'object_id': id,
        'checksum': 0,
        if (data != null) 'data': jsonEncode(data),
      });

  UploadAnswer upload(String id, List<Map<String, Object?>> changes) {
    if (!online) throw const SocketException('offline');
    final answer = uploads[id] ??= _apply(id, changes);
    _changed.add(null);
    if (loseAnswer) {
      loseAnswer = false;
      throw const SocketException('lost');
    }
    return answer;
  }

  UploadAnswer _apply(String id, List<Map<String, Object?>> changes) {
    if (refuse) {
      refuse = false;
      _keep(id, 'refused', changes);
      return UploadAnswer.refused;
    }
    for (final c in changes) {
      final row = tables[c['table']]?[c['id']];
      final conflict = switch (c['op']) {
        'PUT' => false,
        'PATCH' => row == null || !_same(row, c['old']! as Map),
        _ => row != null && !_same(row, c['old']! as Map),
      };
      if (!conflict) continue;
      _keep(id, 'conflict', changes);
      return UploadAnswer.conflict;
    }
    for (final c in changes) {
      final table = c['table']! as String;
      final rowId = c['id']! as String;
      final data = {...?(c['data'] as Map<String, Object?>?)};
      if (c['op'] == 'DELETE') {
        _remove(table, rowId);
      } else {
        put(table, rowId, {...?tables[table]?[rowId], ...data});
      }
    }
    return UploadAnswer.applied;
  }

  void _keep(String id, String kind, List<Map<String, Object?>> changes) =>
      put(AppSchema.syncConflicts, id, {
        'created_at': 1,
        'kind': kind,
        'detail': '',
        'changes': jsonEncode(changes),
        'server_rows': '[]',
      });

  void dropConflict(String id) {
    if (!online) throw const SocketException('offline');
    _remove(AppSchema.syncConflicts, id);
    _changed.add(null);
  }

  static bool _same(Map<String, Object?> row, Map<Object?, Object?> old) =>
      row.entries.every((e) => old[e.key] == e.value);
}

/// A device's connection to [server].
class FakeSyncClient implements SyncServer {
  FakeSyncClient(this.server, {this.account});

  final FakeSyncServer server;

  @override
  SyncAccount? account;
  int opened = 0;
  final _changes = StreamController<void>.broadcast();

  @override
  String get downloadUrl => server.url;

  @override
  Future<void> open() async => opened++;

  @override
  Stream<void> get accountChanges => _changes.stream;

  @override
  Future<void> signIn(String email, String password) async {
    if (!server.online) throw const SignInException(SignInError.offline);
    if (password != FakeSyncServer.password) {
      throw const SignInException(SignInError.refused);
    }
    account = [
      FakeSyncServer.account,
      FakeSyncServer.other,
    ].firstWhere((a) => a.email == email);
    _changes.add(null);
  }

  @override
  Future<void> signOut() async {
    account = null;
    _changes.add(null);
  }

  @override
  Future<String> token() async => 'token';

  @override
  void renewToken() {}

  @override
  Future<UploadAnswer> upload(
    String id,
    List<Map<String, Object?>> changes,
  ) async => server.upload(
    id,
    jsonDecode(jsonEncode(changes)).cast<Map<String, Object?>>(),
  );

  @override
  Future<void> dropConflict(String id) async => server.dropConflict(id);
}
