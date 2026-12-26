import 'dart:convert';

import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:server_core/server_core.dart';

import 't3cine.dart';

typedef RespostaPainel = ({int status, Object? json});

/// GET ao painel com o token de sessão do Jellyfin; null sem sessão ou sem rede.
Future<RespostaPainel?> painelGet(String caminho, [Map<String, String>? query]) async {
  if (!GetIt.instance.isRegistered<MediaServerClient>()) return null;
  final token = GetIt.instance<MediaServerClient>().accessToken;
  if (token == null || token.isEmpty) return null;
  final client = http.Client();
  try {
    final url = Uri.parse('${T3cine.servidor}$caminho').replace(queryParameters: query);
    final res = await client.get(url, headers: {'X-Emby-Token': token}).timeout(const Duration(seconds: 70));
    if (res.statusCode != 200) return (status: res.statusCode, json: null);
    return (status: 200, json: jsonDecode(utf8.decode(res.bodyBytes)));
  } catch (_) {
    return null;
  } finally {
    client.close();
  }
}
