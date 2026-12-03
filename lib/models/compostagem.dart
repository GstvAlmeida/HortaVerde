class Compostagem {
  final int? idCompostagem;
  final String dataInicio;
  final String? dataPronta;
  final String status;
  final double pesoTotal;

  Compostagem({
    this.idCompostagem,
    required this.dataInicio,
    this.dataPronta,
    this.status = 'em_andamento',
    this.pesoTotal = 0,
  });

  factory Compostagem.fromJson(Map<String, dynamic> json) {
    return Compostagem(
      idCompostagem: json['id_compostagem'] as int?,
      dataInicio: json['data_inicio'] as String,
      dataPronta: json['data_pronta'] as String?,
      status: json['status'] as String? ?? 'em_andamento',
      pesoTotal: (json['peso_total'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'data_inicio': dataInicio,
      'data_pronta': dataPronta,
      'status': status,
      'peso_total': pesoTotal,
    };
  }
}