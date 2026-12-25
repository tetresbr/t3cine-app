import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../preference/preference_constants.dart';
import '../preference/user_preferences.dart';
import '../ui/navigation/destinations.dart';
import '../util/focus/dpad_keys.dart';
import '../util/platform_detection.dart';
import 'abrir_assistir.dart';
import 'estado_conta.dart';
import 'pedidos.dart';

/// t3cine: cabeçalho do ecrã inicial — "t3cine", etiqueta da subscrição e pesquisa.
/// Vai no encaixe `topBar` da lista de linhas, por isso aparece igual com a
/// barra lateral (TV) ou com a barra do topo/de baixo (telemóvel).
class T3cineCabecalho extends StatefulWidget {
  final UserPreferences prefs;
  final FocusNode pesquisaFocus;
  final VoidCallback onDown;

  const T3cineCabecalho({
    super.key,
    required this.prefs,
    required this.pesquisaFocus,
    required this.onDown,
  });

  static double altura(BuildContext context) =>
      44.0 * MediaQuery.textScalerOf(context).scale(1.0) + 8;

  @override
  State<T3cineCabecalho> createState() => _T3cineCabecalhoState();
}

class _T3cineCabecalhoState extends State<T3cineCabecalho> {
  final _pedidosFocus = FocusNode(debugLabel: 't3cine_pedidos');

  @override
  void dispose() {
    _pedidosFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mobile = PlatformDetection.useMobileUi;
    final navbarEsquerda = widget.prefs.get(UserPreferences.navbarPosition) == NavbarPosition.left;
    final p = MediaQuery.paddingOf(context);
    // alinhado com o título das linhas
    final esquerda = (navbarEsquerda && !mobile ? 56.0 : 0.0) + (mobile ? 0.0 : 16.0) + 16.0 + p.left;
    return Padding(
      padding: EdgeInsets.only(left: esquerda, right: 24 + p.right),
      child: Row(
        children: [
          const T3cineMarca(),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: PedidosEmCurso(
                  focusNode: _pedidosFocus,
                  onDown: widget.onDown,
                  aoAbrir: (p) => abrirAssistir(
                    context,
                    tipo: p.tipo,
                    tmdb: p.tmdb,
                    temporada: p.temporada,
                    titulo: p.titulo,
                  ),
                ),
              ),
            ),
          ),
          _BotaoPesquisa(
            focusNode: widget.pesquisaFocus,
            onDown: widget.onDown,
            onLeft: () {
              if (_pedidosFocus.context == null) return false;
              _pedidosFocus.requestFocus();
              return true;
            },
          ),
        ],
      ),
    );
  }
}

class _BotaoPesquisa extends StatefulWidget {
  final FocusNode focusNode;
  final VoidCallback onDown;
  final bool Function() onLeft;
  const _BotaoPesquisa({required this.focusNode, required this.onDown, required this.onLeft});

  @override
  State<_BotaoPesquisa> createState() => _BotaoPesquisaState();
}

class _BotaoPesquisaState extends State<_BotaoPesquisa> {
  bool _foco = false;

  void _abrir() => context.navigateTopLevel(Destinations.searchRequests);

  @override
  Widget build(BuildContext context) {
    const ambar = Color(0xFFF5B841);
    return Focus(
      focusNode: widget.focusNode,
      onFocusChange: (f) => setState(() => _foco = f),
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
        final k = event.logicalKey;
        if (k.isSelectKey) {
          _abrir();
          return KeyEventResult.handled;
        }
        if (k.isDownKey) {
          widget.onDown();
          return KeyEventResult.handled;
        }
        if (k.isLeftKey && widget.onLeft()) return KeyEventResult.handled;
        return KeyEventResult.ignored;
      },
      child: GestureDetector(
        onTap: _abrir,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            color: _foco ? ambar : Colors.black.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: _foco ? ambar : Colors.white.withValues(alpha: 0.25)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.search, size: 20, color: _foco ? const Color(0xFF14110A) : Colors.white),
              const SizedBox(width: 8),
              Text(
                'Pesquisar',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _foco ? const Color(0xFF14110A) : Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
