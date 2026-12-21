import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Plays sheet_script/Code.gs with the Sheet in memory: the same key check,
/// revision, push ID and error codes. Keep the two the same.
class FakeSheetScript {
  FakeSheetScript({this.key = 'secret'});

  final String key;

  int revision = 0;
  String? lastPushId;
  Map<String, dynamic>? snapshot;

  /// Every action asked for, in order.
  final actions = <String>[];

  /// The next replies are lost: before the script runs, or after it.
  bool offline = false;
  bool loseNextReply = false;

  /// Answers with this error code instead of doing anything.
  String? failWith;

  /// Runs inside the next push, before its reply.
  Future<void> Function()? duringPush;

  int get pushes => actions.where((a) => a == 'push').length;

  late final http.Client client = MockClient((request) async {
    if (offline) throw http.ClientException('offline');
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    actions.add(body['action'] as String);
    final reply = _handle(body);
    if (body['action'] == 'push' && duringPush != null) {
      final run = duringPush!;
      duringPush = null;
      await run();
    }
    if (loseNextReply) {
      loseNextReply = false;
      throw http.ClientException('lost');
    }
    return http.Response.bytes(utf8.encode(jsonEncode(reply)), 200);
  });

  /// Another device replaced the data.
  void changedElsewhere([Map<String, dynamic>? data]) {
    revision++;
    lastPushId = 'elsewhere-$revision';
    snapshot = data ?? snapshot;
  }

  List<dynamic> rows(String list) => snapshot![list] as List<dynamic>;

  Map<String, dynamic> _handle(Map<String, dynamic> body) {
    if (body['key'] != key) return _error('bad_key');
    if (failWith case final code?) return _error(code);
    switch (body['action']) {
      case 'ping':
        return {
          'ok': true,
          'revision': revision,
          'lastPushId': lastPushId,
          'counts': {
            for (final list in const [
              'accounts',
              'transactions',
              'categories',
              'deleted',
              'deletedAccounts',
            ])
              list: snapshot == null ? 0 : rows(list).length,
          },
        };
      case 'pull':
        return {
          'ok': true,
          'revision': revision,
          'snapshot':
              snapshot ??
              {
                'appSchema': null,
                'accounts': <Object>[],
                'transactions': <Object>[],
                'categories': <Object>[],
                'deleted': <Object>[],
                'deletedAccounts': <Object>[],
              },
        };
      case 'push':
        if (body['pushId'] == lastPushId) {
          return {'ok': true, 'revision': revision};
        }
        if (body['baseRevision'] != revision) return _error('conflict');
        snapshot = body['snapshot'] as Map<String, dynamic>;
        lastPushId = body['pushId'] as String;
        return {'ok': true, 'revision': ++revision};
      default:
        return _error('invalid');
    }
  }

  static Map<String, dynamic> _error(String code) => {
    'ok': false,
    'error': {'code': code, 'message': code},
  };
}
