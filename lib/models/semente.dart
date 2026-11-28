class Semente {
  final int? idSemente;
  final String nome;
  final String? descricao;

  Semente({
    this.idSemente,
    required this.nome,
    this.descricao,
  });

  factory Semente.fromJson(Map<String, dynamic> json) {
    return Semente(
      idSemente: json['id_semente'] as int?,
      nome: json['nome'] as String,
      descricao: json['descricao'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nome': nome,
      'descricao': descricao,
    };
  }
}