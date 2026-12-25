import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonfin/t3cine/assistir.dart';

Map<String, Object?> resposta(String etapa, {num? pct, String? item, bool legenda = false}) =>
    {'etapa': etapa, 'texto': 'texto $etapa', 'pct': pct, 'item_id': item, 'legenda': legenda};

void main() {
  group('controlador do Assistir', () {
    var agora = DateTime(2026, 1, 1);
    RespostaPainel? proxima;
    AssistirControlador novo({bool espera = true}) {
      agora = DateTime(2026, 1, 1);
      return AssistirControlador(buscar: () async => proxima, esperaLegenda: espera, agora: () => agora);
    }

    test('404 nos primeiros 90 s é "pedido"; depois é sem pedido', () async {
      final c = novo();
      proxima = (status: 404, json: null);
      await c.atualizar();
      expect(c.semPedido, isFalse);
      expect(c.pedido?.etapa, 'pedido');
      agora = agora.add(const Duration(seconds: 91));
      await c.atualizar();
      expect(c.semPedido, isTrue);
    });

    test('falha de rede mantém o que estava', () async {
      final c = novo();
      proxima = (status: 200, json: resposta('procurando'));
      await c.atualizar();
      proxima = null;
      await c.atualizar();
      expect(c.pedido?.etapa, 'procurando');
    });

    test('o círculo avança por etapa e só o download tem percentagem', () async {
      final c = novo();
      var antes = 0.0;
      for (final e in ['pedido', 'procurando', 'baixando', 'conferindo', 'legenda', 'pronto']) {
        proxima = (status: 200, json: resposta(e, pct: e == 'baixando' ? 40 : null));
        await c.atualizar();
        expect(c.progresso, greaterThan(antes), reason: e);
        expect(c.percentagem, e == 'baixando' ? 40 : null);
        antes = c.progresso;
      }
      expect(antes, 1);
    });

    test('começa sozinho com legenda; sem ela oferece "Assistir sem legenda"', () async {
      final c = novo();
      proxima = (status: 200, json: resposta('legenda', item: 'x'));
      await c.atualizar();
      expect(c.podeComecar, isFalse);
      expect(c.podeSemLegenda, isTrue);
      proxima = (status: 200, json: resposta('pronto', item: 'x', legenda: true));
      await c.atualizar();
      expect(c.podeComecar, isTrue);
      expect(c.podeSemLegenda, isFalse);
    });

    test('quem vê noutra língua não espera pela legenda', () async {
      final c = novo(espera: false);
      proxima = (status: 200, json: resposta('legenda', item: 'x'));
      await c.atualizar();
      expect(c.podeComecar, isTrue);
    });

    test('quando espera pela legenda', () {
      expect(esperaPelaLegenda(audio: 'auto', legenda: ''), isTrue);
      expect(esperaPelaLegenda(audio: '', legenda: 'por'), isTrue);
      expect(esperaPelaLegenda(audio: 'auto', legenda: 'eng'), isFalse);
      expect(esperaPelaLegenda(audio: 'eng', legenda: ''), isFalse);
      expect(esperaPelaLegenda(audio: 'por', legenda: 'pob'), isTrue);
    });
  });

  testWidgets('pronto e no ecrã: começa após 3 s; Cancelar trava', (tester) async {
    final tocados = <String>[];
    Widget ecra() => MaterialApp(
      home: AssistirEcra(
        titulo: 'Série',
        controlador: AssistirControlador(
          buscar: () async => (status: 200, json: resposta('pronto', item: 'ep1', legenda: true)),
          esperaLegenda: true,
        ),
        aoTocar: tocados.add,
      ),
    );
    await tester.pumpWidget(ecra());
    await tester.pump();
    expect(find.text('Cancelar'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(tocados, ['ep1']);

    tocados.clear();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(ecra());
    await tester.pump();
    await tester.tap(find.text('Cancelar'));
    await tester.pump(const Duration(seconds: 5));
    expect(tocados, isEmpty);
    await tester.tap(find.text('Assistir'));
    expect(tocados, ['ep1']);
    await tester.pumpWidget(const SizedBox());
  });
}
