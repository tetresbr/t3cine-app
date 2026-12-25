import 'dart:async';

import 'package:flutter/material.dart';

import 'painel_api.dart';

export 'painel_api.dart' show RespostaPainel;

const _ambar = Color(0xFFF5B841);

/// Como está um pedido, pelo painel (`/conta/pedido`).
class PedidoT3cine {
  final String etapa; // pedido | procurando | baixando | conferindo | legenda | pronto | sem_versao
  final String texto;
  final int? pct;
  final String? itemId;
  final bool legenda;

  const PedidoT3cine({required this.etapa, this.texto = '', this.pct, this.itemId, this.legenda = false});

  static PedidoT3cine? ler(Object? json) {
    if (json is! Map) return null;
    final etapa = json['etapa']?.toString() ?? '';
    if (etapa.isEmpty) return null;
    final id = json['item_id']?.toString();
    return PedidoT3cine(
      etapa: etapa,
      texto: json['texto']?.toString() ?? '',
      pct: (json['pct'] as num?)?.toInt().clamp(0, 100),
      itemId: (id == null || id.isEmpty) ? null : id,
      legenda: json['legenda'] == true,
    );
  }

  /// Onde o círculo está. A percentagem só é real no download; nas outras
  /// etapas avança por etapa.
  double get progresso => switch (etapa) {
    'pedido' => .05,
    'procurando' || 'sem_versao' => .15,
    'baixando' => .2 + .5 * (pct ?? 0) / 100,
    'conferindo' => .75,
    'legenda' => .85,
    'pronto' => 1,
    _ => 0,
  };

  int? get percentagem => etapa == 'baixando' ? pct : null;
}

/// Só quem quer legenda (ou não disse nada) em português, com áudio que não
/// seja de outra língua escolhida, espera que a legenda fique pronta.
bool esperaPelaLegenda({required String audio, required String legenda}) {
  bool pt(String l) => const {'por', 'pt', 'pob', 'pt-br', 'pt-pt'}.contains(l.toLowerCase());
  if (legenda.isNotEmpty && !pt(legenda)) return false;
  return const {'', 'auto', 'original', 'default'}.contains(audio.toLowerCase()) || pt(audio);
}

class AssistirControlador extends ChangeNotifier {
  AssistirControlador({
    required this.buscar,
    required this.esperaLegenda,
    DateTime Function()? agora,
  }) : _agora = agora ?? DateTime.now {
    _inicio = _agora();
  }

  /// Nos primeiros instantes o pedido ainda não chegou ao painel.
  static const tolerancia404 = Duration(seconds: 90);

  final Future<RespostaPainel?> Function(String? visto) buscar;
  final bool esperaLegenda;
  final DateTime Function() _agora;
  late final DateTime _inicio;

  PedidoT3cine? pedido;

  /// A marca da última resposta: o painel só responde outra vez quando mudar.
  String? marca;
  bool semPedido = false;
  bool _fechado = false;

  double get progresso => pedido?.progresso ?? 0;
  int? get percentagem => pedido?.percentagem;
  bool get podeComecar => pedido?.itemId != null && (pedido!.legenda || !esperaLegenda);
  bool get podeSemLegenda => pedido?.itemId != null && !pedido!.legenda && esperaLegenda;

  /// True se o painel deu uma marca, ou seja, se a pergunta seguinte fica
  /// presa lá até haver novidade e pode ser feita já.
  Future<bool> atualizar() async {
    final r = await buscar(marca);
    if (_fechado || r == null) return false;
    if (r.status == 200 && r.json is Map) marca = (r.json as Map)['marca']?.toString();
    if (r.status == 404) marca = '404';
    final encadeia = (r.status == 200 || r.status == 404) && marca != null;
    if (r.status == 404) {
      semPedido = _agora().difference(_inicio) > tolerancia404;
      pedido = semPedido ? null : const PedidoT3cine(etapa: 'pedido', texto: 'A enviar o pedido…');
    } else {
      final lido = PedidoT3cine.ler(r.json);
      if (lido == null) return false;
      pedido = lido;
      semPedido = false;
    }
    notifyListeners();
    return encadeia;
  }

