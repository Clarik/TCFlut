import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import 'sheet_snapshot.dart';
import 'sheet_sync_exception.dart';

/// What the Sheet has now.
class SheetInfo {
  const SheetInfo({
    required this.revision,
    required this.lastPushId,
    required this.people,
    required this.entries,
    required this.rows,
  });

  final int revision;
  final String? lastPushId;
  final int people;
  final int entries;

  /// Rows in all tabs together.
  final int rows;

  bool get isEmpty => revision == 0 && rows == 0;
}

/// Talks to the user's Apps Script web app (sheet_script/Code.gs). Every
/// call throws [SheetSyncException] on failure.
class SheetClient {
  SheetClient({
    required String link,
    required this._key,
    required this._http,
    this._followRedirects = !kIsWeb,
  }) : _link = Uri.parse(link);

  static const timeout = Duration(seconds: 30);

  final Uri _link;
  final String _key;
  final http.Client _http;

  /// Apps Script answers a POST with a redirect to the real reply. A
  /// browser follows it by itself; elsewhere this class does it.
  final bool _followRedirects;

  Future<SheetInfo> ping() async {
    final reply = await _call('ping');
    final counts = reply['counts'];
    if (counts is! Map) throw const SheetSyncException(SheetSyncCode.setup);
    int count(String list) => switch (counts[list]) {
      final num n => n.toInt(),
      _ => 0,
    };
    return SheetInfo(
      revision: _revision(reply),
      lastPushId: reply['lastPushId'] as String?,
      people: count('accounts'),
      entries: count('transactions'),
      rows: counts.keys.fold(0, (sum, list) => sum + count(list as String)),
    );
  }

  Future<({int revision, SheetSnapshot snapshot})> pull() async {
    final reply = await _call('pull');
    final snapshot = reply['snapshot'];
    if (snapshot is! Map<String, dynamic>) {
      throw const SheetSyncException(SheetSyncCode.setup);
    }
    return (
      revision: _revision(reply),
      snapshot: SheetSnapshot.fromJson(snapshot),
    );
  }

  /// Replaces everything in the Sheet, if it is still at [baseRevision].
  /// Returns the new revision.
  Future<int> push({
    required SheetSnapshot snapshot,
    required int baseRevision,
    required String pushId,
    required String deviceId,
  }) async => _revision(
    await _call('push', {
      'baseRevision': baseRevision,
      'pushId': pushId,
      'deviceId': deviceId,
      'snapshot': snapshot.toJson(),
    }),
  );

  static int _revision(Map<String, dynamic> reply) =>
      switch (reply['revision']) {
        final num revision => revision.toInt(),
        _ => throw const SheetSyncException(SheetSyncCode.setup),
      };

  Future<Map<String, dynamic>> _call(
    String action, [
    Map<String, Object?> fields = const {},
  ]) async {
    // The key goes in the body: links end up in logs and in the history.
    final body = jsonEncode({'key': _key, 'action': action, ...fields});
    final http.Response response;
    try {
      response = await _post(body).timeout(timeout);
    } on TimeoutException {
      throw const SheetSyncException(SheetSyncCode.noReply);
    } on http.ClientException {
      throw const SheetSyncException(SheetSyncCode.noReply);
    }

    final Object? reply;
    try {
      reply = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      // A page instead of data: a sign-in page, or no script at this link.
      throw const SheetSyncException(SheetSyncCode.setup);
    }
    if (reply is! Map<String, dynamic>) {
      throw const SheetSyncException(SheetSyncCode.setup);
    }
    if (reply['ok'] == true) return reply;
    final error = reply['error'];
    throw SheetSyncException(switch (error is Map ? error['code'] : null) {
      'bad_key' => SheetSyncCode.badKey,
      'conflict' => SheetSyncCode.conflict,
      'busy' => SheetSyncCode.busy,
      'setup' => SheetSyncCode.setup,
      'incomplete' => SheetSyncCode.incomplete,
      // The app checks its own data, so the script is behind the app.
      'invalid' => SheetSyncCode.oldScript,
      _ => SheetSyncCode.unexpected,
    });
  }

  Future<http.Response> _post(String body) async {
    final request = http.Request('POST', _link)
      ..followRedirects = !_followRedirects
      // Plain text on purpose: a browser asks permission first for JSON
      // (a CORS preflight), and Apps Script cannot answer that.
      ..headers['Content-Type'] = 'text/plain;charset=utf-8'
      ..body = body;
    final response = await http.Response.fromStream(await _http.send(request));
    if (!_followRedirects || !response.isRedirect) return response;
    final location = Uri.tryParse(response.headers['location'] ?? '');
    if (location == null || !location.isScheme('https')) {
      throw const SheetSyncException(SheetSyncCode.setup);
    }
    // The reply is waiting there. This GET carries no key.
    return _http.get(location);
  }
}
