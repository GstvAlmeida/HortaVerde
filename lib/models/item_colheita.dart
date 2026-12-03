class ItemColheita {
  final int? idItem;
  final int? idColheita;
  final int idPlanta;
  final String? nomePlanta; // Preenchido opcionalmente via JOIN planta(nome)
  final double quantidade;
  final String unidadeMedida;

  ItemColheita({
    this.idItem,
    this.idColheita,
    required this.idPlanta,
    this.nomePlanta,
    required this.quantidade,
    required this.unidadeMedida,
  });

  factory ItemColheita.fromJson(Map<String, dynamic> json) {
    return ItemColheita(
      idItem: json['id_item'] as int?,
      idColheita: json['id_colheita'] as int?,
      idPlanta: json['id_planta'] as int,
      nomePlanta: json['planta']?['nome'] as String?,
      quantidade: (json['quantidade'] as num).toDouble(),
      unidadeMedida: json['unidade_medida'] as String,
    );
  }

  Map<String, dynamic> toJson({int? colheitaId}) {
    return {
      if (colheitaId != null || idColheita != null)
        'id_colheita': colheitaId ?? idColheita,
      'id_planta': idPlanta,
      'quantidade': quantidade,
      'unidade_medida': unidadeMedida,
    };
  }
}