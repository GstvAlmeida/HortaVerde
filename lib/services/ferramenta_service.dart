import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/ferramenta.dart';

class FerramentaService {
  final _db = Supabase.instance.client;

  Future<List<Ferramenta>> listar() async {
    final res = await _db.from('ferramenta').select().order('nome');
    return res.map((e) => Ferramenta.fromJson(e)).toList();
  }

  Future<void> adicionar(Ferramenta ferramenta) async {
    await _db.from('ferramenta').insert(ferramenta.toJson());
  }

  Future<void> atualizar(Ferramenta ferramenta) async {
    await _db
        .from('ferramenta')
        .update(ferramenta.toJson())
        .eq('id_ferramenta', ferramenta.idFerramenta!);
  }

  Future<void> atualizarFaltante(int idFerramenta, int quantidadeFaltante) async {
    await _db
        .from('ferramenta')
        .update({'quantidade_faltante': quantidadeFaltante})
        .eq('id_ferramenta', idFerramenta);
  }

  Future<void> remover(int idFerramenta) async {
    await _db.from('ferramenta').delete().eq('id_ferramenta', idFerramenta);
  }
}