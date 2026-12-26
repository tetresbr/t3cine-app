import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:path_provider/path_provider.dart';

import '../data/services/app_update_service.dart';
import '../util/app_distribution.dart' show AppDistribution;

/// Descarrega o APK e abre o instalador do Android. Devolve 'ok' ou
/// 'permissao' (falta deixar a app instalar apps).
Future<String> descarregarEInstalar(Uri apk, String versao, void Function(double) progresso) async {
  final pasta = await getTemporaryDirectory();
  final ficheiro = File('${pasta.path}/t3cine-$versao.apk');
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final res = await (await client.getUrl(apk)).close();
    if (res.statusCode != 200) throw HttpException('estado ${res.statusCode}', uri: apk);
    // já descarregado (por exemplo, antes de dar a permissão): não repete
    if (await ficheiro.exists() && await ficheiro.length() == res.contentLength) {
      await res.listen(null).cancel();
    } else {
      final sink = ficheiro.openWrite();
      var feito = 0;
      try {
        await for (final parte in res) {
          sink.add(parte);
          feito += parte.length;
          if (res.contentLength > 0) progresso(feito / res.contentLength);
        }
      } finally {
        await sink.close();
      }
      if (res.contentLength > 0 && feito != res.contentLength) {
        throw const HttpException('download incompleto');
      }
    }
  } finally {
    client.close();
  }
  const canal = MethodChannel('pt.t3cine/instalar');
  return await canal.invokeMethod<String>('instalar', {'path': ficheiro.path}) ?? 'ok';
}

/// Procura versão nova sempre que a app abre (sem o intervalo de um dia do
/// Moonfin) e oferece Instalar / Depois.
class T3cineAtualizacao {
  T3cineAtualizacao._();

  static bool _aberto = false;

  static Future<void> verificarAoAbrir(BuildContext context) async {
    if (_aberto || kIsWeb || !Platform.isAndroid || !AppDistribution.supportsInAppUpdates) return;
    if (!GetIt.instance.isRegistered<AppUpdateService>()) return;
    _aberto = true;
    try {
      final update = await GetIt.instance<AppUpdateService>().checkForUpdateNow();
      // não interrompe o que estiver por cima do ecrã inicial (um vídeo, por exemplo)
      if (update == null || !context.mounted || ModalRoute.of(context)?.isCurrent == false) return;
      await mostrar(context, update);
    } finally {
      _aberto = false;
    }
  }

  static Future<void> mostrar(BuildContext context, DesktopUpdateInfo update) => showDialog<void>(
    context: context,
    builder: (_) => DialogoAtualizacao(
      versao: update.version,
      instalar: (p) => descarregarEInstalar(update.downloadUri, update.version, p),
    ),
  );
}

class DialogoAtualizacao extends StatefulWidget {
  const DialogoAtualizacao({super.key, required this.versao, required this.instalar});

  final String versao;
  final Future<String> Function(void Function(double)) instalar;

  @override
  State<DialogoAtualizacao> createState() => _DialogoAtualizacaoState();
}

class _DialogoAtualizacaoState extends State<DialogoAtualizacao> {
  double? _progresso;
  String? _aviso;

  Future<void> _instalar() async {
    setState(() {
      _progresso = 0;
      _aviso = null;
    });
    String aviso;
    try {
      final r = await widget.instalar((p) {
        if (mounted) setState(() => _progresso = p);
      });
      aviso = r == 'permissao'
          ? 'No Android, permita ao t3cine instalar apps, volte e carregue em Instalar.'
          : 'A abrir o instalador…';
    } catch (e) {
      debugPrint('[t3cine] atualização falhou: $e');
      aviso = 'Não foi possível descarregar a atualização. Tente outra vez.';
    }
    if (!mounted) return;
    setState(() {
      _progresso = null;
      _aviso = aviso;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = _progresso;
    return AlertDialog(
      title: Text('Versão ${widget.versao} disponível'),
      content: p != null
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LinearProgressIndicator(value: p),
                const SizedBox(height: 8),
                Text('A descarregar… ${(p * 100).round()}%'),
              ],
            )
          : Text(_aviso ?? 'Quer instalar agora?'),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).maybePop(), child: const Text('Depois')),
        FilledButton(autofocus: true, onPressed: p == null ? _instalar : null, child: const Text('Instalar')),
      ],
    );
  }
}
