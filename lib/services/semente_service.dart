import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/semente.dart';

class SementeService {
  SementeService({SupabaseClient? client})
    : _supabase = client ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  // READ: Listar todas as sementes ordenadas por nome
  Future<List<Semente>> listar() async {
    final response = await _supabase
        .from('semente')
        .select()
        .order('nome', ascending: true);

    return response.map((item) => Semente.fromJson(item)).toList();
  }

  // CREATE: Cadastrar nova semente
  Future<void> adicionar(Semente semente) async {
    await _supabase.from('semente').insert(semente.toJson());
  }

  // UPDATE: Atualizar semente existente
  Future<void> atualizar(int idSemente, String nome, String? descricao) async {
    await _supabase
        .from('semente')
        .update({'nome': nome, 'descricao': descricao})
        .eq('id_semente', idSemente)
        .select('id_semente')
        .single();
  }

  // DELETE: Remover semente pelo ID
  Future<void> remover(int idSemente) async {
    await _supabase
        .from('semente')
        .delete()
        .eq('id_semente', idSemente)
        .select('id_semente')
        .single();
  }
}
