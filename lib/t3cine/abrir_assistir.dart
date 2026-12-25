import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../preference/user_preferences.dart';
import '../ui/navigation/destinations.dart';
import 'assistir.dart';
import 'painel_api.dart';

/// Abre o ecrã de progresso de um pedido e toca o vídeo quando der.
Future<void> abrirAssistir(
  BuildContext context, {
  required String tipo,
  required int tmdb,
  required String titulo,
  int? temporada,
  Future<String?> Function()? enviar,
}) async {
  final router = GoRouter.of(context);
  final navegador = Navigator.of(context, rootNavigator: true);
  final prefs = GetIt.instance<UserPreferences>();
  // a 1.ª resposta leva `novo=1`: é o evento que faz o servidor procurar outra vez
  var novo = true;
  final controlador = AssistirControlador(
    buscar: (visto) async {
      final r = await painelGet('/conta/pedido', {
        'tipo': tipo,
        'tmdb': '$tmdb',
        if (temporada != null) 'temporada': '$temporada',
        if (novo) 'novo': '1',
        'visto': ?visto,
      });
      if (r?.status == 200) novo = false;
      return r;
    },
    esperaLegenda: esperaPelaLegenda(
      audio: prefs.get(UserPreferences.defaultAudioLanguage),
      legenda: prefs.get(UserPreferences.defaultSubtitleLanguage),
    ),
  );
  await navegador.push(
    MaterialPageRoute<void>(
      builder: (_) => AssistirEcra(
        titulo: titulo,
        controlador: controlador,
        enviar: enviar,
        aoTocar: (id) {
          navegador.pop();
          router.push(Destinations.item(id, autoPlay: true));
        },
      ),
    ),
  );
}

/// A série pergunta a temporada.
Future<int?> escolherTemporada(BuildContext context, List<int> temporadas) async {
  if (temporadas.length == 1) return temporadas.first;
  return showDialog<int>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: const Text('Que temporada?'),
      children: [
        for (final (i, t) in temporadas.indexed)
          ListTile(autofocus: i == 0, title: Text('Temporada $t'), onTap: () => Navigator.of(ctx).pop(t)),
      ],
    ),
  );
}
