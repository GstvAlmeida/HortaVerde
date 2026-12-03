class EntradaMuda {
  final int? idEntrada;
  final int idMuda;
  final String? nomeMuda; // Preenchido opcionalmente via JOIN muda(nome)
  final double quantidadeEntrada;
  final double quantidadeDisponivel;
  final String unidadeMedida;
  final String dataEntrada;

  EntradaMuda({
    this.idEntrada,
    required this.idMuda,
    this.nomeMuda,
    required this.quantidadeEntrada,
    required this.quantidadeDisponivel,
    required this.unidadeMedida,
    required this.dataEntrada,
  });

  factory EntradaMuda.fromJson(Map<String, dynamic> json) {
    return EntradaMuda(
      idEntrada: json['id_entrada'] as int?,
      idMuda: json['id_muda'] as int,
      nomeMuda: json['muda']?['nome'] as String?,
      quantidadeEntrada: (json['quantidade_entrada'] as num).toDouble(),
      quantidadeDisponivel: (json['quantidade_disponivel'] as num).toDouble(),
      unidadeMedida: json['unidade_medida'] as String,
      dataEntrada: json['data_entrada'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id_muda': idMuda,
      'quantidade_entrada': quantidadeEntrada,
      'quantidade_disponivel': quantidadeDisponivel,
      'unidade_medida': unidadeMedida,
      'data_entrada': dataEntrada,
    };
  }
}