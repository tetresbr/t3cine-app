import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:jellyfin_preference/jellyfin_preference.dart';
import 'package:mocktail/mocktail.dart';
import 'package:moonfin/auth/repositories/user_repository.dart';
import 'package:moonfin/data/models/aggregated_item.dart';
import 'package:moonfin/data/repositories/offline_repository.dart';
import 'package:moonfin/data/services/plugin_sync_service.dart';
import 'package:moonfin/data/viewmodels/item_detail_view_model.dart';
import 'package:moonfin/l10n/app_localizations.dart';
import 'package:moonfin/preference/seerr_preferences.dart';
import 'package:moonfin/preference/user_preferences.dart';
import 'package:moonfin/ui/screens/detail/item_detail_screen.dart';
import 'package:moonfin/util/platform_detection.dart';
import 'package:playback_core/playback_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ViewModel extends Mock implements ItemDetailViewModel {}

class _Sync extends Mock implements PluginSyncService {}

class _SeerrPrefs extends Mock implements SeerrPreferences {}

class _Users extends Mock implements UserRepository {}

class _Offline extends Mock implements OfflineRepository {}

class _Playback extends Mock implements PlaybackManager {}

class _Queue extends Mock implements QueueService {}

AggregatedItem _movie({required bool played, Duration? position}) =>
    AggregatedItem(
      id: 'movie-1',
      serverId: 'server-1',
      rawData: {
        'Id': 'movie-1',
        'Name': 'Movie',
        'Type': 'Movie',
        'RunTimeTicks': const Duration(minutes: 90).inMicroseconds * 10,
        'UserData': {
          'Played': played,
          'IsFavorite': false,
          'PlaybackPositionTicks':
              (position ?? Duration.zero).inMicroseconds * 10,
        },
      },
    );

void main() {
  setUp(() async {
    await GetIt.instance.reset();
    SharedPreferences.setMockInitialValues({});
    final store = PreferenceStore();
    await store.init();
    GetIt.instance.registerSingleton<UserPreferences>(UserPreferences(store));

    final sync = _Sync();
    when(() => sync.seerrAvailable).thenReturn(false);
    GetIt.instance.registerSingleton<PluginSyncService>(sync);

    final seerrPrefs = _SeerrPrefs();
    when(() => seerrPrefs.showRequestStatus).thenReturn(false);
    GetIt.instance.registerSingleton<SeerrPreferences>(seerrPrefs);

    final users = _Users();
    when(() => users.currentUserStream).thenAnswer((_) => const Stream.empty());
    GetIt.instance.registerSingleton<UserRepository>(users);

    final offline = _Offline();
    when(() => offline.getItem(any())).thenAnswer((_) async => null);
    GetIt.instance.registerSingleton<OfflineRepository>(offline);

    final queue = _Queue();
    final playback = _Playback();
    when(() => playback.queueService).thenReturn(queue);
    GetIt.instance.registerSingleton<PlaybackManager>(playback);
  });

  tearDown(() async {
    PlatformDetection.setInterfaceLayout(InterfaceLayout.automatic);
    await GetIt.instance.reset();
  });

  // O dono não encontrava onde remover um título: o botão tem de estar à vista
  // na página, no computador e no telemóvel, sem abrir menus.
  for (final tipo in ['Episode', 'Season']) {
    testWidgets('Remover à vista na página de $tipo, e é a série que sai', (tester) async {
      PlatformDetection.setInterfaceLayout(InterfaceLayout.desktop);
      tester.view.physicalSize = const Size(1366, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final vm = _ViewModel();
      when(() => vm.item).thenReturn(AggregatedItem(
        id: 'filho-1',
        serverId: 'server-1',
        rawData: {
          'Id': 'filho-1', 'Name': 'Piloto', 'Type': tipo,
          'SeriesId': 'serie-1', 'SeriesName': 'Dexter',
        },
      ));
      when(() => vm.episodes).thenReturn(const []);
      when(() => GetIt.instance<OfflineRepository>().getSeasonEpisodes(any()))
          .thenAnswer((_) async => const []);
      when(() => vm.isSeerrOnly).thenReturn(false);
      when(() => vm.actionsSettled).thenReturn(true);
      when(() => vm.supportsPersonalRating).thenReturn(false);
      when(() => vm.searchesYouTubeForTrailer).thenReturn(false);
      when(() => vm.features).thenReturn(const []);
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: const [Locale('en')],
        home: Scaffold(
          body: Padding(
          padding: const EdgeInsets.only(top: 300),
          child: SingleChildScrollView(
            child: DetailActionButtons(
              viewModel: vm,
              itemId: 'filho-1',
              onSelectedMediaSourceChanged: (_) {},
              modernStyle: true,
              frosted: true,
              overflowAsMenu: true,
              maxVisibleButtonsOverride: 6,
            ),
          ),
        ),
        ),
      ));
      await tester.pump(const Duration(seconds: 1));
      tester.takeException();
      await tester.ensureVisible(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      expect(find.textContaining('Dexter'), findsOneWidget);
    });
  }

  for (final (nome, modern, largura) in [
    ('computador (frost)', false, 1366.0),
    ('telemóvel (modern)', true, 390.0),
  ]) {
    testWidgets('Remover à vista no $nome', (tester) async {
      PlatformDetection.setInterfaceLayout(
        largura < 600 ? InterfaceLayout.phone : InterfaceLayout.desktop,
      );
      tester.view.physicalSize = Size(largura, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final vm = _ViewModel();
      when(() => vm.item).thenReturn(_movie(played: false));
      when(() => vm.episodes).thenReturn(const []);
      when(() => GetIt.instance<OfflineRepository>().getSeasonEpisodes(any()))
          .thenAnswer((_) async => const []);
      when(() => vm.isSeerrOnly).thenReturn(false);
      when(() => vm.actionsSettled).thenReturn(true);
      when(() => vm.supportsPersonalRating).thenReturn(false);
      when(() => vm.searchesYouTubeForTrailer).thenReturn(false);
      when(() => vm.features).thenReturn(const []);

      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: const [Locale('en')],
        home: Scaffold(
          body: Padding(
          padding: const EdgeInsets.only(top: 300),
          child: SingleChildScrollView(
            child: DetailActionButtons(
              viewModel: vm,
              itemId: 'movie-1',
              onSelectedMediaSourceChanged: (_) {},
              modernStyle: true,
              frosted: !modern,
              centerRow: !modern,
              overflowAsMenu: !modern,
              maxVisibleButtonsOverride: modern ? null : 6,
              capsAll: !modern,
              omitTrackButtons: !modern,
            ),
          ),
        ),
        ),
      ));
      await tester.pump(const Duration(seconds: 1));
      tester.takeException();

      expect(find.text('Remover'), findsOneWidget);
      await tester.ensureVisible(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      expect(find.text('Remover da minha biblioteca'), findsOneWidget);
    });
  }
}
