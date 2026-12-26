import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:moonfin/data/models/aggregated_item.dart';
import 'package:moonfin/t3cine/remover.dart';
import 'package:server_core/server_core.dart';

class _Cliente extends Mock implements MediaServerClient {}

void main() {
  tearDown(() => GetIt.instance.reset());

  test('pede ao painel com o token; um erro é erro', () async {
    final cliente = _Cliente();
    when(() => cliente.accessToken).thenReturn('tok');
    GetIt.instance.registerSingleton<MediaServerClient>(cliente);
    final feitos = <String>[];
    Future<void> remover(int estado) => removerDaBiblioteca(
      'abc',
      cliente: MockClient((r) async {
        feitos.add('${r.method} ${r.url.path}?${r.url.query} ${r.headers['X-Emby-Token']}');
        return http.Response('{}', estado);
      }),
    );
    await remover(200);
    expect(feitos, ['DELETE /conta/pedido?item=abc tok']);
    await expectLater(remover(409), throwsA(isA<http.ClientException>()));
  });

  test('qualquer pessoa remove filmes e séries da biblioteca; o resto não', () {
    bool pode(Map<String, dynamic> d) => AggregatedItem(id: '1', serverId: 's', rawData: d).canDelete;
    expect(pode({'Type': 'Movie', 'CanDelete': false}), isTrue);
    expect(pode({'Type': 'Series'}), isTrue);
    expect(pode({'Type': 'Episode', 'CanDelete': true}), isFalse);
    expect(pode({'Type': 'Season', 'CanDelete': true}), isFalse);
    expect(pode({'Type': 'Movie', 'SeerrMediaType': 'movie'}), isFalse); // sugestão, não está na biblioteca
  });
}
