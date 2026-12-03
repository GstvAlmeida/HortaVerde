class Muda {
  final int? idMuda;
  final String nome;
  final String? descricao;

  Muda({
    this.idMuda,
    required this.nome,
    this.descricao,
  });

  factory Muda.fromJson(Map<String, dynamic> json) {
    return Muda(
      idMuda: json['id_muda'] as int?,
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