class EntradaSemente {
  final int? idEntrada;
  final int idSemente;
  final String? nomeSemente; // Preenchido opcionalmente via JOIN semente(nome)
  final double quantidadeEntrada;
  final double quantidadeDisponivel;
  final String unidadeMedida;
  final String dataEntrada;

  EntradaSemente({
    this.idEntrada,
    required this.idSemente,
    this.nomeSemente,
    required this.quantidadeEntrada,
    required this.quantidadeDisponivel,
    required this.unidadeMedida,
    required this.dataEntrada,
  });

  factory EntradaSemente.fromJson(Map<String, dynamic> json) {
    return EntradaSemente(
      idEntrada: json['id_entrada'] as int?,
      idSemente: json['id_semente'] as int,
      nomeSemente: json['semente']?['nome'] as String?,
      quantidadeEntrada: (json['quantidade_entrada'] as num).toDouble(),
      quantidadeDisponivel: (json['quantidade_disponivel'] as num).toDouble(),
      unidadeMedida: json['unidade_medida'] as String,
      dataEntrada: json['data_entrada'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id_semente': idSemente,
      'quantidade_entrada': quantidadeEntrada,
      'quantidade_disponivel': quantidadeDisponivel,
      'unidade_medida': unidadeMedida,
      'data_entrada': dataEntrada,
    };
  }
}