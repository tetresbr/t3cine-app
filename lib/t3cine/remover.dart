import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:server_core/server_core.dart';

import 't3cine.dart';

/// t3cine: "Remover da minha biblioteca". O Jellyfin não apaga nada (a pasta é
/// só de leitura): quem tira o título da biblioteca da pessoa é o painel.
Future<void> removerDaBiblioteca(String itemId, {http.Client? cliente}) async {
  final token = GetIt.instance<MediaServerClient>().accessToken ?? '';
  final c = cliente ?? http.Client();
  try {
    final url = Uri.parse('${T3cine.servidor}/conta/pedido').replace(queryParameters: {'item': itemId});
    final res = await c.delete(url, headers: {'X-Emby-Token': token}).timeout(const Duration(seconds: 30));
    if (res.statusCode != 200) throw http.ClientException('estado ${res.statusCode}', url);
  } finally {
    if (cliente == null) c.close();
  }
}
