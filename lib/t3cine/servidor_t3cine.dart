import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../auth/models/server.dart';
import '../auth/repositories/server_repository.dart';
import '../ui/navigation/destinations.dart';
import '../util/server_url.dart';
import 't3cine.dart';

/// t3cine: substitui a escolha de servidor. Junta o servidor t3cine (se ainda
/// não estiver guardado) e segue logo para a entrada, sem pedir endereço.
class ServidorT3cine extends StatefulWidget {
  const ServidorT3cine({super.key});

  /// O servidor t3cine entre os guardados, ou null.
  static Server? guardado(Iterable<Server> servidores) {
    final alvo = normalizeServerBaseUrl(T3cine.servidor);
    for (final s in servidores) {
      if (normalizeServerBaseUrl(s.address) == alvo) return s;
    }
    return null;
  }

  @override
  State<ServidorT3cine> createState() => _ServidorT3cineState();
}

class _ServidorT3cineState extends State<ServidorT3cine> {
  bool _falhou = false;

  @override
  void initState() {
    super.initState();
    _ligar();
  }

  Future<void> _ligar() async {
    setState(() => _falhou = false);
    final repo = GetIt.instance<ServerRepository>();
    Server? s;
    try {
      await repo.loadStoredServers();
      s = ServidorT3cine.guardado(repo.servers) ?? await repo.addServer(T3cine.servidor);
    } catch (_) {
      s = null;
    }
    if (!mounted) return;
    if (s == null) {
      setState(() => _falhou = true);
      return;
    }
    context.go('${Destinations.server}?serverId=${s.id}');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: _falhou
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('t3cine', style: TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: cs.primary)),
                  const SizedBox(height: 16),
                  const Text('Sem ligação ao t3cine. Confirma a internet e tenta de novo.'),
                  const SizedBox(height: 24),
                  FilledButton(autofocus: true, onPressed: _ligar, child: const Text('Tentar de novo')),
                ],
              )
            : const CircularProgressIndicator(),
      ),
    );
  }
}
