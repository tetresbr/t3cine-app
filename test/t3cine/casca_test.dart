import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonfin/t3cine/casca/casca.dart';

class _Janela implements JanelaWeb {
  int historico = 0;
  int voltou = 0;
  int recarregou = 0;
  int saiuDoEcraInteiro = 0;
  late EventosJanela eventos;

  @override
  void abrir(EventosJanela e) => eventos = e;
  @override
  Widget ver() => const Text('PAGINA');
  @override
  Future<bool> podeVoltar() async => historico > 0;
  @override
  Future<void> voltar() async => voltou++;
  @override
  Future<void> recarregar() async => recarregou++;
}

void main() {
  late _Janela janela;
  var saiu = 0;

  Future<void> abrir(WidgetTester tester) async {
    janela = _Janela();
    saiu = 0;
    await tester.pumpWidget(
      MaterialApp(home: CascaT3cine(janela: janela, sair: () => saiu++)),
    );
  }

  Future<void> voltar(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pump();
  }

  testWidgets('voltar anda para trás na página; no início sai da app', (tester) async {
    await abrir(tester);
    janela.historico = 2;
    await voltar(tester);
    expect((janela.voltou, saiu), (1, 0));
    janela.historico = 0;
    await voltar(tester);
    expect((janela.voltou, saiu), (1, 1));
  });

  testWidgets('em ecrã inteiro, voltar só fecha o ecrã inteiro', (tester) async {
    await abrir(tester);
    janela.historico = 2;
    janela.eventos.ecraInteiro(const Text('VIDEO'), () => janela.saiuDoEcraInteiro++);
    await tester.pump();
    expect(find.text('VIDEO'), findsOneWidget);
    await voltar(tester);
    expect((janela.saiuDoEcraInteiro, janela.voltou, saiu), (1, 0, 0));
    expect(find.text('VIDEO'), findsNothing);
  });

  testWidgets('sem rede mostra Tentar outra vez, que recarrega', (tester) async {
    await abrir(tester);
    janela.eventos.falhou();
    await tester.pump();
    await tester.tap(find.text('Tentar outra vez'));
    await tester.pump();
    expect(janela.recarregou, 1);
    expect(find.text('Tentar outra vez'), findsNothing);
  });

  test('só oferece atualização quando a versão publicada é mais nova', () {
    expect(maisNova('1.0.6', '1.0.5'), isTrue);
    expect(maisNova('1.0.10', '1.0.9'), isTrue);
    expect(maisNova('1.0.5', '1.0.5'), isFalse);
    expect(maisNova('1.0.4', '1.0.5'), isFalse);
  });
}
