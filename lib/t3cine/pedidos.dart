import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../util/focus/dpad_keys.dart';
import 'painel_api.dart';

/// Um pedido ainda não pronto, de `/conta/pedidos`.
class PedidoEmCurso {
  final String tipo; // tv | movie
  final int tmdb;
  final int? temporada;
  final String titulo;
  final String texto;
  final int? pct;

  const PedidoEmCurso({
    required this.tipo,
    required this.tmdb,
    this.temporada,
    this.titulo = '',
    this.texto = '',
    this.pct,
  });

  String get rotulo => '$titulo · ${pct != null ? '$pct%' : texto}';
}

List<PedidoEmCurso> lerPedidos(Object? json) {
  final lista = json is Map ? json['pedidos'] : null;
  if (lista is! List) return const [];
  return [
    for (final p in lista)
      if (p is Map && p['tmdb'] is num)
        PedidoEmCurso(
          tipo: p['tipo']?.toString() ?? 'movie',
          tmdb: (p['tmdb'] as num).toInt(),
          temporada: (p['temporada'] as num?)?.toInt(),
          titulo: p['titulo']?.toString() ?? '',
          texto: p['texto']?.toString() ?? '',
          pct: p['etapa'] == 'baixando' ? (p['pct'] as num?)?.toInt() : null,
        ),
  ];
}

/// No cabeçalho do início: o progresso do que foi pedido e ainda não está pronto.
class PedidosEmCurso extends StatefulWidget {
  const PedidosEmCurso({
    super.key,
    required this.focusNode,
    required this.onDown,
    required this.aoAbrir,
    this.buscar = _buscar,
  });

  final FocusNode focusNode;
  final VoidCallback onDown;
  final void Function(PedidoEmCurso) aoAbrir;
  final Future<RespostaPainel?> Function() buscar;

  static Future<RespostaPainel?> _buscar() => painelGet('/conta/pedidos');

  @override
  State<PedidosEmCurso> createState() => _PedidosEmCursoState();
}

class _PedidosEmCursoState extends State<PedidosEmCurso> {
  List<PedidoEmCurso> _pedidos = const [];
  Timer? _timer;
  bool _foco = false;

  @override
  void initState() {
    super.initState();
    unawaited(_atualizar());
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (ModalRoute.of(context)?.isCurrent != false) unawaited(_atualizar());
    });
  }

  Future<void> _atualizar() async {
    final r = await widget.buscar();
    if (!mounted || r == null || (r.status != 200 && r.status != 404)) return;
    setState(() => _pedidos = lerPedidos(r.json));
  }

  Future<void> _abrir() async {
    if (_pedidos.length == 1) return widget.aoAbrir(_pedidos.first);
    final escolhido = await showDialog<PedidoEmCurso>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Pedidos em curso'),
        children: [
          for (final (i, p) in _pedidos.indexed)
            ListTile(autofocus: i == 0, title: Text(p.rotulo), onTap: () => Navigator.of(ctx).pop(p)),
        ],
      ),
    );
    if (mounted && escolhido != null) widget.aoAbrir(escolhido);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_pedidos.isEmpty) return const SizedBox.shrink();
    const ambar = Color(0xFFF5B841);
    final mais = _pedidos.length > 1 ? '  +${_pedidos.length - 1}' : '';
    final cor = _foco ? const Color(0xFF14110A) : Colors.white;
    return Focus(
      focusNode: widget.focusNode,
      onFocusChange: (f) => setState(() => _foco = f),
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        if (event.logicalKey.isSelectKey) {
          unawaited(_abrir());
          return KeyEventResult.handled;
        }
        if (event.logicalKey.isDownKey) {
          widget.onDown();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: GestureDetector(
        onTap: _abrir,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: _foco ? ambar : Colors.black.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: ambar.withValues(alpha: 0.6)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.downloading, size: 18, color: cor),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '${_pedidos.first.rotulo}$mais',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: cor, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
