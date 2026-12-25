import 'dart:convert';
import 'dart:io';

import 'package:get_it/get_it.dart';
import 'package:server_core/server_core.dart';

import 't3cine.dart';

typedef RespostaPainel = ({int status, Object? json});

/// GET ao painel com o token de sessão do Jellyfin; null sem sessão ou sem rede.
Future<RespostaPainel?> painelGet(String caminho, [Map<String, String>? query]) async {
  if (!GetIt.instance.isRegistered<MediaServerClient>()) return null;
  final token = GetIt.instance<MediaServerClient>().accessToken;
  if (token == null || token.isEmpty) return null;
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final url = Uri.parse('${T3cine.servidor}$caminho').replace(queryParameters: query);
    final req = await client.getUrl(url);
    req.headers.set('X-Emby-Token', token);
    final res = await req.close().timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      await res.drain<void>();
      return (status: res.statusCode, json: null);
    }
    return (status: 200, json: jsonDecode(await res.transform(utf8.decoder).join()));
  } catch (_) {
    return null;
  } finally {
    client.close(force: true);
  }
}
