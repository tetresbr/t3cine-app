import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A t3cine também corre no browser (`/web`), onde `dart:io` compila mas rebenta
/// ao ser usado. Só a atualização do APK o pode usar, atrás de `kIsWeb`.
void main() {
  test('o código da t3cine não usa dart:io no browser', () {
    final maus = [
      for (final f in Directory('lib/t3cine').listSync().whereType<File>())
        if (!f.path.endsWith('atualizacao.dart') && f.readAsStringSync().contains("import 'dart:io'")) f.path,
    ];
    expect(maus, isEmpty);
    expect(File('lib/t3cine/atualizacao.dart').readAsStringSync(), contains('kIsWeb ||'));
  });
}
