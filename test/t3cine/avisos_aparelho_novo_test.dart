import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:jellyfin_preference/jellyfin_preference.dart';
import 'package:mocktail/mocktail.dart';
import 'package:moonfin/data/models/server_message.dart';
import 'package:moonfin/data/services/server_messages_service.dart';
import 'package:server_core/server_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockClient extends Mock implements MediaServerClient {}

/// Serves whatever the test puts in [items] from /Moonfin/Messages.
class _MessagesAdapter implements HttpClientAdapter {
  List<Map<String, dynamic>> items = [];
  int status = 200;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    if (status != 200) {
      return ResponseBody.fromString('', status);
    }
    return ResponseBody.fromString(
      jsonEncode({'items': items}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MessagesAdapter adapter;
  late ServerMessagesService service;
  late _MockClient client;
  late PreferenceStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'pref_last_user_id': 'user1'});
    store = PreferenceStore();
    await store.init();

    client = _MockClient();
    when(() => client.baseUrl).thenReturn('http://plugin.test');
    when(() => client.accessToken).thenReturn('token');
    when(() => client.serverType).thenReturn(ServerType.jellyfin);
    when(() => client.deviceInfo).thenReturn(
      const DeviceInfo(
        id: 'dev1',
        name: 'test',
        appName: 'moonfin',
        appVersion: '0.0.0',
      ),
    );

    adapter = _MessagesAdapter();
    final dio = Dio();
    dio.httpClientAdapter = adapter;
    service = ServerMessagesService(store, dio: dio);
    service.setSupported(true);
  });

  tearDown(() async {
    await GetIt.instance.reset();
  });

  Map<String, dynamic> aviso(String id, Duration idade) => {
    'id': id,
    'title': id,
    'body': id,
    'delivery': 'popup',
    'createdUtc': DateTime.now().toUtc().subtract(idade).toIso8601String(),
  };

  test('num aparelho novo nenhuma mensagem antiga salta', () async {
    adapter.items = [aviso('a', const Duration(days: 3)), aviso('b', const Duration(minutes: 5))];
    await service.refresh(client);
    expect(service.pendingPopups, isEmpty);
    expect(service.messages, hasLength(2));
  });

  test('depois disso só salta o que chega de novo, e recente', () async {
    adapter.items = [aviso('a', const Duration(days: 3))];
    await service.refresh(client);
    adapter.items = [
      aviso('a', const Duration(days: 3)),
      aviso('velha', const Duration(days: 2)),
      aviso('nova', const Duration(minutes: 1)),
    ];
    await service.refresh(client);
    expect(service.pendingPopups.map((m) => m.id), ['nova']);
  });
}