  @override
  void dispose() {
    _fechado = true;
    super.dispose();
  }
}

/// O ecrã do "Assistir": círculo, o que está a acontecer e, quando dá, o vídeo.
class AssistirEcra extends StatefulWidget {
  const AssistirEcra({
    super.key,
    required this.titulo,
    required this.controlador,
    required this.aoTocar,
    this.enviar,
  });

  final String titulo;
  final AssistirControlador controlador;
  final void Function(String itemId) aoTocar;

  /// Faz o pedido; devolve a mensagem de erro, ou null se correu bem.
  final Future<String?> Function()? enviar;

  @override
  State<AssistirEcra> createState() => _AssistirEcraState();
}

class _AssistirEcraState extends State<AssistirEcra> {
  Timer? _perguntar;
  bool _tocou = false;
  String? _erro;

  AssistirControlador get c => widget.controlador;

  @override
  void initState() {
    super.initState();
    c.addListener(_mudou);
    unawaited(_comecar());
  }

  Future<void> _comecar() async {
    final erro = await widget.enviar?.call();
    if (!mounted) return;
    if (erro != null) {
      setState(() => _erro = erro);
      return;
    }
    await _perguntarJa();
  }

  /// Uma pergunta de cada vez, encadeadas: quem espera pela novidade é o
  /// painel. Só um erro (sem rede, painel em baixo) faz uma pausa.
  Future<void> _perguntarJa() async {
    final encadeia = await c.atualizar();
    if (!mounted || _tocou) return;
    _perguntar = Timer(encadeia ? Duration.zero : const Duration(seconds: 5), _perguntarJa);
  }

  void _mudou() {
    if (!mounted) return;
    setState(() {});
    _comecarSePuder();
  }

  /// Só começa se a pessoa ainda estiver neste ecrã. Com uma janela por cima
  /// espera que ela feche: [didChangeDependencies] volta a chamar isto.
  void _comecarSePuder() {
    if (mounted && c.podeComecar && !_tocou && ModalRoute.of(context)?.isCurrent != false) _tocar();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    ModalRoute.of(context); // avisa quando este ecrã volta a ficar por cima
    WidgetsBinding.instance.addPostFrameCallback((_) => _comecarSePuder());
  }

  void _tocar() {
    final id = c.pedido?.itemId;
    if (id == null || _tocou) return;
    _tocou = true;
    _perguntar?.cancel();
    widget.aoTocar(id);
  }

  @override
  void dispose() {
    _perguntar?.cancel();
    c.removeListener(_mudou);
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = c.pedido;
    final texto = _erro ??
        (c.semPedido
            ? 'Não há nenhum pedido em curso. Volte atrás e carregue em Assistir outra vez.'
            : p?.texto ?? 'A enviar o pedido…');
    final parado = _erro != null || c.semPedido;
    return Scaffold(
      backgroundColor: const Color(0xFF0D0E12),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.titulo,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 32),
              SizedBox.square(
                dimension: 160,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: parado ? 0 : c.progresso,
                      strokeWidth: 10,
                      color: _ambar,
                      backgroundColor: Colors.white12,
                    ),
                    Center(
                      child: c.percentagem != null
                          ? Text('${c.percentagem}%', style: const TextStyle(color: Colors.white, fontSize: 30))
                          : parado || p?.etapa == 'sem_versao'
                          ? const Icon(Icons.info_outline, color: Colors.white70, size: 40)
                          : c.progresso >= 1
                          ? const Icon(Icons.check, color: _ambar, size: 56)
                          : const SizedBox.square(
                              dimension: 36,
                              child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white38),
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Text(texto, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 18)),
              const SizedBox(height: 28),
              Wrap(
                spacing: 16,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  if (c.podeSemLegenda) _botao('Assistir sem legenda', _tocar),
                  _botao('Sair (o pedido continua)', () => Navigator.of(context).maybePop()),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _botao(String texto, VoidCallback onPressed) => FilledButton(
    key: ValueKey(texto),
    autofocus: true,
    style: ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.focused) ? _ambar : Colors.white12,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.focused) ? const Color(0xFF14110A) : Colors.white,
      ),
    ),
    onPressed: onPressed,
    child: Text(texto),
  );
}
