import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonfin/t3cine/atualizacao.dart';

void main() {
  Widget app(Future<String> Function(void Function(double)) instalar) => MaterialApp(
    home: Scaffold(body: DialogoAtualizacao(versao: '1.0.4', instalar: instalar)),
  );

  testWidgets('há Instalar e Depois; Instalar descarrega e abre o instalador', (tester) async {
    var vezes = 0;
    await tester.pumpWidget(app((progresso) async {
      vezes++;
      progresso(1);
      return 'ok';
    }));
    expect(find.text('Depois'), findsOneWidget);
    await tester.tap(find.text('Instalar'));
    await tester.pumpAndSettle();
    expect(vezes, 1);
  });

  testWidgets('sem permissão do Android explica e deixa tentar outra vez', (tester) async {
    await tester.pumpWidget(app((_) async => 'permissao'));
    await tester.tap(find.text('Instalar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('permita'), findsOneWidget);
    expect(find.text('Instalar'), findsOneWidget);
  });

  testWidgets('falha no download mostra o erro', (tester) async {
    await tester.pumpWidget(app((_) async => throw Exception('rede')));
    await tester.tap(find.text('Instalar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Não foi possível'), findsOneWidget);
  });
}
