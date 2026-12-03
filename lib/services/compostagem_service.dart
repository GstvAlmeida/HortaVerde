import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/compostagem.dart';

class CompostagemService {
  final _db = Supabase.instance.client;

  Future<List<Compostagem>> listar() async {
    final res = await _db
        .from('compostagem')
        .select()
        .order('id_compostagem', ascending: false);
    return res.map((e) => Compostagem.fromJson(e)).toList();
  }

  Future<void> adicionar(Compostagem compostagem) async {
    await _db.from('compostagem').insert(compostagem.toJson());
  }

  Future<void> concluir(int idCompostagem, double pesoTotal) async {
    final hoje = DateTime.now().toIso8601String().split('T').first;
    await _db.from('compostagem').update({
      'status': 'pronta',
      'data_pronta': hoje,
      'peso_total': pesoTotal,
    }).eq('id_compostagem', idCompostagem);
  }

  Future<void> atualizar(Compostagem compostagem) async {
    await _db
        .from('compostagem')
        .update(compostagem.toJson())
        .eq('id_compostagem', compostagem.idCompostagem!);
  }

  Future<void> remover(int idCompostagem) async {
    await _db
        .from('compostagem')
        .delete()
        .eq('id_compostagem', idCompostagem);
  }
}