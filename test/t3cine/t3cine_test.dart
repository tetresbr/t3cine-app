import 'dart:convert';
import 'dart:async';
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
import 'package:moonfin/t3cine/recarregar_home.dart';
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

  group('novidades à frente', () {
    final agora = DateTime.utc(2026, 12, 25, 12);
    AggregatedItem chegou(String id, int horas, {String type = 'Movie', Map<String, dynamic>? ud}) => item(id,
        type: type, ud: ud, extra: {'DateCreated': agora.subtract(Duration(hours: horas)).toIso8601String()});

    test('o que chegou há até 2 dias vai para a frente; o resto fica atrás do que está em curso', () {
      final emCurso = [item('ep1', type: 'Episode', serie: 'serieA', ud: {'PlaybackPositionTicks': 100})];
      final novos = [chegou('nova', 1), chegou('ontem', 30), chegou('antiga', 72), item('semData')];
      expect(T3cinePorComecar.linha(emCurso, novos, agora: agora).map((i) => i.id),
          ['nova', 'ontem', 'ep1', 'antiga', 'semData']);
    });

    test('o que já começou não salta para a frente', () {
      final emCurso = [item('filmeX', ud: {'PlaybackPositionTicks': 5})];
      expect(T3cinePorComecar.linha(emCurso, [chegou('filmeX', 1)], agora: agora).map((i) => i.id), ['filmeX']);
    });
  });

  group('a biblioteca mudou com a app aberta', () {
    const espera = Duration(milliseconds: 30);
    late StreamController<ServerWebSocketMessage> eventos;
    late StreamController<void> ligacoes;
    late T3cineRecarregarHome ouvinte;
    var recargas = 0;

    setUp(() {
      recargas = 0;
      eventos = StreamController.broadcast();
      ligacoes = StreamController.broadcast();
      ouvinte = T3cineRecarregarHome(
          eventos: eventos.stream, ligacoes: ligacoes.stream, recarregar: () => recargas++, espera: espera);
    });
    tearDown(() => ouvinte.dispose());

    Future<void> passar() => Future<void>.delayed(espera * 4);
    const chegada = LibraryChangedMessage(itemsAdded: ['x']);

    test('uma rajada de avisos recarrega uma só vez', () async {
      eventos..add(chegada)..add(chegada)..add(const LibraryChangedMessage(itemsRemoved: ['y']));
      await passar();
      expect(recargas, 1);
    });

    test('avisos sem entradas nem saídas não recarregam', () async {
      eventos.add(const LibraryChangedMessage(itemsUpdated: ['x']));
      await passar();
      expect(recargas, 0);
    });

    test('ao voltar a ligar o socket recarrega', () async {
      ligacoes.add(null);
      await passar();
      expect(recargas, 1);
    });

    test('depois de fechar não recarrega', () async {
      eventos.add(chegada);
      await Future<void>.delayed(Duration.zero);
      ouvinte.dispose();
      await passar();
      expect(recargas, 0);
    });
  });

  test('sem assistir junto', () {
    expect(T3cine.travas[UserPreferences.syncPlayEnabled.key], false);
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
