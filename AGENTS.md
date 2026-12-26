# t3cine-app — guia para agentes

Fork do [Moonfin](https://github.com/Moonfin-Client/Moonfin-Core) (GPL-3.0) para os amigos do t3cine (Jellyfin no
mini-PC do dono). **Android** (telemóvel e Android TV, um APK) e **web** (`/web`). Projeto pessoal: sem review-pr / update-bruno.
Texto para o utilizador em **pt-PT**. O painel que gere amigos e pagamentos é `tetresbr/t3cine-painel`.

## Decisões (2026-12-22)
- Pacote `pt.t3cine.app`, nome "t3cine": instala-se ao lado do Moonfin. Versão própria (1.0.0) com a base Moonfin em
  `T3cine.versaoMoonfin`, mostrada no "Sobre" com a licença e o link para este repositório (público por causa da GPL).
- Só liga a `https://t3cine.duckdns.org` (`lib/t3cine/servidor_t3cine.dart` substitui a escolha de servidor; build de
  teste com `--dart-define=T3CINE_SERVER=...`). Sem assistente inicial.
- **Ecrã inicial fixo** (`T3cine.ecraFixo`, `T3cine.seccoes`): sem barra de destaques; uma linha "continuar / começar
  a ver" (a meio → próximo episódio → o que chegou e nunca começou, `T3cinePorComecar`, cada série uma vez) e as
  sugestões para pedir (em alta, séries populares). As definições do ecrã inicial e do ícone estão escondidas.
- Na linha, o que chegou há até 2 dias e nunca começou vai **à frente** (2026-12-25). Com a app aberta, a linha
  recarrega quando o Jellyfin avisa que a biblioteca mudou ou o socket volta a ligar
  (`lib/t3cine/recarregar_home.dart`); o foco fica no mesmo cartão, salvo no início da linha.
- Topo: "t3cine" + etiqueta da subscrição (`lib/t3cine/estado_conta.dart`) lida em `/conta/estado` do painel com o
  token de sessão do Jellyfin: "Ativa até dd/mm", amarela a ≤ 3 dias, vermelha no último dia; admins sem etiqueta;
  nunca o valor.
- **Nunca "Seerr"/"Moonfin"/"Moonbase" à vista**: `branding/marca_textos.py` reescreve en/pt/pt_PT/pt_BR (pedidos,
  Descobrir, t3cine) e `test/t3cine` falha se aparecer algum. Exceção: o texto da pasta real `Downloads/Moonfin`.
- Sem Firebase (o projeto do Moonfin só conhece o pacote dele) → sem push; as mensagens do painel aparecem ao abrir a app.
- Versões novas: `versao.json` no mini-PC (não o GitHub do Moonfin), a app oferece-se para instalar.
- Atualizar com o Moonfin só nas versões principais ou a pedido do dono.

## Só o essencial (2026-12-25)
Fica: ecrã inicial, pesquisa, pedidos, bibliotecas, detalhes, player (áudio e legendas), conta e "Sobre". APK só ARM.
- **Apagados** (telas, rotas, testes): administração, TV ao vivo (rotas), livros/leitor, jogos, música (rotas), pdfium e
  extratores; entrada Emby/Plex.
- **Só escondidos, o código continua** porque está preso ao player, ecrã inicial e detalhes: assistir junto
  (Watch Party/SyncPlay), download para ver offline, suporte interno a Emby/Silo.
- Ao juntar uma versão do Moonfin, os ficheiros apagados dão conflito "apagado por nós": manter apagados.
- Testes: correr `test/t3cine` e os das áreas mexidas; a suíte inteira demora mais de 12 min e tem ~150 falhas
  anteriores à t3cine.

## Web (2026-12-26)
- `https://t3cine.duckdns.org/web/` é a t3cine em browser (o mesmo código). O Caddy do mini-PC (`/etc/caddy/Caddyfile`,
  cópia em `~/media-stack/edge/`; mudar pede sudo do dono) serve `publico/web/`; a interface do Jellyfin fica só em casa,
  em `:8096/web`. O APK continua nativo (decisão do dono) e a escolha de downloads não muda por causa do browser.
- Publicar: `distribuir/publicar-web.sh` (`--so-compilar` para só compilar).
- No browser o `dart:io` compila mas rebenta: em `lib/t3cine/` usar `package:http` (`test/t3cine/web_test.dart`).

## Marca
`branding/gerar.py <pasta> [--instalar]` (Pillow + fontTools, Inter) gera ícone "t3" âmbar #F5B841 sobre #0D0E12,
banner da TV, arranque e logótipos, com os nomes de ficheiro do Moonfin (`ic_launcher*`, `moonfin_tv_banner.png`,
`assets/images/splash.png`, `logo_and_text.png`, `assets/icons/moonfin.png`, `moonfin_logo.svg`).

## Alterações ao Moonfin
Todas marcadas com `t3cine:` (procurar com `grep -rn "t3cine:" lib android`). Código próprio em `lib/t3cine/`.

## Compilar
- Flutter 3.47.9 em `~/.local/opt/flutter`, SDK Android em `~/Android/Sdk` (NDK 28.2.13676358, cmake 3.22.1).
- **JDK 17** em `~/.local/opt/jdk17` (Temurin; `cacerts` ligado ao do sistema por causa do Cato) e `flutter config
  --jdk-dir` a apontar para lá: com o Java 21 do sistema o plugin file_picker falha (alvo JVM 17 vs 21).
- Chave: `~/.config/t3cine-app/{t3cine.jks,keystore.properties}` (ou `T3CINE_KEYS`); cópia no mini-PC em
  `~/.config/t3cine-app` (backup diário home-server). **Sem ela o build de release falha de propósito.** Perdê-la
  obriga todos a desinstalar.
```bash
export JAVA_HOME=$HOME/.local/opt/jdk17 ANDROID_HOME=$HOME/Android/Sdk PATH=$JAVA_HOME/bin:$HOME/.local/opt/flutter/bin:$PATH
flutter build apk --release --flavor mobile --target-platform android-arm,android-arm64 --dart-define=DISTRIBUTION_CHANNEL=apk
distribuir/publicar.sh            # APK + versao.json + página em https://t3cine.duckdns.org/app/
```
Subir a versão em `pubspec.yaml` (`1.0.1+101`, o número depois do + sobe sempre) antes de publicar.

## Testes
Os testes no anfitrião precisam de um `clang` (hooks nativos); sem o pacote do sistema serve um invólucro do
`ziglang` (`python -m ziglang cc`) no PATH.
```bash
flutter test test/t3cine                                     # partes da t3cine
flutter test --dart-define=T3CINE_ECRA_FIXO=false <testes>   # testes do Moonfin (o ecrã fixo parte os do ecrã configurável)
```

## Juntar uma versão nova do Moonfin
`git fetch upstream --tags && git merge <tag>`; resolver conflitos nas linhas `t3cine:`; correr
`branding/marca_textos.py` e `flutter gen-l10n`; atualizar `T3cine.versaoMoonfin`; testes; build; publicar.

## Casca (APK = web)

`lib/main_casca.dart` + `lib/t3cine/casca/`: APK que só abre `/web`. Teste (instala ao lado): `MOONFIN_TEST_ID_SUFFIX=.teste flutter build apk --release --flavor mobile -t lib/main_casca.dart`.
