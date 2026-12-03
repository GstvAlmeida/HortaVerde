import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/item_colheita.dart';

class ItemColheitaService {
  final _db = Supabase.instance.client;

  Future<List<ItemColheita>> listarPorColheita(int idColheita) async {
    final res = await _db
        .from('item_colheita')
        .select('*, planta(nome)')
        .eq('id_colheita', idColheita)
        .order('id_item');
    return res.map((e) => ItemColheita.fromJson(e)).toList();
  }

  Future<void> adicionar(ItemColheita item) async {
    await _db.from('item_colheita').insert(item.toJson());
  }

  Future<void> atualizar(ItemColheita item) async {
    await _db
        .from('item_colheita')
        .update(item.toJson())
        .eq('id_item', item.idItem!);
  }

  Future<void> remover(int idItem) async {
    await _db.from('item_colheita').delete().eq('id_item', idItem);
  }
}