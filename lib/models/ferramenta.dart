class Ferramenta {
  final int? idFerramenta;
  final String nome;
  final String? descricao;
  final int quantidadeTotal;
  final int quantidadeFaltante;

  Ferramenta({
    this.idFerramenta,
    required this.nome,
    this.descricao,
    required this.quantidadeTotal,
    required this.quantidadeFaltante,
  });

  factory Ferramenta.fromJson(Map<String, dynamic> json) {
    return Ferramenta(
      idFerramenta: json['id_ferramenta'] as int?,
      nome: json['nome'] as String,
      descricao: json['descricao'] as String?,
      quantidadeTotal: json['quantidade_total'] as int,
      quantidadeFaltante: json['quantidade_faltante'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nome': nome,
      'descricao': descricao,
      'quantidade_total': quantidadeTotal,
      'quantidade_faltante': quantidadeFaltante,
    };
  }
}