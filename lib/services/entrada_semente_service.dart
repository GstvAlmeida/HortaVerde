import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/entrada_semente.dart';

class EntradaSementeService {
  final _db = Supabase.instance.client;

  Future<List<EntradaSemente>> listar() async {
    final res = await _db
        .from('entrada_semente')
        .select('*, semente(nome)')
        .order('data_entrada', ascending: false);
    return res.map((e) => EntradaSemente.fromJson(e)).toList();
  }

  Future<void> adicionar(EntradaSemente entrada) async {
    await _db.from('entrada_semente').insert(entrada.toJson());
  }

  Future<void> atualizarDisponivel(int idEntrada, double quantidadeDisponivel) async {
    await _db
        .from('entrada_semente')
        .update({'quantidade_disponivel': quantidadeDisponivel})
        .eq('id_entrada', idEntrada);
  }

  Future<void> remover(int idEntrada) async {
    await _db.from('entrada_semente').delete().eq('id_entrada', idEntrada);
  }
}