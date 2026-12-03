import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/planta.dart';

class PlantaService {
  final _db = Supabase.instance.client;

  Future<List<Planta>> listar() async {
    final res = await _db.from('planta').select().order('nome');
    return res.map((e) => Planta.fromJson(e)).toList();
  }

  Future<void> adicionar(Planta planta) async {
    await _db.from('planta').insert(planta.toJson());
  }

  Future<void> atualizar(int idPlanta, String nome, String? descricao) async {
    await _db
        .from('planta')
        .update({'nome': nome, 'descricao': descricao})
        .eq('id_planta', idPlanta);
  }

  Future<void> remover(int idPlanta) async {
    await _db.from('planta').delete().eq('id_planta', idPlanta);
  }
}