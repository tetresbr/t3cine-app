import '../data/models/aggregated_item.dart';

/// t3cine: a parte "começar a ver" da linha do ecrã inicial.
class T3cinePorComecar {
  const T3cinePorComecar._();

  /// [porComecar] sem o que já está em [emCurso] (a meio ou próximo episódio)
  /// e sem séries já começadas: cada série aparece uma vez, no sítio certo.
  static List<AggregatedItem> semRepetir(
    List<AggregatedItem> emCurso,
    List<AggregatedItem> porComecar,
  ) {
    final vistos = <String>{
      for (final i in emCurso) ...[i.id, ?i.rawData['SeriesId']?.toString()],
    };
    final out = <AggregatedItem>[];
    for (final item in porComecar) {
      if (!vistos.add(item.id)) continue;
      final dados = item.rawData['UserData'];
      final ud = dados is Map ? dados : const {};
      final pct = (ud['PlayedPercentage'] as num?) ?? 0;
      final pos = (ud['PlaybackPositionTicks'] as num?) ?? 0;
      if (ud['Played'] == true || pct > 0 || pos > 0) continue;
      if (item.type == 'Series') {
        final total = (item.rawData['RecursiveItemCount'] as num?)?.toInt();
        final porVer = (ud['UnplayedItemCount'] as num?)?.toInt();
        if (total != null && porVer != null && porVer < total) continue;
      }
      out.add(item);
    }
    return out;
  }

  /// Quanto tempo o que chegou fica à frente da linha.
  static const novidade = Duration(days: 2);

  /// A linha do ecrã inicial: o que chegou há pouco e nunca começou, o que
  /// está em curso e, no fim, o resto por começar.
  static List<AggregatedItem> linha(
    List<AggregatedItem> emCurso,
    List<AggregatedItem> porComecar, {
    DateTime? agora,
  }) {
    final limite = (agora ?? DateTime.now()).subtract(novidade);
    bool recente(AggregatedItem i) =>
        DateTime.tryParse(i.rawData['DateCreated']?.toString() ?? '')?.isAfter(limite) ?? false;
    final novos = semRepetir(emCurso, porComecar);
    return [...novos.where(recente), ...emCurso, ...novos.where((i) => !recente(i))];
  }
}
