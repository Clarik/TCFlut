import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:my_expenses/repositories/sync/sheet_client.dart';
import 'package:my_expenses/repositories/sync/sheet_sync_exception.dart';

const _link = 'https://script.google.com/macros/s/AKfy/exec';
const _ping =
    '{"ok":true,"revision":3,"lastPushId":"p","counts":'
    '{"accounts":2,"transactions":5,"categories":1}}';

SheetClient _client(MockClientHandler handler, {bool redirects = true}) =>
    SheetClient(
      link: _link,
      key: 'top secret',
      http: MockClient(handler),
      followRedirects: redirects,
    );

Matcher _fails(SheetSyncCode code) =>
    throwsA(isA<SheetSyncException>().having((e) => e.code, 'code', code));

void main() {
  test('plain text, one header, the key only in the body', () async {
    late http.Request sent;
    final info = await _client((request) async {
      sent = request;
      return http.Response(_ping, 200);
    }).ping();

    expect(sent.method, 'POST');
    // Anything else makes a browser ask first, and Apps Script cannot answer.
    expect(sent.headers, {'Content-Type': 'text/plain;charset=utf-8'});
    expect(sent.url.toString(), _link);
    expect(jsonDecode(sent.body), {'key': 'top secret', 'action': 'ping'});
    expect((info.revision, info.people, info.entries, info.rows), (3, 2, 5, 8));
    expect(info.isEmpty, isFalse);
  });

  test('follows the redirect with a GET that has no key', () async {
    final seen = <http.Request>[];
    await _client((request) async {
      seen.add(request);
      return request.method == 'POST'
          ? http.Response(
              '',
              302,
              isRedirect: true,
              headers: {'location': 'https://script.googleusercontent.com/x'},
            )
          : http.Response(_ping, 200);
    }).ping();
    expect(seen.map((r) => r.method), ['POST', 'GET']);
    expect(seen.last.url.host, 'script.googleusercontent.com');
    expect(seen.last.url.toString(), isNot(contains('secret')));
    expect(seen.last.body, isEmpty);
  });

  test('every error code of the script', () async {
    const codes = {
      'bad_key': SheetSyncCode.badKey,
      'conflict': SheetSyncCode.conflict,
      'busy': SheetSyncCode.busy,
      'setup': SheetSyncCode.setup,
      'incomplete': SheetSyncCode.incomplete,
      'invalid': SheetSyncCode.oldScript,
      'internal': SheetSyncCode.unexpected,
      'something new': SheetSyncCode.unexpected,
    };
    for (final MapEntry(:key, :value) in codes.entries) {
      final client = _client(
        (_) async => http.Response(
          jsonEncode({
            'ok': false,
            'error': {'code': key, 'message': ''},
          }),
          200,
        ),
      );
      await expectLater(client.ping(), _fails(value), reason: key);
    }
  });

  test('a page instead of data means the setup is not right', () async {
    for (final body in ['<html>Sign in</html>', '', '[]', '{"ok":true}']) {
      final client = _client((_) async => http.Response(body, 200));
      await expectLater(client.ping(), _fails(SheetSyncCode.setup));
    }
  });

  test('offline, and no answer in 30 seconds', () async {
    await expectLater(
      _client((_) => throw http.ClientException('offline')).ping(),
      _fails(SheetSyncCode.noReply),
    );
    fakeAsync((async) {
      Object? error;
      _client((_) => Completer<http.Response>().future).ping().then(
        (_) {},
        onError: (Object e) {
          error = e;
        },
      );
      async.elapse(const Duration(seconds: 29));
      expect(error, isNull);
      async.elapse(const Duration(seconds: 2));
      expect((error! as SheetSyncException).code, SheetSyncCode.noReply);
    });
  });
}
