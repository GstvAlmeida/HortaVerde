class Planta {
  final int? idPlanta;
  final String nome;
  final String? descricao;

  Planta({
    this.idPlanta,
    required this.nome,
    this.descricao,
  });

  factory Planta.fromJson(Map<String, dynamic> json) {
    return Planta(
      idPlanta: json['id_planta'] as int?,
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