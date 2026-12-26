/// Tudo o que é próprio da app t3cine (fork do Moonfin). As alterações ao código
/// do Moonfin estão marcadas com `t3cine:` para facilitar juntar versões novas.
library;

import '../preference/home_section_config.dart';
import '../preference/preference_constants.dart';

class T3cine {
  const T3cine._();

  /// O único servidor a que a app liga. Pode ser trocado num build de teste
  /// com `--dart-define=T3CINE_SERVER=...`.
  static const servidor = String.fromEnvironment(
    'T3CINE_SERVER',
    defaultValue: 'https://t3cine.duckdns.org',
  );

  /// Versão do Moonfin em que esta versão da t3cine se baseia.
  static const versaoMoonfin = '3.2.0';

  /// Código-fonte (a GPL-3.0 obriga a dá-lo a quem usa a app).
  static const codigo = 'https://github.com/tetresbr/t3cine-app';

  /// Versão mais recente publicada no mini-PC: `{"versao","apk","notas"}`.
  static const versaoUrl = '$servidor/app/versao.json';

  /// Estado da subscrição do próprio, pelo painel (token de sessão do Jellyfin).
  static const estadoUrl = '$servidor/conta/estado';

  /// Ecrã inicial igual para todos e sem opção de o mudar:
  /// continuar/começar a ver (uma linha) e sugestões para pedir.
  /// Desligado só para correr os testes do Moonfin (`--dart-define=T3CINE_ECRA_FIXO=false`).
  static const ecraFixo = bool.fromEnvironment('T3CINE_ECRA_FIXO', defaultValue: true);

  static const remover = 'Remover da minha biblioteca';

  static String perguntaRemover(String nome) =>
      'Tirar "$nome" da sua biblioteca? Quem também o vê continua com ele.';

  static const seccoes = <HomeSectionConfig>[
    HomeSectionConfig(type: HomeSectionType.resume, enabled: true, order: 0),
    HomeSectionConfig(type: HomeSectionType.nextUp, enabled: true, order: 1),
    HomeSectionConfig(type: HomeSectionType.seerrTrending, enabled: true, order: 2),
    HomeSectionConfig(type: HomeSectionType.seerrPopularSeries, enabled: true, order: 3),
  ];

  /// Preferências trancadas: a app lê sempre estes valores, escolha a pessoa
  /// o que escolher ou venha o que vier sincronizado do servidor.
  /// Barra: só Início, Pesquisar, Bibliotecas e Definições (+ mensagens, quando as há).
  static const travas = <String, Object>{
    'pref_show_shuffle_button': false,
    'pref_show_genres_button': false,
    'pref_show_favorites_button': false,
    'pref_show_live_tv_button': false,
    'pref_show_seerr_button': false,
    'pref_show_calendar_button': false,
    'pref_show_downloads_button': false,
    'pref_show_syncplay_button': false,
    'pref_syncplay_enabled': false, // sem assistir junto
    'pref_show_friends_button': false,
    'pref_show_server_messages_button': true,
    'pref_show_libraries_in_toolbar': true,
    'pref_bottom_navbar_tabs': 'search,libraries',
    'seerr_enabled': true,
    'pref_merge_continue_watching_next_up': true,
  };
}
