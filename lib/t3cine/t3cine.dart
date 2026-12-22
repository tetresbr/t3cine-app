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

  static const seccoes = <HomeSectionConfig>[
    HomeSectionConfig(type: HomeSectionType.resume, enabled: true, order: 0),
    HomeSectionConfig(type: HomeSectionType.nextUp, enabled: true, order: 1),
    HomeSectionConfig(type: HomeSectionType.seerrTrending, enabled: true, order: 2),
    HomeSectionConfig(type: HomeSectionType.seerrPopularSeries, enabled: true, order: 3),
  ];
}
