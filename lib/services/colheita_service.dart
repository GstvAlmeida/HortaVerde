import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/colheita.dart';
import '../models/item_colheita.dart';

class ColheitaService {
  final _db = Supabase.instance.client;

  Future<List<Colheita>> listar() async {
    final res = await _db
        .from('colheita')
        .select('*, item_colheita(*, planta(nome))')
        .order('data_colheita', ascending: false);

    return res.map((e) => Colheita.fromJson(e)).toList();
  }

  Future<void> registrarColheita({
    required Colheita colheita,
    required List<ItemColheita> itens,
  }) async {
    final inserida = await _db
        .from('colheita')
        .insert(colheita.toJson())
        .select('id_colheita')
        .single();

    final int colheitaId = inserida['id_colheita'] as int;

    if (itens.isNotEmpty) {
      await _db
          .from('item_colheita')
          .insert(itens.map((i) => i.toJson(colheitaId: colheitaId)).toList());
    }
  }

  Future<void> validar({
    required int idColheita,
    required String idValidador,
    required String statusValidacao,
    String? observacaoValidacao,
  }) async {
    final hoje = DateTime.now().toIso8601String().split('T').first;
    await _db.from('colheita').update({
      'id_validador': idValidador,
      'status_validacao': statusValidacao,
      'data_validacao': hoje,
      'observacao_validacao': observacaoValidacao,
    }).eq('id_colheita', idColheita);
  }

  Future<void> remover(int idColheita) async {
    await _db.from('colheita').delete().eq('id_colheita', idColheita);
  }
}