import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// t3cine: a "casca": o APK é só uma janela para a web do t3cine.

class EventosJanela {
  EventosJanela({required this.falhou, required this.ecraInteiro, required this.fimEcraInteiro});

  final VoidCallback falhou;
  final void Function(Widget video, VoidCallback sair) ecraInteiro;
  final VoidCallback fimEcraInteiro;
}

abstract class JanelaWeb {
  void abrir(EventosJanela eventos);
  Widget ver();
  Future<bool> podeVoltar();
  Future<void> voltar();
  Future<void> recarregar();
}

bool maisNova(String publicada, String instalada) {
  List<int> partes(String v) => v.split('.').map((p) => int.tryParse(p) ?? 0).toList();
  final a = partes(publicada), b = partes(instalada);
  for (var i = 0; i < a.length || i < b.length; i++) {
    final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
    if (x != y) return x > y;
  }
  return false;
}

class CascaT3cine extends StatefulWidget {
  const CascaT3cine({super.key, required this.janela, this.sair = SystemNavigator.pop, this.aoAbrir});

  final JanelaWeb janela;
  final VoidCallback sair;
  final void Function(BuildContext context)? aoAbrir;

  @override
  State<CascaT3cine> createState() => _CascaT3cineState();
}

class _CascaT3cineState extends State<CascaT3cine> {
  bool _falhou = false;
  Widget? _video;
  VoidCallback? _sairDoVideo;

  @override
  void initState() {
    super.initState();
    widget.janela.abrir(
      EventosJanela(
        falhou: () => setState(() => _falhou = true),
        ecraInteiro: (video, sair) => setState(() {
          _video = video;
          _sairDoVideo = sair;
        }),
        fimEcraInteiro: () {
          if (mounted) setState(() => _video = null);
        },
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.aoAbrir?.call(context);
    });
  }

  Future<void> _voltar() async {
    if (_video != null) {
      _sairDoVideo?.call();
      setState(() => _video = null);
    } else if (await widget.janela.podeVoltar()) {
      await widget.janela.voltar();
    } else {
      widget.sair();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (saiu, _) {
      if (!saiu) _voltar();
    },
    child: Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          SafeArea(child: widget.janela.ver()),
          if (_video != null) ColoredBox(color: Colors.black, child: _video),
          if (_falhou)
            ColoredBox(
              color: Colors.black,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Sem ligação ao t3cine.', style: TextStyle(color: Colors.white)),
                  const SizedBox(height: 16),
                  FilledButton(
                    autofocus: true,
                    onPressed: () {
                      setState(() => _falhou = false);
                      widget.janela.recarregar();
                    },
                    child: const Text('Tentar outra vez'),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
