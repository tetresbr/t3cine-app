import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import 't3cine/atualizacao.dart';
import 't3cine/casca/casca.dart';
import 't3cine/t3cine.dart';

// t3cine: APK que só mostra a web.
// flutter build apk --release --flavor mobile -t lib/main_casca.dart

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: CascaT3cine(janela: _JanelaAndroid(), aoAbrir: _verAtualizacao),
    ),
  );
}

/// Enquanto um vídeo toca, o ecrã não se apaga.
const _vigiarVideo = '''
if (!window.t3cineVigia) {
  window.t3cineVigia = true;
  for (const [ev, v] of [['playing', '1'], ['pause', '0'], ['ended', '0'], ['emptied', '0']]) {
    document.addEventListener(ev, () => T3cineEcra.postMessage(v), true);
  }
}
''';

class _JanelaAndroid implements JanelaWeb {
  late final WebViewController _web;

  @override
  void abrir(EventosJanela eventos) {
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..addJavaScriptChannel(
        'T3cineEcra',
        onMessageReceived: (m) => WakelockPlus.toggle(enable: m.message == '1'),
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) => _web.runJavaScript(_vigiarVideo),
          onWebResourceError: (e) {
            if (e.isForMainFrame ?? false) eventos.falhou();
          },
        ),
      )
      ..loadRequest(Uri.parse('${T3cine.servidor}/web/'));
    final android = _web.platform as AndroidWebViewController;
    android.setMediaPlaybackRequiresUserGesture(false);
    android.setCustomWidgetCallbacks(
      onShowCustomWidget: (video, aoFechar) {
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
        eventos.ecraInteiro(video, () {
          _ecraNormal();
          aoFechar();
        });
      },
      onHideCustomWidget: () {
        _ecraNormal();
        eventos.fimEcraInteiro();
      },
    );
  }

  void _ecraNormal() => SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  @override
  Widget ver() => WebViewWidget(controller: _web);
  @override
  Future<bool> podeVoltar() => _web.canGoBack();
  @override
  Future<void> voltar() => _web.goBack();
  @override
  Future<void> recarregar() => _web.loadRequest(Uri.parse('${T3cine.servidor}/web/'));
}

Future<void> _verAtualizacao(BuildContext context) async {
  final instalada = await PackageInfo.fromPlatform();
  // o pacote de teste não se atualiza: o APK publicado é o outro
  if (instalada.packageName != 'pt.t3cine.app') return;
  final http = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final res = await (await http.getUrl(Uri.parse('${T3cine.servidor}/app/versao.json'))).close();
    if (res.statusCode != 200) return;
    final dados = jsonDecode(await res.transform(utf8.decoder).join()) as Map<String, dynamic>;
    final versao = dados['versao'] as String;
    if (!maisNova(versao, instalada.version) || !context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => DialogoAtualizacao(
        versao: versao,
        instalar: (p) => descarregarEInstalar(Uri.parse(dados['apk'] as String), versao, p),
      ),
    );
  } catch (e) {
    debugPrint('[t3cine] atualização: $e');
  } finally {
    http.close();
  }
}
