import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/muda.dart';

class MudaService {
  final _db = Supabase.instance.client;

  Future<List<Muda>> listar() async {
    final res = await _db.from('muda').select().order('nome');
    return res.map((e) => Muda.fromJson(e)).toList();
  }

  Future<void> adicionar(Muda muda) async {
    await _db.from('muda').insert(muda.toJson());
  }

  Future<void> atualizar(int idMuda, String nome, String? descricao) async {
    await _db
        .from('muda')
        .update({'nome': nome, 'descricao': descricao})
        .eq('id_muda', idMuda);
  }

  Future<void> remover(int idMuda) async {
    await _db.from('muda').delete().eq('id_muda', idMuda);
  }
}