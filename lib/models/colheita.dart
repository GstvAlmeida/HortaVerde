import 'item_colheita.dart';

class Colheita {
  final int? idColheita;
  final String idUsuario;
  final String? idValidador;
  final String dataColheita;
  final String? observacao;
  final String statusValidacao;
  final String? dataValidacao;
  final String? observacaoValidacao;
  final List<ItemColheita> itens;

  Colheita({
    this.idColheita,
    required this.idUsuario,
    this.idValidador,
    required this.dataColheita,
    this.observacao,
    this.statusValidacao = 'pendente',
    this.dataValidacao,
    this.observacaoValidacao,
    this.itens = const [],
  });

  factory Colheita.fromJson(Map<String, dynamic> json) {
    final listaItens = (json['item_colheita'] as List<dynamic>?) ?? [];

    return Colheita(
      idColheita: json['id_colheita'] as int?,
      idUsuario: json['id_usuario'] as String,
      idValidador: json['id_validador'] as String?,
      dataColheita: json['data_colheita'] as String,
      observacao: json['observacao'] as String?,
      statusValidacao: json['status_validacao'] as String? ?? 'pendente',
      dataValidacao: json['data_validacao'] as String?,
      observacaoValidacao: json['observacao_validacao'] as String?,
      itens: listaItens
          .map((item) => ItemColheita.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id_usuario': idUsuario,
      if (idValidador != null) 'id_validador': idValidador,
      'data_colheita': dataColheita,
      'observacao': observacao,
      'status_validacao': statusValidacao,
      if (dataValidacao != null) 'data_validacao': dataValidacao,
      if (observacaoValidacao != null)
        'observacao_validacao': observacaoValidacao,
    };
  }
}