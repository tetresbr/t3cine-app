import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:server_core/server_core.dart';

import 't3cine.dart';

/// Estado da subscrição devolvido pelo painel em `/conta/estado`.
class EstadoConta {
  final bool admin;
  final String estado; // ok | acaba | ultimo | sem_prazo | sem_conta | cortado | desativado
  final DateTime? pagoAte;
  final int dias;

  const EstadoConta({required this.admin, required this.estado, this.pagoAte, this.dias = 0});

  static EstadoConta? ler(Object? json) {
    if (json is! Map) return null;
    final admin = json['admin'] == true;
    return EstadoConta(
      admin: admin,
      estado: json['estado']?.toString() ?? (admin ? 'admin' : ''),
      pagoAte: DateTime.tryParse(json['pago_ate']?.toString() ?? ''),
      dias: (json['dias'] as num?)?.toInt() ?? 0,
    );
  }

  /// O texto da etiqueta, ou null quando não há nada a mostrar (admins, sem prazo).
  String? get texto {
    if (admin) return null;
    switch (estado) {
      case 'ok':
        final d = pagoAte;
        return d == null ? null : 'Ativa até ${_dd(d.day)}/${_dd(d.month)}';
      case 'acaba':
        return dias == 1 ? 'Acaba amanhã' : 'Acaba em $dias dias';
      case 'ultimo':
        return 'Acaba hoje';
      default:
        return null;
    }
  }

  /// 0 normal, 1 aviso (amarelo), 2 último dia (vermelho).
  int get nivel => switch (estado) { 'acaba' => 1, 'ultimo' => 2, _ => 0 };

  static String _dd(int n) => n.toString().padLeft(2, '0');
}

/// Pergunta ao painel, com o token de sessão do Jellyfin, até quando a pessoa tem acesso.
class EstadoContaServico {
  EstadoContaServico._();
  static final instancia = EstadoContaServico._();

  final estado = ValueNotifier<EstadoConta?>(null);
  DateTime? _ultima;
  String? _token;

  Future<void> atualizar({bool forcar = false}) async {
    if (!GetIt.instance.isRegistered<MediaServerClient>()) return;
    final token = GetIt.instance<MediaServerClient>().accessToken;
    if (token == null || token.isEmpty) {
      estado.value = null;
      return;
    }
    final agora = DateTime.now();
    if (!forcar && token == _token && _ultima != null && agora.difference(_ultima!) < const Duration(minutes: 30)) {
      return;
    }
    if (token != _token) estado.value = null;
    _token = token;
    _ultima = agora;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final req = await client.getUrl(Uri.parse(T3cine.estadoUrl));
      req.headers.set('X-Emby-Token', token);
      final res = await req.close().timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) {
        await res.drain<void>();
        return;
      }
      estado.value = EstadoConta.ler(jsonDecode(await res.transform(utf8.decoder).join()));
    } catch (_) {
      // sem rede ou painel em baixo: fica o que estava
    } finally {
      client.close(force: true);
    }
  }
}

/// "t3cine" e, para amigos, a etiqueta da subscrição. Vai no início da barra do topo.
class T3cineMarca extends StatefulWidget {
  const T3cineMarca({super.key});

  @override
  State<T3cineMarca> createState() => _T3cineMarcaState();
}

class _T3cineMarcaState extends State<T3cineMarca> {
  static const ambar = Color(0xFFF5B841);

  @override
  void initState() {
    super.initState();
    unawaited(EstadoContaServico.instancia.atualizar());
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(width: 10),
        const Text(
          't3cine',
          style: TextStyle(color: ambar, fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: .3),
        ),
        ValueListenableBuilder<EstadoConta?>(
          valueListenable: EstadoContaServico.instancia.estado,
          builder: (context, e, _) {
            final texto = e?.texto;
            if (texto == null) return const SizedBox.shrink();
            final cor = switch (e!.nivel) {
              2 => const Color(0xFFE5484D),
              1 => const Color(0xFFFFD43B),
              _ => ambar,
            };
            return Padding(
              padding: const EdgeInsetsDirectional.only(start: 10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: cor.withValues(alpha: e.nivel == 0 ? 0.14 : 0.9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  texto,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: e.nivel == 0 ? ambar : const Color(0xFF14110A),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
