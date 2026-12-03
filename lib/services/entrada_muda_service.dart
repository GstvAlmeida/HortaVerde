import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/entrada_muda.dart';

class EntradaMudaService {
  final _db = Supabase.instance.client;

  Future<List<EntradaMuda>> listar() async {
    final res = await _db
        .from('entrada_muda')
        .select('*, muda(nome)')
        .order('data_entrada', ascending: false);
    return res.map((e) => EntradaMuda.fromJson(e)).toList();
  }

  Future<void> adicionar(EntradaMuda entrada) async {
    await _db.from('entrada_muda').insert(entrada.toJson());
  }

  Future<void> atualizarDisponivel(int idEntrada, double quantidadeDisponivel) async {
    await _db
        .from('entrada_muda')
        .update({'quantidade_disponivel': quantidadeDisponivel})
        .eq('id_entrada', idEntrada);
  }

  Future<void> remover(int idEntrada) async {
    await _db.from('entrada_muda').delete().eq('id_entrada', idEntrada);
  }
}