import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonfin/t3cine/pedidos.dart';

void main() {
  test('lê os pedidos por acabar', () {
    final l = lerPedidos({
      'pedidos': [
        {'tipo': 'tv', 'tmdb': 7, 'temporada': 2, 'titulo': 'Série', 'etapa': 'baixando', 'texto': 'A baixar', 'pct': 40},
        {'tipo': 'movie', 'tmdb': 9, 'titulo': 'Filme', 'etapa': 'procurando', 'texto': 'A procurar'},
        {'titulo': 'sem tmdb'},
      ],
    });
    expect(l.map((p) => p.rotulo), ['Série · 40%', 'Filme · A procurar']);
    expect(l.first.temporada, 2);
    expect(lerPedidos('x'), isEmpty);
  });

  testWidgets('mostra o progresso no início e abre o pedido', (tester) async {
    PedidoEmCurso? aberto;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PedidosEmCurso(
          focusNode: FocusNode(),
          onDown: () {},
          aoAbrir: (p) => aberto = p,
          buscar: (_) async => (status: 200, json: {
            'pedidos': [
              {'tipo': 'movie', 'tmdb': 9, 'titulo': 'Filme', 'etapa': 'baixando', 'texto': 'A baixar', 'pct': 12},
            ],
          }),
        ),
      ),
    ));
    await tester.pump();
    await tester.tap(find.text('Filme · 12%'));
    expect(aberto?.tmdb, 9);
    await tester.pumpWidget(const SizedBox());
  });
}
