import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jellyfin_preference/jellyfin_preference.dart';
import 'package:moonfin/auth/models/server.dart';
import 'package:moonfin/data/models/aggregated_item.dart';
import 'package:moonfin/data/services/app_update_service.dart';
import 'package:moonfin/preference/preference_constants.dart';
import 'package:moonfin/preference/user_preferences.dart';
import 'package:moonfin/t3cine/estado_conta.dart';
import 'package:moonfin/t3cine/por_comecar.dart';
import 'package:moonfin/t3cine/servidor_t3cine.dart';
import 'package:moonfin/t3cine/t3cine.dart';
import 'package:server_core/server_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

AggregatedItem item(String id, {String type = 'Movie', String? serie, Map<String, dynamic>? ud, Map<String, dynamic>? extra}) =>
    AggregatedItem(id: id, serverId: 's', rawData: {
      'Id': id,
      'Type': type,
      'SeriesId': ?serie,
      'UserData': ?ud,
      ...?extra,
    });

void main() {
  group('estado da subscrição', () {
    test('lê o que o painel devolve e escolhe texto e cor', () {
      final ok = EstadoConta.ler({'admin': false, 'estado': 'ok', 'pago_ate': '2027-01-05', 'dias': 14})!;
      expect(ok.texto, 'Ativa até 05/01');
      expect(ok.nivel, 0);
      final acaba = EstadoConta.ler({'admin': false, 'estado': 'acaba', 'pago_ate': '2027-01-05', 'dias': 2})!;
      expect(acaba.texto, 'Acaba em 2 dias');
      expect(acaba.nivel, 1);
      expect(EstadoConta.ler({'admin': false, 'estado': 'acaba', 'dias': 1})!.texto, 'Acaba amanhã');
      final ultimo = EstadoConta.ler({'admin': false, 'estado': 'ultimo', 'dias': 0})!;
      expect(ultimo.texto, 'Acaba hoje');
      expect(ultimo.nivel, 2);
    });

    test('admins e contas sem prazo não mostram etiqueta', () {
      expect(EstadoConta.ler({'admin': true})!.texto, isNull);
      expect(EstadoConta.ler({'admin': false, 'estado': 'sem_prazo'})!.texto, isNull);
      expect(EstadoConta.ler('lixo'), isNull);
    });
  });

  group('linha continuar / começar a ver', () {
    test('acrescenta o que nunca começou, sem repetir nem séries já começadas', () {
      final emCurso = [
        item('ep1', type: 'Episode', serie: 'serieA', ud: {'PlaybackPositionTicks': 100}),
        item('filmeX', ud: {'PlaybackPositionTicks': 5}),
      ];
      final novos = [
        item('serieA', type: 'Series'), // já em curso pelo episódio
        item('filmeX'), // já na linha
        item('serieB', type: 'Series', ud: {'UnplayedItemCount': 3}, extra: {'RecursiveItemCount': 3}),
        item('serieC', type: 'Series', ud: {'UnplayedItemCount': 2}, extra: {'RecursiveItemCount': 5}), // começada
        item('filmeY'),
        item('filmeZ', ud: {'PlayedPercentage': 12}),
        item('filmeY'), // repetido
      ];
      expect(T3cinePorComecar.semRepetir(emCurso, novos).map((i) => i.id), ['serieB', 'filmeY']);
    });
  });

  group('versão nova', () {
    test('lê versao.json do mini-PC', () {
      final r = parseVersaoT3cineParaTeste({'versao': '1.0.1', 'apk': 'https://t3cine.duckdns.org/app/t3cine.apk'});
      expect(r?.versao, '1.0.1');
      expect(r?.apk, 'https://t3cine.duckdns.org/app/t3cine.apk');
    });

    test('recusa respostas estranhas', () {
      expect(parseVersaoT3cineParaTeste({'versao': '1.0.1', 'apk': 'http://x/t3cine.apk'}), isNull);
      expect(parseVersaoT3cineParaTeste({'versao': '', 'apk': 'https://x/t3cine.apk'}), isNull);
      expect(parseVersaoT3cineParaTeste({'versao': '1.0.1', 'apk': 'https://x/outra.zip'}), isNull);
      expect(parseVersaoT3cineParaTeste([1]), isNull);
    });
  });

  group('servidor fixo', () {
    Server s(String id, String address) => Server(
          id: id,
          name: id,
          address: address,
          version: '10.11',
          serverType: ServerType.jellyfin,
          dateAdded: DateTime(2026),
          dateLastAccessed: DateTime(2026),
        );

    test('encontra o t3cine entre os servidores guardados', () {
      expect(ServidorT3cine.guardado([s('a', 'http://192.168.1.117:8096'), s('b', '${T3cine.servidor}/')])?.id, 'b');
      expect(ServidorT3cine.guardado([s('a', 'http://192.168.1.117:8096')]), isNull);
    });
  });

  group('ecrã inicial fixo', () {
    test('continuar/começar a ver e sugestões, sem barra de destaques, seja o que for que se escolheu', () async {
      SharedPreferences.setMockInitialValues({});
      final store = PreferenceStore();
      await store.init();
      final prefs = UserPreferences(store);
      await prefs.set(UserPreferences.mergeContinueWatchingNextUp, false);
      expect(prefs.activeHomeSectionConfigs.map((c) => c.type), [
        HomeSectionType.resume,
        HomeSectionType.nextUp,
        HomeSectionType.seerrTrending,
        HomeSectionType.seerrPopularSeries,
      ]);
      expect(prefs.effectiveMergeContinueWatchingNextUp, isTrue);
      expect(UserPreferences.isMediaBarModeEnabled(prefs.effectiveMediaBarMode), isFalse);
      expect(prefs.get(UserPreferences.seerrEnabled), isTrue);
    });
  });

  group('textos sem Seerr nem Moonfin', () {
    // estes descrevem a pasta real Downloads/Moonfin no telemóvel
    const excecoes = {'downloadsVisibleToOtherApps', 'saveToDownloadsFolderDescription'};
    for (final f in ['app_en.arb', 'app_pt.arb', 'app_pt_PT.arb', 'app_pt_BR.arb']) {
      test(f, () {
        final d = jsonDecode(File('lib/l10n/$f').readAsStringSync()) as Map<String, dynamic>;
        final maus = [
          for (final e in d.entries)
            if (!e.key.startsWith('@') &&
                !excecoes.contains(e.key) &&
                e.value is String &&
                RegExp(r'Seerr|Moonfin|Moonbase', caseSensitive: false)
                    .hasMatch((e.value as String).replaceAll(RegExp(r'\{[^}]*\}'), ''))) // {seerr} é marcador
              e.key,
        ];
        expect(maus, isEmpty);
      });
    }
  });
}
