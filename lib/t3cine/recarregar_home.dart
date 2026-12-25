import 'dart:async';

import 'package:server_core/server_core.dart';

/// t3cine: recarrega o ecrã inicial quando a biblioteca muda com a app aberta
/// (um pedido fica pronto) e quando o socket volta a ligar, que pode ter
/// perdido avisos. Uma rajada dá uma só recarga, no fim.
class T3cineRecarregarHome {
  T3cineRecarregarHome({
    required Stream<ServerWebSocketMessage> eventos,
    required Stream<void> ligacoes,
    required void Function() recarregar,
    Duration espera = const Duration(seconds: 3),
  }) {
    void marcar() {
      _espera?.cancel();
      _espera = Timer(espera, recarregar);
    }

    _subs = [
      eventos.listen((m) {
        if (m is LibraryChangedMessage && (m.itemsAdded.isNotEmpty || m.itemsRemoved.isNotEmpty)) {
          marcar();
        }
      }),
      ligacoes.listen((_) => marcar()),
    ];
  }

  late final List<StreamSubscription<Object?>> _subs;
  Timer? _espera;

  void dispose() {
    _espera?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
  }
}
